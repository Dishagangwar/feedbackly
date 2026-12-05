import 'package:sqflite_common/sqlite_api.dart';

import 'models.dart';

typedef DatabaseOpener = Future<Database> Function(OpenDatabaseOptions options);

/// The only class that speaks SQL.
///
/// The opener is injected so the app can supply an encrypted SQLCipher database
/// and tests can supply an in-memory one.
class DatabaseService {
  DatabaseService(this._opener);

  static const int schemaVersion = 1;

  final DatabaseOpener _opener;
  Future<Database>? _database;

  Future<Database> get _db => _database ??= _open();

  Future<Database> _open() async {
    try {
      return await _opener(
        OpenDatabaseOptions(
          version: schemaVersion,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: _create,
        ),
      );
    } catch (_) {
      _database = null; // Allow a later call to retry.
      rethrow;
    }
  }

  /// Future schema changes bump [schemaVersion] and add an `onUpgrade` step.
  Future<void> _create(Database db, int version) async {
    final batch = db.batch()
      ..execute('''
        CREATE TABLE owners (
          uid TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          email TEXT NOT NULL,
          photo_url TEXT
        )''')
      ..execute('''
        CREATE TABLE submitters (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          email TEXT NOT NULL,
          contact TEXT NOT NULL
        )''')
      ..execute('''
        CREATE TABLE feedback (
          id TEXT PRIMARY KEY,
          owner_uid TEXT NOT NULL REFERENCES owners(uid),
          submitter_id INTEGER NOT NULL REFERENCES submitters(id),
          title TEXT NOT NULL,
          description TEXT NOT NULL,
          category TEXT NOT NULL,
          severity TEXT NOT NULL,
          user_device TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )''')
      ..execute('''
        CREATE TABLE media (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          feedback_id TEXT NOT NULL REFERENCES feedback(id) ON DELETE CASCADE,
          file_name TEXT NOT NULL,
          mime_type TEXT NOT NULL,
          uri TEXT NOT NULL,
          display_path TEXT NOT NULL,
          size_bytes INTEGER NOT NULL
        )''')
      ..execute(
        'CREATE INDEX idx_feedback_owner ON feedback(owner_uid, created_at, id)',
      )
      ..execute('CREATE INDEX idx_media_feedback ON media(feedback_id)');
    await batch.commit(noResult: true);
  }

  Future<void> upsertOwner(DeviceOwner owner) async {
    final db = await _db;
    final values = {
      'name': owner.name,
      'email': owner.email,
      'photo_url': owner.photoUrl,
    };
    await db.transaction((txn) async {
      // Not INSERT OR REPLACE: replacing deletes the row that feedback references.
      final updated = await txn.update(
        'owners',
        values,
        where: 'uid = ?',
        whereArgs: [owner.uid],
      );
      if (updated == 0) {
        await txn.insert('owners', {'uid': owner.uid, ...values});
      }
    });
  }

  /// Writes the submitter, feedback and media rows atomically.
  Future<void> insertFeedback(FeedbackEntry entry) async {
    final db = await _db;
    await db.transaction((txn) async {
      final submitterId = await txn.insert('submitters', {
        'name': entry.submitter.name,
        'email': entry.submitter.email,
        'contact': entry.submitter.contact,
      });
      await txn.insert('feedback', {
        'id': entry.id,
        'owner_uid': entry.ownerId,
        'submitter_id': submitterId,
        'title': entry.bug.title,
        'description': entry.bug.description,
        'category': entry.bug.category.name,
        'severity': entry.bug.severity.name,
        'user_device': entry.bug.userDevice,
        'created_at': entry.createdAt.millisecondsSinceEpoch,
      });
      for (final media in entry.media) {
        await txn.insert('media', {
          'feedback_id': entry.id,
          'file_name': media.fileName,
          'mime_type': media.mimeType,
          'uri': media.uri,
          'display_path': media.displayPath,
          'size_bytes': media.sizeBytes,
        });
      }
    });
  }

  Future<int> countFeedback(String ownerId) async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM feedback WHERE owner_uid = ?',
      [ownerId],
    );
    return rows.first['total']! as int;
  }

  /// Oldest first, one page at a time, so exports use bounded memory.
  /// Pass the last entry of the previous page as [after].
  Future<List<FeedbackEntry>> feedbackPage(
    String ownerId, {
    FeedbackEntry? after,
    int limit = 200,
  }) async {
    final db = await _db;
    final cursor = after?.createdAt.millisecondsSinceEpoch;
    final rows = await db.rawQuery(
      '''
      SELECT f.*, s.name, s.email, s.contact
      FROM feedback f JOIN submitters s ON s.id = f.submitter_id
      WHERE f.owner_uid = ?
      ${after == null ? '' : 'AND (f.created_at > ? OR (f.created_at = ? AND f.id > ?))'}
      ORDER BY f.created_at, f.id
      LIMIT ?
      ''',
      [
        ownerId,
        if (after != null) ...[cursor, cursor, after.id],
        limit,
      ],
    );
    if (rows.isEmpty) return const [];

    final ids = [for (final row in rows) row['id']! as String];
    final mediaRows = await db.query(
      'media',
      where: 'feedback_id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
      orderBy: 'id',
    );
    final mediaById = <String, List<StoredMedia>>{};
    for (final row in mediaRows) {
      mediaById
          .putIfAbsent(row['feedback_id']! as String, () => [])
          .add(
            StoredMedia(
              fileName: row['file_name']! as String,
              mimeType: row['mime_type']! as String,
              uri: row['uri']! as String,
              displayPath: row['display_path']! as String,
              sizeBytes: row['size_bytes']! as int,
            ),
          );
    }

    return [
      for (final row in rows)
        FeedbackEntry(
          id: row['id']! as String,
          ownerId: row['owner_uid']! as String,
          submitter: Submitter(
            name: row['name']! as String,
            email: row['email']! as String,
            contact: row['contact']! as String,
          ),
          bug: BugReport(
            title: row['title']! as String,
            description: row['description']! as String,
            category: BugCategory.values.byName(row['category']! as String),
            severity: BugSeverity.values.byName(row['severity']! as String),
            userDevice: row['user_device']! as String,
          ),
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            row['created_at']! as int,
          ),
          media: mediaById[row['id']] ?? const [],
        ),
    ];
  }

  Future<void> close() async {
    final pending = _database;
    _database = null;
    await (await pending)?.close();
  }
}

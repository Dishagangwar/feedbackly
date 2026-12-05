import 'dart:io';

import 'package:feedbackly/data/database_service.dart';
import 'package:feedbackly/data/models.dart';
import 'package:feedbackly/services/export_service.dart';
import 'package:feedbackly/services/feedback_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late DatabaseService database;
  late FakeMediaStore store;

  setUp(() async {
    database = memoryDatabase();
    store = FakeMediaStore();
    await database.upsertOwner(owner);
  });

  tearDown(() => database.close());

  test(
    'keyset paging returns every row once, even with equal timestamps',
    () async {
      for (final id in ['c', 'a', 'b']) {
        await database.insertFeedback(entry(id, at: 5));
      }
      await database.insertFeedback(entry('d', at: 9));

      final first = await database.feedbackPage(owner.uid, limit: 2);
      final second = await database.feedbackPage(
        owner.uid,
        after: first.last,
        limit: 2,
      );

      expect([...first, ...second].map((e) => e.id), ['a', 'b', 'c', 'd']);
    },
  );

  test('updating the owner keeps existing feedback', () async {
    await database.insertFeedback(entry('a'));
    await database.upsertOwner(
      DeviceOwner(uid: owner.uid, name: 'Renamed', email: owner.email),
    );
    expect(await database.countFeedback(owner.uid), 1);
  });

  test('a failed insert leaves no partial rows', () async {
    await database.insertFeedback(entry('a'));
    await expectLater(database.insertFeedback(entry('a')), throwsA(anything));
    expect(await database.countFeedback(owner.uid), 1);
  });

  test('a failed submission removes files already copied', () async {
    store.failAfter = 1;
    final repository = FeedbackRepository(database, store);

    await expectLater(
      repository.submit(
        id: 'x',
        ownerId: owner.uid,
        submitter: entry('x').submitter,
        bug: entry('x').bug,
        attachments: [attachment('1.png'), attachment('2.png')],
      ),
      throwsException,
    );

    expect(store.deleted, ['content://fb_x_1.png']);
    expect(await database.countFeedback(owner.uid), 0);
  });

  test('a saved submission clears the picker copy', () async {
    final temp = await Directory.systemTemp.createTemp('picker_test');
    addTearDown(() => temp.delete(recursive: true));
    final picked = await File('${temp.path}/shot.png').writeAsString('x');

    await FeedbackRepository(database, store).submit(
      id: 'x',
      ownerId: owner.uid,
      submitter: entry('x').submitter,
      bug: entry('x').bug,
      attachments: [
        DraftAttachment(
          path: picked.path,
          name: 'shot.png',
          mimeType: 'image/png',
          sizeBytes: 1,
        ),
      ],
    );

    expect(picked.existsSync(), isFalse);
    expect(await database.countFeedback(owner.uid), 1);
  });

  test(
    'exports all pages in the five-column format and removes temp files',
    () async {
      final temp = await Directory.systemTemp.createTemp('export_test');
      addTearDown(() => temp.delete(recursive: true));
      store.reader = (path) => File(path).readAsString();
      for (var i = 0; i < 5; i++) {
        await database.insertFeedback(
          entry(
            'id$i',
            at: i,
            description: i == 0 ? '=HYPERLINK("http://evil")' : 'Broken $i',
            media: const [
              StoredMedia(
                fileName: 'a.png',
                mimeType: 'image/png',
                uri: 'content://1',
                displayPath: 'Download/Feedbackly/Media/a.png',
                sizeBytes: 1,
              ),
            ],
          ),
        );
      }

      final result = await CsvExportService(
        database: database,
        mediaStore: store,
        temporaryDirectory: () async => temp,
        clock: () => DateTime(2026, 12, 5, 10, 30),
        pageSize: 2,
      ).exportCsv(owner);

      expect(result.count, 5);
      expect(
        result.displayPath,
        'Download/Feedbackly/Exports/feedback_20261205_103000.csv',
      );
      final csv = store.contents.values.single;
      expect(
        csv,
        contains(
          '"Device Owner","User Details","Bug/Issue","User Device",'
          '"Description and Media Links"\r\n',
        ),
      );
      expect('Asha <asha@example.com>'.allMatches(csv), hasLength(5));
      expect(csv, contains('"\'=HYPERLINK(""http://evil"")'));
      expect(csv, contains('Download/Feedbackly/Media/a.png'));
      expect(temp.listSync(), isEmpty);
    },
  );
}

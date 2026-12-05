import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/app_logger.dart';
import '../data/database_service.dart';
import '../data/models.dart';
import 'media_store_service.dart';

/// Coordinates shared storage and the database for one submission.
class FeedbackRepository {
  FeedbackRepository(this._database, this._mediaStore);

  static const String mediaDirectory = 'Feedbackly/Media';

  final DatabaseService _database;
  final MediaStoreService _mediaStore;

  /// All or nothing: if any step fails, files already copied are removed.
  Future<void> submit({
    required String id,
    required String ownerId,
    required Submitter submitter,
    required BugReport bug,
    required List<DraftAttachment> attachments,
  }) async {
    final saved = <StoredMedia>[];
    try {
      for (final (index, attachment) in attachments.indexed) {
        // Generated name: no user-controlled text reaches the file system.
        final fileName =
            'fb_${id}_${index + 1}${p.extension(attachment.path).toLowerCase()}';
        final file = await _mediaStore.saveToDownloads(
          sourcePath: attachment.path,
          fileName: fileName,
          mimeType: attachment.mimeType,
          directory: mediaDirectory,
        );
        saved.add(
          StoredMedia(
            fileName: fileName,
            mimeType: attachment.mimeType,
            uri: file.uri,
            displayPath: file.displayPath,
            sizeBytes: attachment.sizeBytes,
          ),
        );
      }
      await _database.insertFeedback(
        FeedbackEntry(
          id: id,
          ownerId: ownerId,
          submitter: Submitter(
            name: submitter.name.trim(),
            email: submitter.email.trim(),
            contact: submitter.contact.trim(),
          ),
          bug: bug.copyWith(
            title: bug.title.trim(),
            description: bug.description.trim(),
            userDevice: bug.userDevice.trim(),
          ),
          createdAt: DateTime.now(),
          media: saved,
        ),
      );
    } catch (_) {
      for (final media in saved) {
        try {
          await _mediaStore.delete(media.uri);
        } catch (e, stack) {
          AppLogger.error('Could not remove orphaned media', e, stack);
        }
      }
      rethrow;
    }
    await _discardPickerCopies(attachments);
  }

  /// The picker hands out copies in the app cache. Once the entry is saved they
  /// are only a leftover of someone's personal media.
  Future<void> _discardPickerCopies(List<DraftAttachment> attachments) async {
    for (final attachment in attachments) {
      try {
        final file = File(attachment.path);
        if (await file.exists()) await file.delete();
      } on FileSystemException catch (e, stack) {
        AppLogger.error('Could not clear cached media', e, stack);
      }
    }
  }
}

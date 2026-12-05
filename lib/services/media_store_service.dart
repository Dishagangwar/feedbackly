import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

typedef SavedFile = ({String uri, String displayPath});

/// Writes files to user-visible shared storage.
abstract interface class MediaStoreService {
  /// Copies [sourcePath] into `Download/<directory>/<fileName>`.
  Future<SavedFile> saveToDownloads({
    required String sourcePath,
    required String fileName,
    required String mimeType,
    required String directory,
  });

  Future<void> delete(String uri);
}

/// Android: MediaStore through a platform channel (see MainActivity.kt).
class AndroidMediaStoreService implements MediaStoreService {
  static const MethodChannel _channel = MethodChannel('feedbackly/media_store');

  @override
  Future<SavedFile> saveToDownloads({
    required String sourcePath,
    required String fileName,
    required String mimeType,
    required String directory,
  }) async {
    final result = await _channel.invokeMapMethod<String, String>(
      'saveToDownloads',
      {
        'sourcePath': sourcePath,
        'fileName': fileName,
        'mimeType': mimeType,
        'directory': directory,
      },
    );
    return (uri: result!['uri']!, displayPath: result['displayPath']!);
  }

  @override
  Future<void> delete(String uri) =>
      _channel.invokeMethod<void>('delete', {'uri': uri});
}

/// iOS has no shared Downloads folder; files go to the app's Documents
/// directory, which is exposed in the Files app.
class DocumentsMediaStoreService implements MediaStoreService {
  @override
  Future<SavedFile> saveToDownloads({
    required String sourcePath,
    required String fileName,
    required String mimeType,
    required String directory,
  }) async {
    final root = await getApplicationDocumentsDirectory();
    final target = Directory(p.join(root.path, directory));
    await target.create(recursive: true);
    final file = await File(sourcePath).copy(p.join(target.path, fileName));
    return (
      uri: file.uri.toString(),
      displayPath: p.join('Documents', directory, fileName),
    );
  }

  @override
  Future<void> delete(String uri) async {
    final file = File.fromUri(Uri.parse(uri));
    if (await file.exists()) await file.delete();
  }
}

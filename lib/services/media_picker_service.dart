import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../data/models.dart';

enum MediaSource { gallery, cameraPhoto, cameraVideo }

abstract interface class MediaPickerService {
  Future<List<DraftAttachment>> pick(MediaSource source);

  /// Android may kill the activity while the camera is open.
  Future<List<DraftAttachment>> recoverLost();
}

/// Uses the system photo picker and camera app, so no media or camera
/// permission is requested.
class ImagePickerMediaService implements MediaPickerService {
  final ImagePicker _picker = ImagePicker();

  static const Map<String, String> _mimeTypes = {
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.png': 'image/png',
    '.gif': 'image/gif',
    '.webp': 'image/webp',
    '.heic': 'image/heic',
    '.mp4': 'video/mp4',
    '.mov': 'video/quicktime',
    '.webm': 'video/webm',
    '.3gp': 'video/3gpp',
    '.mkv': 'video/x-matroska',
  };

  @override
  Future<List<DraftAttachment>> pick(MediaSource source) async {
    final files = switch (source) {
      MediaSource.gallery => await _picker.pickMultipleMedia(),
      MediaSource.cameraPhoto => [
        ?await _picker.pickImage(source: ImageSource.camera),
      ],
      MediaSource.cameraVideo => [
        ?await _picker.pickVideo(
          source: ImageSource.camera,
          maxDuration: const Duration(seconds: 60),
        ),
      ],
    };
    return _describe(files);
  }

  @override
  Future<List<DraftAttachment>> recoverLost() async {
    final response = await _picker.retrieveLostData();
    return _describe(response.files ?? const []);
  }

  /// Anything that is not a known image or video type is dropped.
  Future<List<DraftAttachment>> _describe(List<XFile> files) async {
    final result = <DraftAttachment>[];
    for (final file in files) {
      final mime = _mimeTypes[p.extension(file.path).toLowerCase()];
      if (mime == null) continue;
      result.add(
        DraftAttachment(
          path: file.path,
          name: p.basename(file.path),
          mimeType: mime,
          sizeBytes: await file.length(),
        ),
      );
    }
    return result;
  }
}

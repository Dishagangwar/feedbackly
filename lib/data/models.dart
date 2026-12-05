import 'package:equatable/equatable.dart';

/// The Google account that owns this installation.
class DeviceOwner extends Equatable {
  const DeviceOwner({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
  });

  final String uid;
  final String name;
  final String email;
  final String? photoUrl;

  @override
  List<Object?> get props => [uid, name, email, photoUrl];
}

/// The person giving feedback.
class Submitter extends Equatable {
  const Submitter({this.name = '', this.email = '', this.contact = ''});

  final String name;
  final String email;
  final String contact;

  Submitter copyWith({String? name, String? email, String? contact}) =>
      Submitter(
        name: name ?? this.name,
        email: email ?? this.email,
        contact: contact ?? this.contact,
      );

  @override
  List<Object?> get props => [name, email, contact];
}

enum BugCategory {
  crash('Crash'),
  functional('Not working'),
  visual('UI glitch'),
  performance('Slow'),
  other('Other');

  const BugCategory(this.label);
  final String label;
}

enum BugSeverity {
  low('Low'),
  medium('Medium'),
  high('High'),
  critical('Critical');

  const BugSeverity(this.label);
  final String label;
}

class BugReport extends Equatable {
  const BugReport({
    this.title = '',
    this.description = '',
    this.category = BugCategory.functional,
    this.severity = BugSeverity.medium,
    this.userDevice = '',
  });

  final String title;
  final String description;
  final BugCategory category;
  final BugSeverity severity;

  /// Device on which the submitter saw the issue.
  final String userDevice;

  BugReport copyWith({
    String? title,
    String? description,
    BugCategory? category,
    BugSeverity? severity,
    String? userDevice,
  }) => BugReport(
    title: title ?? this.title,
    description: description ?? this.description,
    category: category ?? this.category,
    severity: severity ?? this.severity,
    userDevice: userDevice ?? this.userDevice,
  );

  @override
  List<Object?> get props => [
    title,
    description,
    category,
    severity,
    userDevice,
  ];
}

/// A file picked by the submitter that has not been saved yet.
class DraftAttachment extends Equatable {
  const DraftAttachment({
    required this.path,
    required this.name,
    required this.mimeType,
    required this.sizeBytes,
  });

  final String path;
  final String name;
  final String mimeType;
  final int sizeBytes;

  bool get isVideo => mimeType.startsWith('video/');

  @override
  List<Object?> get props => [path, name, mimeType, sizeBytes];
}

/// A file that has been written to shared storage.
class StoredMedia extends Equatable {
  const StoredMedia({
    required this.fileName,
    required this.mimeType,
    required this.uri,
    required this.displayPath,
    required this.sizeBytes,
  });

  final String fileName;
  final String mimeType;

  /// MediaStore content URI (or file URI on legacy devices and iOS).
  final String uri;

  /// Human readable location, e.g. `Download/Feedbackly/Media/x.jpg`.
  final String displayPath;
  final int sizeBytes;

  @override
  List<Object?> get props => [fileName, mimeType, uri, displayPath, sizeBytes];
}

class FeedbackEntry extends Equatable {
  const FeedbackEntry({
    required this.id,
    required this.ownerId,
    required this.submitter,
    required this.bug,
    required this.createdAt,
    this.media = const [],
  });

  final String id;
  final String ownerId;
  final Submitter submitter;
  final BugReport bug;
  final DateTime createdAt;
  final List<StoredMedia> media;

  @override
  List<Object?> get props => [id, ownerId, submitter, bug, createdAt, media];
}

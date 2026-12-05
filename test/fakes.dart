import 'package:feedbackly/data/database_service.dart';
import 'package:feedbackly/data/models.dart';
import 'package:feedbackly/services/auth_service.dart';
import 'package:feedbackly/services/biometric_service.dart';
import 'package:feedbackly/services/device_info_service.dart';
import 'package:feedbackly/services/media_picker_service.dart';
import 'package:feedbackly/services/media_store_service.dart';
import 'package:feedbackly/services/owner_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const owner = DeviceOwner(uid: 'u1', name: 'Asha', email: 'asha@example.com');
const stranger = DeviceOwner(
  uid: 'u2',
  name: 'Ravi',
  email: 'ravi@example.com',
);

DatabaseService memoryDatabase() {
  sqfliteFfiInit();
  return DatabaseService(
    (options) => databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: options,
    ),
  );
}

FeedbackEntry entry(
  String id, {
  int at = 1000,
  String description = 'It crashes on launch',
  List<StoredMedia> media = const [],
}) => FeedbackEntry(
  id: id,
  ownerId: owner.uid,
  submitter: const Submitter(
    name: 'Meera',
    email: 'meera@example.com',
    contact: '9876543210',
  ),
  bug: BugReport(
    title: 'Crash',
    description: description,
    userDevice: 'Pixel 8a',
  ),
  createdAt: DateTime.fromMillisecondsSinceEpoch(at),
  media: media,
);

class FakeAuth implements AuthService {
  FakeAuth({this.signInAs = owner, this.currentUser});

  DeviceOwner signInAs;
  AuthFailure? failure;
  int signOuts = 0;

  @override
  DeviceOwner? currentUser;

  @override
  bool isConfigured = true;

  @override
  Future<DeviceOwner> signInWithGoogle() async {
    if (failure != null) throw failure!;
    return currentUser = signInAs;
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    currentUser = null;
  }
}

class FakeOwnerStore implements OwnerStore {
  FakeOwnerStore([this.bound]);

  DeviceOwner? bound;

  @override
  Future<DeviceOwner?> read() async => bound;

  @override
  Future<void> bind(DeviceOwner owner) async => bound = owner;
}

class FakeBiometrics implements BiometricService {
  FakeBiometrics(this.result);

  VerificationResult result;

  @override
  Future<VerificationResult> verifyOwner(String reason) async => result;
}

class FakeMediaStore implements MediaStoreService {
  final List<String> saved = [];
  final List<String> deleted = [];
  final Map<String, String> contents = {};

  /// Throw once this many files have been saved.
  int? failAfter;
  Future<String> Function(String path)? reader;

  @override
  Future<SavedFile> saveToDownloads({
    required String sourcePath,
    required String fileName,
    required String mimeType,
    required String directory,
  }) async {
    if (failAfter != null && saved.length >= failAfter!) {
      throw Exception('disk full');
    }
    if (reader != null) contents[fileName] = await reader!(sourcePath);
    saved.add(fileName);
    return (
      uri: 'content://$fileName',
      displayPath: 'Download/$directory/$fileName',
    );
  }

  @override
  Future<void> delete(String uri) async => deleted.add(uri);
}

class FakePicker implements MediaPickerService {
  List<DraftAttachment> next = const [];

  @override
  Future<List<DraftAttachment>> pick(MediaSource source) async => next;

  @override
  Future<List<DraftAttachment>> recoverLost() async => const [];
}

class FakeDeviceInfo implements DeviceInfoService {
  @override
  Future<String> describe() async => 'Google Pixel 8a, Android 16';
}

DraftAttachment attachment(String name, {int size = 10}) => DraftAttachment(
  path: '/cache/$name',
  name: name,
  mimeType: 'image/png',
  sizeBytes: size,
);

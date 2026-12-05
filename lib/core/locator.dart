import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:path_provider/path_provider.dart';

import '../data/database_service.dart';
import '../data/encrypted_database.dart';
import '../services/auth_service.dart';
import '../services/biometric_service.dart';
import '../services/device_info_service.dart';
import '../services/export_service.dart';
import '../services/feedback_repository.dart';
import '../services/media_picker_service.dart';
import '../services/media_store_service.dart';
import '../services/owner_store.dart';
import 'app_logger.dart';

final GetIt locator = GetIt.instance;

Future<void> setupLocator() async {
  var firebaseReady = true;
  try {
    await Firebase.initializeApp();
  } catch (e, stack) {
    // No google-services.json: the login screen explains what is missing.
    firebaseReady = false;
    AppLogger.error('Firebase is not configured', e, stack);
  }

  locator
    ..registerLazySingleton(
      // Never wipe on a decryption error: that would silently destroy the
      // database key and release the owner binding.
      () => const FlutterSecureStorage(
        aOptions: AndroidOptions(resetOnError: false),
      ),
    )
    ..registerLazySingleton(
      () => DatabaseService(encryptedDatabaseOpener(locator())),
    )
    ..registerLazySingleton<AuthService>(
      () => FirebaseAuthService(isConfigured: firebaseReady),
    )
    ..registerLazySingleton<OwnerStore>(() => SecureOwnerStore(locator()))
    ..registerLazySingleton<BiometricService>(LocalBiometricService.new)
    ..registerLazySingleton<MediaStoreService>(
      () => Platform.isAndroid
          ? AndroidMediaStoreService()
          : DocumentsMediaStoreService(),
    )
    ..registerLazySingleton<MediaPickerService>(ImagePickerMediaService.new)
    ..registerLazySingleton<DeviceInfoService>(PlatformDeviceInfoService.new)
    ..registerLazySingleton(() => FeedbackRepository(locator(), locator()))
    ..registerLazySingleton<ExportService>(
      () => CsvExportService(
        database: locator(),
        mediaStore: locator(),
        temporaryDirectory: getTemporaryDirectory,
      ),
    );
}

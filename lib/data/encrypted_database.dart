import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart' as cipher;

import 'database_service.dart';

const String _keyName = 'database_key';

/// Opens the SQLCipher database. The 256-bit key is generated on first launch
/// and kept in secure storage (Android Keystore / iOS Keychain).
DatabaseOpener encryptedDatabaseOpener(FlutterSecureStorage storage) {
  return (options) async {
    var key = await storage.read(key: _keyName);
    if (key == null) {
      final random = Random.secure();
      key = base64UrlEncode(List.generate(32, (_) => random.nextInt(256)));
      await storage.write(key: _keyName, value: key);
    }
    return cipher.openDatabase(
      p.join(await cipher.getDatabasesPath(), 'feedbackly.db'),
      password: key,
      version: options.version,
      onConfigure: options.onConfigure,
      onCreate: options.onCreate,
    );
  };
}

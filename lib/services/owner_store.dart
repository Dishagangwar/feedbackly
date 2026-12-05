import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/models.dart';

/// Remembers which account this installation is bound to.
abstract interface class OwnerStore {
  Future<DeviceOwner?> read();
  Future<void> bind(DeviceOwner owner);
}

class SecureOwnerStore implements OwnerStore {
  SecureOwnerStore(this._storage);

  static const String _key = 'bound_owner';

  final FlutterSecureStorage _storage;

  @override
  Future<DeviceOwner?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return DeviceOwner(
      uid: json['uid'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
    );
  }

  @override
  Future<void> bind(DeviceOwner owner) => _storage.write(
    key: _key,
    value: jsonEncode({
      'uid': owner.uid,
      'name': owner.name,
      'email': owner.email,
    }),
  );
}

import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'i_local_storage.dart';

class SecureStorageService implements ILocalStorage {
  final FlutterSecureStorage _secureStorage;
  final Map<String, String> _cache = {};

  SecureStorageService(this._secureStorage);

  @override
  Future<void> init() async {
    try {
      final allValues = await _secureStorage.readAll();
      _cache.addAll(allValues);
    } catch (_) {
      // Fallback if secure storage read fails during startup
    }
  }

  @override
  Future<void> write<T>(String key, T value) async {
    final String stringValue = value is String ? value : jsonEncode(value);
    _cache[key] = stringValue;
    await _secureStorage.write(key: key, value: stringValue);
  }

  @override
  T? read<T>(String key) {
    final value = _cache[key];
    if (value == null) return null;
    if (value is T) {
      return value as T;
    }
    if (T != String) {
      try {
        return jsonDecode(value) as T;
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  @override
  Future<void> delete(String key) async {
    _cache.remove(key);
    await _secureStorage.delete(key: key);
  }

  @override
  Future<void> deleteAll() async {
    _cache.clear();
    await _secureStorage.deleteAll();
  }

  @override
  Future<bool> containsKey(String key) async {
    return _cache.containsKey(key);
  }
}

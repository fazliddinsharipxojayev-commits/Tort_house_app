import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Telefonda saqlanadigan ma’lumotlar (savat, filial, manzillar va h.k.).
abstract interface class LocalStore {
  String? read(String key);
  void write(String key, String? value);
}

class MemoryStore implements LocalStore {
  MemoryStore([Map<String, String>? initial]) : _values = {...?initial};

  final Map<String, String> _values;

  @override
  String? read(String key) => _values[key];

  @override
  void write(String key, String? value) {
    if (value == null) {
      _values.remove(key);
    } else {
      _values[key] = value;
    }
  }
}

class DeviceStore implements LocalStore {
  DeviceStore._(this._prefs);

  static const _prefix = 'th.';

  static Future<LocalStore> open() async {
    try {
      return DeviceStore._(
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(),
        ),
      );
    } catch (_) {
      // Xotira ochilmasa ham ilova ishlayversin.
      return MemoryStore();
    }
  }

  final SharedPreferencesWithCache _prefs;

  @override
  String? read(String key) {
    try {
      return _prefs.getString('$_prefix$key');
    } catch (_) {
      return null;
    }
  }

  @override
  void write(String key, String? value) {
    final task = value == null
        ? _prefs.remove('$_prefix$key')
        : _prefs.setString('$_prefix$key', value);
    task.ignore();
  }
}

extension JsonStore on LocalStore {
  /// Buzilgan yozuv ilovani to‘xtatmasligi kerak: xato bo‘lsa `null`.
  T? readJson<T>(String key, T? Function(Object? json) parse) {
    final raw = read(key);
    if (raw == null) return null;
    try {
      return parse(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  void writeJson(String key, Object? value) =>
      write(key, value == null ? null : jsonEncode(value));
}

import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

enum LocationProblem {
  /// Telefonda joylashuv (GPS) o‘chirilgan.
  off('Telefoningizda joylashuv o‘chiq. Yoqing yoki kartani suring.'),

  /// Bu safar ruxsat berilmadi.
  denied('Joylashuvga ruxsat berilmadi. Kartani surib joyni belgilang.'),

  /// Ruxsat butunlay yopilgan: faqat sozlamalardan ochiladi.
  blocked(
    'Joylashuvga ruxsat yopiq. Sozlamalardan oching yoki kartani suring.',
  ),
  failed('Joyingiz topilmadi. Kartani surib belgilang.');

  const LocationProblem(this.message);

  final String message;

  bool get hasSettings => this == off || this == blocked;
}

class LocationResult {
  const LocationResult.found(double this.latitude, double this.longitude)
    : problem = null;
  const LocationResult.failed(LocationProblem this.problem)
    : latitude = null,
      longitude = null;

  final double? latitude;
  final double? longitude;
  final LocationProblem? problem;
}

abstract interface class LocationService {
  /// Telefon turgan joy.
  Future<LocationResult> current();

  /// Nuqtaning odam o‘qiydigan nomi, topilmasa `null`.
  Future<String?> describe(double latitude, double longitude);

  Future<void> openSettings(LocationProblem problem);
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => DeviceLocationService(),
);

class DeviceLocationService implements LocationService {
  /// Birinchi kerak bo‘lganda ochiladi: manzil xizmati yo‘q qurilmada xato
  /// joylashuvni aniqlashga xalaqit bermasin.
  late final _geocoding = Geocoding(locale: const Locale('uz'));

  @override
  Future<LocationResult> current() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.failed(LocationProblem.blocked);
      }
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        return const LocationResult.failed(LocationProblem.denied);
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.failed(LocationProblem.off);
      }
      return await _position();
    } catch (_) {
      return const LocationResult.failed(LocationProblem.failed);
    }
  }

  Future<LocationResult> _position() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return LocationResult.found(position.latitude, position.longitude);
    } catch (_) {
      // Bino ichida GPS sekin: oxirgi ma’lum joy ham yaxshi boshlanish.
      final last = await Geolocator.getLastKnownPosition();
      if (last == null) {
        return const LocationResult.failed(LocationProblem.failed);
      }
      return LocationResult.found(last.latitude, last.longitude);
    }
  }

  @override
  Future<String?> describe(double latitude, double longitude) async {
    try {
      final places = await _geocoding
          .placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 6));
      for (final place in places) {
        final label = placeLabel(
          street: place.thoroughfare ?? place.street,
          house: place.subThoroughfare,
          area: place.subLocality,
          town: place.locality ?? place.subAdministrativeArea,
        );
        if (label != null) return label;
      }
    } catch (_) {
      // Ba’zi telefonlarda manzil xizmati yo‘q: nuqtaning o‘zi yetarli.
    }
    return null;
  }

  @override
  Future<void> openSettings(LocationProblem problem) async {
    try {
      if (problem == LocationProblem.off) {
        await Geolocator.openLocationSettings();
      } else {
        await Geolocator.openAppSettings();
      }
    } catch (_) {
      // Sozlamalarni ochib bo‘lmasa, mijoz kartani o‘zi suradi.
    }
  }
}

/// «Mustaqillik ko‘chasi 12, Uychi» ko‘rinishidagi yozuv. Google qaytaradigan
/// «Unnamed Road» va «3RH2+4X» kabi kodlar mijozga tushunarsiz, ular tashlanadi.
String? placeLabel({
  String? street,
  String? house,
  String? area,
  String? town,
}) {
  String clean(String? value) {
    final text = (value ?? '').trim();
    final lower = text.toLowerCase();
    if (lower.contains('unnamed') || lower.contains('nomsiz')) return '';
    if (RegExp(
      r'^[2-9CFGHJMPQRVWX]{2,8}\+[2-9CFGHJMPQRVWX]{2,3}',
    ).hasMatch(text)) {
      return '';
    }
    return text;
  }

  final road = clean(street);
  final number = clean(house);
  final parts = <String>[
    if (road.isNotEmpty)
      number.isEmpty || road.contains(number) ? road : '$road $number',
    clean(area),
    clean(town),
  ].where((part) => part.isNotEmpty).toList();

  final unique = <String>[];
  for (final part in parts) {
    if (!unique.any((seen) => seen.contains(part))) unique.add(part);
  }
  return unique.isEmpty ? null : unique.join(', ');
}

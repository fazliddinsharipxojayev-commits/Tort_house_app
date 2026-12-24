import 'dart:math';

import '../../core/utils/dates.dart';
import '../../data/models/bakery_models.dart';

/// Buyurtma kuni va soatini tanlash qoidalari. Baza ham aynan shuni tekshiradi.
abstract final class OrderTime {
  static const _days = 30;

  /// Buyurtmaga tayyorlanish uchun minimal vaqt (daqiqa).
  static const _prepare = 120;
  static const _minuteBuffer = 1;

  /// Bugunga ulgurilmasa, ro‘yxat ertadan boshlanadi.
  static List<DateTime> days(Branch branch, DateTime now) {
    final first = dateOnly(now);
    return [
      for (var i = 0; i < _days; i++)
        if (i > 0 || slots(branch, first, now).isNotEmpty) addDays(first, i),
    ];
  }

  /// Har soatdagi vaqtlar: «09:00», «10:00» ...
  static List<String> slots(Branch branch, DateTime day, DateTime now) {
    final today = dateOnly(day) == dateOnly(now);
    final times = <String>[];
    if (today) {
      final twoHoursLater = now.add(
        const Duration(minutes: _prepare + _minuteBuffer),
      );
      if (branch.isOpenAt(twoHoursLater)) {
        times.add(_formatTime(twoHoursLater));
      }
    }

    final earliest = max(
      branch.openMinutes,
      today ? now.hour * 60 + now.minute + _prepare + _minuteBuffer : 0,
    );
    for (
      var minutes = (earliest / 60).ceil() * 60;
      minutes < branch.closeMinutes;
      minutes += 60
    ) {
      final time = '${(minutes ~/ 60).toString().padLeft(2, '0')}:00';
      if (!times.contains(time)) times.add(time);
    }
    return times;
  }

  static String _formatTime(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';
}

String dayLabel(DateTime day, DateTime now) {
  final difference = dateOnly(day).difference(dateOnly(now)).inHours;
  if (difference < 12) return 'Bugun, ${formatDay(day)}';
  if (difference < 36) return 'Ertaga';
  return '${weekdayShort(day)}, ${formatDay(day)}';
}

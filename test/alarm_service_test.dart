import 'package:clocky/models/alarm_model.dart';
import 'package:clocky/services/alarm_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AlarmModel & ID derivation', () {
    test('derives positive 31-bit non-zero IDs for arbitrary strings', () {
      const sampleIds = ['0', '-1', '1', '2', 'abc', 'alarm_1700000000', ''];
      for (final rawId in sampleIds) {
        final derived = AlarmModel.deriveNotificationId(rawId);
        expect(derived, greaterThan(0));
        expect(derived, lessThanOrEqualTo(0x7fffffff));
      }
      expect(
        AlarmModel.deriveNotificationId('1700000000001'),
        isNot(equals(AlarmModel.deriveNotificationId('1700000000002'))),
      );
    });

    test('backward-compatible deserialization of legacy v1 JSON', () {
      final legacyJson = {
        'id': '2',
        'title': 'SAT   MON',
        'timeHour': 8,
        'timeMinute': 0,
        'isEnabled': true,
        'selectedDays': [1, 6],
        'isOnce': false,
      };
      final model = AlarmModel.fromJson(legacyJson);
      expect(model.id, '2');
      expect(model.time, const TimeOfDay(hour: 8, minute: 0));
      expect(model.isEnabled, isTrue);
      expect(model.selectedDays, [1, 6]);
      expect(model.isOnce, isFalse);
      expect(model.label, '');
      expect(model.scheduleSummary, 'MON   SAT');
      expect(model.notificationId, greaterThan(0));
    });

    test('preserves custom label across toJson/fromJson roundtrip', () {
      final original = AlarmModel(
        id: '100',
        label: 'Morning Gym',
        time: const TimeOfDay(hour: 6, minute: 15),
        selectedDays: const [1, 3, 5],
      );
      final restored = AlarmModel.fromJson(original.toJson());
      expect(restored.label, 'Morning Gym');
      expect(restored.displayTitle, 'Morning Gym');
      expect(restored.scheduleSummary, 'MON   WED   FRI');
      expect(restored.notificationId, original.notificationId);
    });
  });

  group('AlarmService.computeNextTriggerTime', () {
    test('one-time alarm schedules today if future, tomorrow if past', () {
      final alarm = AlarmModel(
        id: 'once',
        time: const TimeOfDay(hour: 9, minute: 30),
        isOnce: true,
        selectedDays: const [],
      );

      final morning = DateTime(2026, 12, 19, 8, 0);
      expect(
        AlarmService.computeNextTriggerTime(alarm, now: morning),
        DateTime(2026, 12, 19, 9, 30),
      );

      final later = DateTime(2026, 12, 19, 9, 30);
      expect(
        AlarmService.computeNextTriggerTime(alarm, now: later),
        DateTime(2026, 12, 20, 9, 30),
      );
    });

    test('repeating weekday alarm skips non-selected days and wraps week', () {
      // 2026-12-15 is Tuesday (weekday == 2).
      // Alarm is set for Monday (1) and Saturday (6) at 08:00.
      final alarm = AlarmModel(
        id: 'sat_mon',
        time: const TimeOfDay(hour: 8, minute: 0),
        selectedDays: const [1, 6],
        isOnce: false,
      );

      final tuesday = DateTime(2026, 12, 15, 7, 0);
      expect(
        AlarmService.computeNextTriggerTime(alarm, now: tuesday),
        DateTime(2026, 12, 19, 8, 0), // Saturday
      );

      final saturdayAfter = DateTime(2026, 12, 19, 8, 1);
      expect(
        AlarmService.computeNextTriggerTime(alarm, now: saturdayAfter),
        DateTime(2026, 12, 21, 8, 0), // Next Monday
      );
    });

    test(
      'repeating alarm on same weekday fires today if time is in future',
      () {
        // 2026-12-19 is Saturday (weekday == 6).
        final alarm = AlarmModel(
          id: 'sat',
          time: const TimeOfDay(hour: 20, minute: 0),
          selectedDays: const [6],
          isOnce: false,
        );
        final satEvening = DateTime(2026, 12, 19, 19, 45);
        expect(
          AlarmService.computeNextTriggerTime(alarm, now: satEvening),
          DateTime(2026, 12, 19, 20, 0),
        );
      },
    );

    test('formatTimeRemaining handles <1m, hours+mins, and multi-day', () {
      final base = DateTime(2026, 12, 19, 10, 0);
      expect(
        AlarmService.formatTimeRemaining(
          base.add(const Duration(seconds: 40)),
          now: base,
        ),
        'Alarm will ring in less than a minute.',
      );
      expect(
        AlarmService.formatTimeRemaining(
          base.add(const Duration(hours: 2, minutes: 15)),
          now: base,
        ),
        'Alarm will ring in 2 hours and 15 minutes.',
      );
      expect(
        AlarmService.formatTimeRemaining(
          base.add(const Duration(days: 3, hours: 1)),
          now: base,
        ),
        'Alarm will ring in 3 days and 1 hour.',
      );
    });
  });
}

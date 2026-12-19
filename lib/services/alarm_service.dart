import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/alarm_model.dart';

class AlarmPermissionStatus {
  final bool notificationsGranted;
  final bool exactAlarmGranted;
  final bool isSupportedPlatform;

  const AlarmPermissionStatus({
    required this.notificationsGranted,
    required this.exactAlarmGranted,
    required this.isSupportedPlatform,
  });

  bool get allGranted => notificationsGranted && exactAlarmGranted;
}

class AlarmService {
  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static int stableNotificationId(AlarmModel alarm) => alarm.notificationId;

  /// Computes the next exact trigger [DateTime] for [alarm] after [now].
  static DateTime computeNextTriggerTime(AlarmModel alarm, {DateTime? now}) {
    final reference = now ?? DateTime.now();

    if (alarm.isOnce || alarm.selectedDays.isEmpty) {
      var candidate = DateTime(
        reference.year,
        reference.month,
        reference.day,
        alarm.time.hour,
        alarm.time.minute,
      );
      if (!candidate.isAfter(reference)) {
        candidate = candidate.add(const Duration(days: 1));
      }
      return candidate;
    }

    final allowedDays = alarm.selectedDays
        .where((d) => d >= 1 && d <= 7)
        .toSet();
    for (int dayOffset = 0; dayOffset <= 7; dayOffset++) {
      final candidate = DateTime(
        reference.year,
        reference.month,
        reference.day + dayOffset,
        alarm.time.hour,
        alarm.time.minute,
      );
      if (allowedDays.contains(candidate.weekday) &&
          candidate.isAfter(reference)) {
        return candidate;
      }
    }

    // Fallback (unreachable when allowedDays is non-empty).
    return DateTime(
      reference.year,
      reference.month,
      reference.day + 1,
      alarm.time.hour,
      alarm.time.minute,
    );
  }

  /// Formats a human-readable countdown string for [target].
  static String formatTimeRemaining(DateTime target, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = target.difference(reference);
    if (diff.inMinutes < 1) {
      return 'Alarm will ring in less than a minute.';
    }

    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;

    final parts = <String>[];
    if (days > 0) parts.add('$days day${days > 1 ? 's' : ''}');
    if (hours > 0) parts.add('$hours hour${hours > 1 ? 's' : ''}');
    if (minutes > 0 || parts.isEmpty) {
      parts.add('$minutes minute${minutes > 1 ? 's' : ''}');
    }

    return 'Alarm will ring in ${parts.join(' and ')}.';
  }

  static Future<void> init() async {
    if (!isSupportedPlatform) return;
    await Alarm.init();
  }

  static Future<AlarmPermissionStatus> checkPermissions() async {
    if (!isSupportedPlatform) {
      return const AlarmPermissionStatus(
        notificationsGranted: false,
        exactAlarmGranted: false,
        isSupportedPlatform: false,
      );
    }

    try {
      final notifStatus = await Permission.notification.status;
      bool exactGranted = true;
      if (_isAndroid) {
        final exactStatus = await Permission.scheduleExactAlarm.status;
        exactGranted = exactStatus.isGranted;
      }
      return AlarmPermissionStatus(
        notificationsGranted: notifStatus.isGranted,
        exactAlarmGranted: exactGranted,
        isSupportedPlatform: true,
      );
    } catch (e) {
      debugPrint('Permission check failed: $e');
      return const AlarmPermissionStatus(
        notificationsGranted: true,
        exactAlarmGranted: true,
        isSupportedPlatform: true,
      );
    }
  }

  static Future<AlarmPermissionStatus> requestPermissions() async {
    if (!isSupportedPlatform) {
      return const AlarmPermissionStatus(
        notificationsGranted: false,
        exactAlarmGranted: false,
        isSupportedPlatform: false,
      );
    }

    try {
      final notifStatus = await Permission.notification.request();
      bool exactGranted = true;
      if (_isAndroid) {
        var exactStatus = await Permission.scheduleExactAlarm.status;
        if (!exactStatus.isGranted) {
          exactStatus = await Permission.scheduleExactAlarm.request();
        }
        exactGranted = exactStatus.isGranted;
      }
      return AlarmPermissionStatus(
        notificationsGranted: notifStatus.isGranted,
        exactAlarmGranted: exactGranted,
        isSupportedPlatform: true,
      );
    } catch (e) {
      debugPrint('Permission request failed: $e');
      return const AlarmPermissionStatus(
        notificationsGranted: true,
        exactAlarmGranted: true,
        isSupportedPlatform: true,
      );
    }
  }

  static Future<DateTime?> scheduleAlarm(
    AlarmModel alarm, {
    DateTime? overrideDateTime,
  }) async {
    final triggerTime = overrideDateTime ?? computeNextTriggerTime(alarm);
    if (!isSupportedPlatform) return triggerTime;

    final bodyText = alarm.displayTitle.isNotEmpty
        ? '${alarm.formattedHourMinute} ${alarm.period} • ${alarm.displayTitle}'
        : 'Tap to stop or snooze alarm';

    final alarmSettings = AlarmSettings(
      id: stableNotificationId(alarm),
      dateTime: triggerTime,
      assetAudioPath: 'assets/audio/alarm.mp3',
      loopAudio: true,
      vibrate: true,
      warningNotificationOnKill: defaultTargetPlatform == TargetPlatform.iOS,
      androidFullScreenIntent: true,
      volumeSettings: VolumeSettings.fade(
        volume: 0.9,
        fadeDuration: const Duration(seconds: 2),
        volumeEnforced: true,
      ),
      notificationSettings: NotificationSettings(
        title: 'Clocky Alarm',
        body: bodyText,
        stopButton: 'Stop',
      ),
    );

    await Alarm.set(alarmSettings: alarmSettings);
    return triggerTime;
  }

  static Future<DateTime?> snoozeAlarm(
    AlarmModel alarm, {
    Duration duration = const Duration(minutes: 5),
  }) async {
    final snoozeTime = DateTime.now().add(duration);
    if (!isSupportedPlatform) return snoozeTime;

    await Alarm.stop(stableNotificationId(alarm));
    return scheduleAlarm(alarm, overrideDateTime: snoozeTime);
  }

  static Future<void> cancelAlarm(AlarmModel alarm) async {
    if (!isSupportedPlatform) return;
    await Alarm.stop(stableNotificationId(alarm));
  }

  static Future<void> stopById(int id) async {
    if (!isSupportedPlatform) return;
    await Alarm.stop(id);
  }

  static Future<bool> hasRingingAlarms() async {
    if (!isSupportedPlatform) return false;
    try {
      return await Alarm.isRinging();
    } catch (e) {
      debugPrint('Failed checking ringing alarms: $e');
      return false;
    }
  }

  static Future<List<AlarmSettings>> getRingingAlarms() async {
    if (!isSupportedPlatform) return const [];
    try {
      final alarms = await Alarm.getAlarms();
      final ringing = <AlarmSettings>[];
      for (final item in alarms) {
        if (await Alarm.isRinging(item.id)) {
          ringing.add(item);
        }
      }
      return ringing;
    } catch (e) {
      debugPrint('Failed fetching ringing alarms: $e');
      return const [];
    }
  }

  /// Reconciles persisted alarms with the native scheduler without disturbing
  /// any alarm that is currently ringing.
  static Future<void> reconcileAlarms(List<AlarmModel> alarms) async {
    if (!isSupportedPlatform) return;

    final scheduled = await Alarm.getAlarms();
    final enabledIds = <int>{};

    for (final alarm in alarms) {
      final id = stableNotificationId(alarm);
      if (alarm.isEnabled) {
        enabledIds.add(id);
        final isCurrentlyRinging = await Alarm.isRinging(id);
        if (isCurrentlyRinging) continue;

        final existing = scheduled.where((s) => s.id == id).firstOrNull;
        final expectedTrigger = computeNextTriggerTime(alarm);
        if (existing == null ||
            existing.dateTime.difference(expectedTrigger).abs().inSeconds > 5) {
          await scheduleAlarm(alarm, overrideDateTime: expectedTrigger);
        }
      } else {
        final isCurrentlyRinging = await Alarm.isRinging(id);
        if (!isCurrentlyRinging && scheduled.any((s) => s.id == id)) {
          await Alarm.stop(id);
        }
      }
    }

    // Clean up orphaned native alarms that no longer exist in app storage.
    for (final item in scheduled) {
      if (!enabledIds.contains(item.id) && !(await Alarm.isRinging(item.id))) {
        await Alarm.stop(item.id);
      }
    }
  }
}

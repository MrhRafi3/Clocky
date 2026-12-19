import 'package:flutter/material.dart';

class AlarmModel {
  static const List<String> _dayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  final String id;
  final int notificationId;
  final String label;
  final TimeOfDay time;
  bool isEnabled;
  final List<int> selectedDays;
  final bool isOnce;

  AlarmModel({
    required this.id,
    int? notificationId,
    String? title,
    String? label,
    required this.time,
    this.isEnabled = true,
    List<int>? selectedDays,
    this.isOnce = false,
  }) : notificationId = _sanitizeNotificationId(notificationId, id),
       label = (label ?? _extractLegacyLabel(title)).trim(),
       selectedDays = List<int>.from(
         selectedDays ?? const [1, 2, 3, 4, 5, 6, 7],
       );

  /// Backward-compatible title getter used by existing UI and serialization.
  String get title => displayTitle;

  String get displayTitle => label.isNotEmpty ? label : scheduleSummary;

  String get scheduleSummary {
    if (isOnce || selectedDays.isEmpty) return 'Once';
    final uniqueDays = selectedDays.toSet().toList()..sort();
    if (uniqueDays.length == 7) return 'Everyday';
    if (uniqueDays.length == 5 &&
        uniqueDays.contains(1) &&
        uniqueDays.contains(2) &&
        uniqueDays.contains(3) &&
        uniqueDays.contains(4) &&
        uniqueDays.contains(5)) {
      return 'Weekdays';
    }
    if (uniqueDays.length == 2 &&
        uniqueDays.contains(6) &&
        uniqueDays.contains(7)) {
      return 'Weekends';
    }
    return uniqueDays
        .where((d) => d >= 1 && d <= 7)
        .map((d) => _dayNames[d - 1].toUpperCase())
        .join('   ');
  }

  String get formattedHourMinute {
    final int h = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final String min = time.minute.toString().padLeft(2, '0');
    final String hour = h.toString().padLeft(2, '0');
    return '$hour:$min';
  }

  String get period => time.period == DayPeriod.am ? 'AM' : 'PM';

  AlarmModel copyWith({
    String? id,
    int? notificationId,
    String? label,
    TimeOfDay? time,
    bool? isEnabled,
    List<int>? selectedDays,
    bool? isOnce,
  }) {
    return AlarmModel(
      id: id ?? this.id,
      notificationId: notificationId ?? this.notificationId,
      label: label ?? this.label,
      time: time ?? this.time,
      isEnabled: isEnabled ?? this.isEnabled,
      selectedDays: selectedDays ?? this.selectedDays,
      isOnce: isOnce ?? this.isOnce,
    );
  }

  /// Derives a collision-resistant positive 31-bit integer ID (`1..2147483647`).
  ///
  /// The `alarm` plugin rejects `0` and `-1` and requires 32-bit signed ints.
  static int deriveNotificationId(String rawId) {
    var hash = 0x811c9dc5;
    for (final codeUnit in rawId.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    final masked = hash & 0x7fffffff;
    return masked == 0 ? 1 : masked;
  }

  static int _sanitizeNotificationId(int? candidate, String rawId) {
    if (candidate != null && candidate > 0 && candidate <= 0x7fffffff) {
      return candidate;
    }
    return deriveNotificationId(rawId);
  }

  static String _extractLegacyLabel(String? legacyTitle) {
    if (legacyTitle == null) return '';
    final trimmed = legacyTitle.trim();
    if (trimmed.isEmpty) return '';
    const autoTitles = {'Once', 'Everyday', 'Weekdays', 'Weekends'};
    if (autoTitles.contains(trimmed)) return '';
    final tokens = trimmed.split(RegExp(r'\s+'));
    final upperDayTokens = _dayNames.map((d) => d.toUpperCase()).toSet();
    if (tokens.isNotEmpty && tokens.every(upperDayTokens.contains)) {
      return '';
    }
    return trimmed;
  }

  factory AlarmModel.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString();
    final rawHour = (json['timeHour'] as num?)?.toInt() ?? 0;
    final rawMinute = (json['timeMinute'] as num?)?.toInt() ?? 0;
    final rawDays =
        (json['selectedDays'] as List<dynamic>?)
            ?.map((e) => (e as num).toInt())
            .where((d) => d >= 1 && d <= 7)
            .toList() ??
        [1, 2, 3, 4, 5, 6, 7];

    return AlarmModel(
      id: id.isEmpty ? DateTime.now().millisecondsSinceEpoch.toString() : id,
      notificationId: (json['notificationId'] as num?)?.toInt(),
      label: json['label'] as String?,
      title: json['title'] as String?,
      time: TimeOfDay(
        hour: rawHour.clamp(0, 23),
        minute: rawMinute.clamp(0, 59),
      ),
      isEnabled: json['isEnabled'] as bool? ?? true,
      selectedDays: rawDays,
      isOnce: json['isOnce'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'notificationId': notificationId,
      'label': label,
      'title': displayTitle,
      'timeHour': time.hour,
      'timeMinute': time.minute,
      'isEnabled': isEnabled,
      'selectedDays': selectedDays,
      'isOnce': isOnce,
    };
  }
}

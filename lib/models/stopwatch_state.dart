class LapRecord {
  final int lapNumber;
  final Duration lapTime;
  final Duration totalTime;

  const LapRecord({
    required this.lapNumber,
    required this.lapTime,
    required this.totalTime,
  });

  factory LapRecord.fromJson(Map<String, dynamic> json) {
    return LapRecord(
      lapNumber: (json['lapNumber'] as num?)?.toInt() ?? 1,
      lapTime: Duration(milliseconds: (json['lapMs'] as num?)?.toInt() ?? 0),
      totalTime: Duration(
        milliseconds: (json['totalMs'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'lapNumber': lapNumber,
    'lapMs': lapTime.inMilliseconds,
    'totalMs': totalTime.inMilliseconds,
  };
}

class StopwatchState {
  final bool isRunning;
  final int? startedAtEpochMs;
  final int accumulatedMs;
  final int lastLapMarkMs;
  final List<LapRecord> laps;

  const StopwatchState({
    this.isRunning = false,
    this.startedAtEpochMs,
    this.accumulatedMs = 0,
    this.lastLapMarkMs = 0,
    this.laps = const [],
  });

  Duration elapsedAt({int? nowEpochMs}) {
    final now = nowEpochMs ?? DateTime.now().millisecondsSinceEpoch;
    final runningDelta = (isRunning && startedAtEpochMs != null)
        ? (now - startedAtEpochMs!).clamp(0, 1 << 52)
        : 0;
    final totalMs = (accumulatedMs + runningDelta).clamp(0, 1 << 52);
    return Duration(milliseconds: totalMs);
  }

  StopwatchState start({int? nowEpochMs}) {
    if (isRunning) return this;
    return StopwatchState(
      isRunning: true,
      startedAtEpochMs: nowEpochMs ?? DateTime.now().millisecondsSinceEpoch,
      accumulatedMs: accumulatedMs,
      lastLapMarkMs: lastLapMarkMs,
      laps: laps,
    );
  }

  StopwatchState pause({int? nowEpochMs}) {
    if (!isRunning) return this;
    final total = elapsedAt(nowEpochMs: nowEpochMs).inMilliseconds;
    return StopwatchState(
      isRunning: false,
      startedAtEpochMs: null,
      accumulatedMs: total,
      lastLapMarkMs: lastLapMarkMs,
      laps: laps,
    );
  }

  StopwatchState reset() => const StopwatchState();

  StopwatchState recordLap({int? nowEpochMs}) {
    if (!isRunning) return this;
    final totalMs = elapsedAt(nowEpochMs: nowEpochMs).inMilliseconds;
    final lapDiffMs = (totalMs - lastLapMarkMs).clamp(0, totalMs);
    final updatedLaps = <LapRecord>[
      LapRecord(
        lapNumber: laps.length + 1,
        lapTime: Duration(milliseconds: lapDiffMs),
        totalTime: Duration(milliseconds: totalMs),
      ),
      ...laps,
    ];
    return StopwatchState(
      isRunning: isRunning,
      startedAtEpochMs: startedAtEpochMs,
      accumulatedMs: accumulatedMs,
      lastLapMarkMs: totalMs,
      laps: updatedLaps,
    );
  }

  factory StopwatchState.fromJson(Map<String, dynamic> json) {
    final rawLaps = json['laps'] as List<dynamic>? ?? const [];
    return StopwatchState(
      isRunning: json['isRunning'] as bool? ?? false,
      startedAtEpochMs: (json['startedAtEpochMs'] as num?)?.toInt(),
      accumulatedMs: (json['accumulatedMs'] as num?)?.toInt() ?? 0,
      lastLapMarkMs: (json['lastLapMarkMs'] as num?)?.toInt() ?? 0,
      laps: rawLaps
          .whereType<Map<String, dynamic>>()
          .map(LapRecord.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'isRunning': isRunning,
    'startedAtEpochMs': startedAtEpochMs,
    'accumulatedMs': accumulatedMs,
    'lastLapMarkMs': lastLapMarkMs,
    'laps': laps.map((l) => l.toJson()).toList(),
  };

  static String formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    final hundredths = twoDigits(duration.inMilliseconds.remainder(1000) ~/ 10);
    if (hours > 0) {
      return '$hours:$minutes:$seconds.$hundredths';
    }
    return '$minutes:$seconds.$hundredths';
  }
}

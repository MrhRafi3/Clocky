import 'package:clocky/models/stopwatch_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StopwatchState', () {
    test('formats sub-hour and >=1h durations accurately', () {
      expect(
        StopwatchState.formatDuration(
          const Duration(minutes: 4, seconds: 5, milliseconds: 230),
        ),
        '04:05.23',
      );
      expect(
        StopwatchState.formatDuration(
          const Duration(hours: 1, minutes: 2, seconds: 3, milliseconds: 90),
        ),
        '1:02:03.09',
      );
    });

    test('persists running state and restores elapsed time across restart', () {
      const startEpoch = 1700000000000;
      var state = const StopwatchState().start(nowEpochMs: startEpoch);
      state = state.recordLap(nowEpochMs: startEpoch + 5500);
      state = state.pause(nowEpochMs: startEpoch + 12340);

      final restoredPaused = StopwatchState.fromJson(state.toJson());
      expect(restoredPaused.isRunning, isFalse);
      expect(
        restoredPaused.elapsedAt(nowEpochMs: startEpoch + 99999).inMilliseconds,
        12340,
      );
      expect(restoredPaused.laps.length, 1);
      expect(restoredPaused.laps.first.lapTime.inMilliseconds, 5500);

      // Resume and simulate app restart while running
      final resumed = restoredPaused.start(nowEpochMs: startEpoch + 20000);
      final restoredRunning = StopwatchState.fromJson(resumed.toJson());
      expect(restoredRunning.isRunning, isTrue);
      expect(
        restoredRunning
            .elapsedAt(nowEpochMs: startEpoch + 25000)
            .inMilliseconds,
        17340,
      );
    });

    test('clamps negative clock jumps safely', () {
      const startEpoch = 1700000010000;
      final state = const StopwatchState().start(nowEpochMs: startEpoch);
      expect(state.elapsedAt(nowEpochMs: startEpoch - 5000).inMilliseconds, 0);
    });
  });
}

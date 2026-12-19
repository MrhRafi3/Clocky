import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_colors.dart';
import '../../models/stopwatch_state.dart';
import '../../widgets/neumorphic_container.dart';

class StopwatchView extends StatefulWidget {
  final bool isActive;

  const StopwatchView({super.key, this.isActive = true});

  @override
  State<StopwatchView> createState() => _StopwatchViewState();
}

class _StopwatchViewState extends State<StopwatchView>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  static const String _prefsKey = 'clocky_stopwatch_state';

  StopwatchState _state = const StopwatchState();
  Timer? _timer;
  bool _isAppForeground = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadState();
  }

  @override
  void didUpdateWidget(covariant StopwatchView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      _syncTimer();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppForeground = state == AppLifecycleState.resumed;
    _syncTimer();
  }

  void _syncTimer() {
    final shouldTick = _state.isRunning && widget.isActive && _isAppForeground;
    if (shouldTick) {
      if (_timer == null || !_timer!.isActive) {
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(milliseconds: 30), (_) {
          if (mounted) setState(() {});
        });
      }
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _loadState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty && mounted) {
        final decoded = json.decode(raw) as Map<String, dynamic>;
        setState(() {
          _state = StopwatchState.fromJson(decoded);
        });
        _syncTimer();
      }
    } catch (e) {
      debugPrint('Failed loading stopwatch state: $e');
    }
  }

  Future<void> _saveState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, json.encode(_state.toJson()));
    } catch (e) {
      debugPrint('Failed saving stopwatch state: $e');
    }
  }

  void _startTimer() {
    HapticFeedback.mediumImpact();
    setState(() {
      _state = _state.start();
    });
    _syncTimer();
    _saveState();
  }

  void _stopTimer() {
    HapticFeedback.mediumImpact();
    setState(() {
      _state = _state.pause();
    });
    _syncTimer();
    _saveState();
  }

  void _resetTimer() {
    HapticFeedback.heavyImpact();
    setState(() {
      _state = _state.reset();
    });
    _syncTimer();
    _saveState();
  }

  void _recordLap() {
    if (!_state.isRunning) return;
    HapticFeedback.lightImpact();
    setState(() {
      _state = _state.recordLap();
    });
    _saveState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final elapsed = _state.elapsedAt();
    final isRunning = _state.isRunning;
    final canResetOrLap = elapsed > Duration.zero;
    final secondsFraction = (elapsed.inMilliseconds % 60000) / 60000.0;
    final ringSize = (MediaQuery.of(context).size.height * 0.28).clamp(
      170.0,
      240.0,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        children: [
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Icon(Icons.timer_outlined, color: AppColors.primaryDark),
              Text(
                'STOPWATCH',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  letterSpacing: 1.5,
                  color: AppColors.primaryDark.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(width: 24),
            ],
          ),
          const SizedBox(height: 20),

          // Central Stopwatch Ring Display
          Center(
            child: SizedBox(
              width: ringSize,
              height: ringSize,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  NeumorphicContainer(
                    width: ringSize - 10,
                    height: ringSize - 10,
                    borderRadius: (ringSize - 10) / 2,
                    color: AppColors.background,
                  ),
                  SizedBox(
                    width: ringSize - 30,
                    height: ringSize - 30,
                    child: CircularProgressIndicator(
                      value: secondsFraction,
                      strokeWidth: 6,
                      backgroundColor: AppColors.shadowDark.withValues(
                        alpha: 0.25,
                      ),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.redAccent,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          StopwatchState.formatDuration(elapsed),
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                            letterSpacing: 1.1,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isRunning
                            ? 'RUNNING'
                            : (elapsed > Duration.zero ? 'PAUSED' : 'READY'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                          color: isRunning
                              ? const Color(0xFF1E9E56)
                              : (elapsed > Duration.zero
                                    ? AppColors.accentYellow
                                    : AppColors.textGrey),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Controls: Lap/Reset & Start/Pause
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Semantics(
                button: true,
                enabled: canResetOrLap,
                label: isRunning ? 'Record lap' : 'Reset stopwatch',
                child: GestureDetector(
                  onTap: () {
                    if (!canResetOrLap) return;
                    if (isRunning) {
                      _recordLap();
                    } else {
                      _resetTimer();
                    }
                  },
                  child: Opacity(
                    opacity: canResetOrLap ? 1.0 : 0.45,
                    child: NeumorphicContainer(
                      width: 100,
                      height: 52,
                      borderRadius: 20,
                      color: AppColors.cardBg,
                      child: Center(
                        child: Text(
                          isRunning ? 'LAP' : 'RESET',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            letterSpacing: 1.2,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: isRunning ? 'Pause stopwatch' : 'Start stopwatch',
                child: GestureDetector(
                  onTap: isRunning ? _stopTimer : _startTimer,
                  child: Container(
                    width: 130,
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        colors: isRunning
                            ? [const Color(0xFFFF5252), const Color(0xFFE02E2E)]
                            : [
                                const Color(0xFFFFC444),
                                const Color(0xFFF39C12),
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (isRunning
                                      ? const Color(0xFFFF5252)
                                      : const Color(0xFFF39C12))
                                  .withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isRunning
                                ? 'PAUSE'
                                : (elapsed > Duration.zero
                                      ? 'RESUME'
                                      : 'START'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Laps List
          Expanded(
            child: _state.laps.isEmpty
                ? Center(
                    child: Text(
                      'No laps recorded yet',
                      style: TextStyle(
                        color: AppColors.textGrey.withValues(alpha: 0.9),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                : ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    itemCount: _state.laps.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final lap = _state.laps[index];
                      return NeumorphicContainer(
                        borderRadius: 16,
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Lap ${lap.lapNumber.toString().padLeft(2, '0')}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: AppColors.textGrey,
                              ),
                            ),
                            Text(
                              '+ ${StopwatchState.formatDuration(lap.lapTime)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppColors.primaryDark,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            Text(
                              StopwatchState.formatDuration(lap.totalTime),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppColors.primaryDark.withValues(
                                  alpha: 0.9,
                                ),
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

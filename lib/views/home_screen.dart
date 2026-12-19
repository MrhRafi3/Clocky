import 'dart:async';
import 'dart:convert';
import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_colors.dart';
import '../models/alarm_model.dart';
import '../services/alarm_service.dart';
import '../widgets/custom_bottom_nav.dart';
import 'alarm/alarm_dialog.dart';
import 'alarm/alarm_view.dart';
import 'clock/clock_view.dart';
import 'stopwatch/stopwatch_view.dart';

class HomeScreen extends StatefulWidget {
  final int initialIndex;

  const HomeScreen({super.key, this.initialIndex = 0});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late int _currentIndex;
  StreamSubscription<AlarmSet>? _ringSubscription;
  final Set<int> _activeRingingDialogIds = <int>{};

  List<AlarmModel> _alarms = [];
  bool _isLoading = true;
  AlarmPermissionStatus? _permissionStatus;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addObserver(this);
    _loadSavedAlarms();

    if (AlarmService.isSupportedPlatform) {
      _ringSubscription = Alarm.ringing.listen((alarmSet) {
        for (final alarmSettings in alarmSet.alarms) {
          _handleRingingAlarm(alarmSettings);
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        AlarmService.isSupportedPlatform) {
      _refreshPermissions();
      _checkAndShowRingingAlarms();
    }
  }

  Future<void> _refreshPermissions() async {
    final status = await AlarmService.checkPermissions();
    if (mounted) {
      setState(() => _permissionStatus = status);
    }
  }

  Future<void> _checkAndShowRingingAlarms() async {
    final ringing = await AlarmService.getRingingAlarms();
    for (final alarmSettings in ringing) {
      _handleRingingAlarm(alarmSettings);
    }
  }

  void _handleRingingAlarm(AlarmSettings alarmSettings) {
    if (!mounted) return;
    if (_activeRingingDialogIds.contains(alarmSettings.id)) return;

    final int index = _alarms.indexWhere(
      (a) => AlarmService.stableNotificationId(a) == alarmSettings.id,
    );
    final AlarmModel? matchedAlarm = index != -1 ? _alarms[index] : null;

    _activeRingingDialogIds.add(alarmSettings.id);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.alarm, color: AppColors.redAccent, size: 28),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'ALARM RINGING!',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          alarmSettings.notificationSettings.body,
          style: const TextStyle(fontSize: 16, color: AppColors.primaryDark),
        ),
        actions: [
          if (matchedAlarm != null)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primaryDark),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  HapticFeedback.mediumImpact();
                  final snoozedAt = await AlarmService.snoozeAlarm(
                    matchedAlarm,
                  );
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  if (mounted && snoozedAt != null) {
                    _showSnackBar('Snoozed for 5 minutes.');
                  }
                },
                child: const Text(
                  'SNOOZE (5 MIN)',
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.redAccent,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                HapticFeedback.heavyImpact();
                await AlarmService.stopById(alarmSettings.id);
                if (matchedAlarm != null) {
                  await _onAlarmStopped(matchedAlarm);
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text(
                'STOP',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    ).whenComplete(() {
      _activeRingingDialogIds.remove(alarmSettings.id);
    });
  }

  Future<void> _onAlarmStopped(AlarmModel alarm) async {
    final int index = _alarms.indexWhere((a) => a.id == alarm.id);
    if (index == -1) return;

    if (alarm.isOnce) {
      setState(() {
        _alarms[index].isEnabled = false;
      });
      await _saveAlarmsToStorage();
    } else if (_alarms[index].isEnabled) {
      await AlarmService.scheduleAlarm(_alarms[index]);
    }
  }

  Future<void> _loadSavedAlarms() async {
    List<AlarmModel> loadedAlarms = [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? alarmsJson = prefs.getString('saved_alarms');

      if (alarmsJson != null && alarmsJson.isNotEmpty) {
        final List<dynamic> decoded = json.decode(alarmsJson) as List<dynamic>;
        loadedAlarms = decoded
            .whereType<Map<String, dynamic>>()
            .map(AlarmModel.fromJson)
            .toList();
      } else {
        loadedAlarms = [
          AlarmModel(
            id: '1',
            time: const TimeOfDay(hour: 6, minute: 30),
            isEnabled: false,
            selectedDays: const [1, 2, 3, 4, 5, 6, 7],
            isOnce: false,
          ),
          AlarmModel(
            id: '2',
            time: const TimeOfDay(hour: 8, minute: 0),
            isEnabled: false,
            selectedDays: const [1, 6],
            isOnce: false,
          ),
        ];
        await _persistAlarms(prefs, loadedAlarms);
      }
    } catch (e) {
      debugPrint('Failed loading saved alarms: $e');
    }

    if (!mounted) return;
    setState(() {
      _alarms = loadedAlarms;
      _isLoading = false;
    });

    if (AlarmService.isSupportedPlatform) {
      await _refreshPermissions();
      await AlarmService.reconcileAlarms(_alarms);
      await _checkAndShowRingingAlarms();
    }
  }

  Future<void> _persistAlarms(
    SharedPreferences prefs,
    List<AlarmModel> alarms,
  ) async {
    final String encodedData = json.encode(
      alarms.map((a) => a.toJson()).toList(),
    );
    await prefs.setString('saved_alarms', encodedData);
  }

  Future<void> _saveAlarmsToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _persistAlarms(prefs, _alarms);
    } catch (e) {
      debugPrint('Failed saving alarms: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ringSubscription?.cancel();
    super.dispose();
  }

  void _showSnackBar(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppColors.primaryDark.withValues(alpha: 0.92),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
        action: action,
      ),
    );
  }

  Future<void> _scheduleAndNotify(AlarmModel alarm) async {
    if (!AlarmService.isSupportedPlatform) {
      _showSnackBar(
        'Saved alarm schedule. Native background alarms require Android or iOS.',
      );
      return;
    }

    final status = await AlarmService.requestPermissions();
    if (mounted) {
      setState(() => _permissionStatus = status);
    }

    if (!status.allGranted) {
      _showSnackBar(
        'Enable notification & exact alarm permissions so alarms ring on time.',
        action: SnackBarAction(
          label: 'SETTINGS',
          textColor: AppColors.accentYellow,
          onPressed: openAppSettings,
        ),
      );
    }

    final scheduledAt = await AlarmService.scheduleAlarm(alarm);
    if (scheduledAt != null && status.allGranted) {
      _showSnackBar(AlarmService.formatTimeRemaining(scheduledAt));
    }
  }

  Future<void> _addOrUpdateAlarm(AlarmModel alarm) async {
    setState(() {
      final index = _alarms.indexWhere((a) => a.id == alarm.id);
      if (index != -1) {
        _alarms[index] = alarm;
      } else {
        _alarms.add(alarm);
      }
    });

    await _saveAlarmsToStorage();

    if (alarm.isEnabled) {
      await _scheduleAndNotify(alarm);
    } else {
      await AlarmService.cancelAlarm(alarm);
    }
  }

  Future<void> _deleteAlarm(int index) async {
    final deletedAlarm = _alarms[index];
    await AlarmService.cancelAlarm(deletedAlarm);
    setState(() {
      _alarms.removeAt(index);
    });
    await _saveAlarmsToStorage();

    _showSnackBar(
      'Alarm deleted',
      action: SnackBarAction(
        label: 'UNDO',
        textColor: AppColors.accentYellow,
        onPressed: () async {
          final insertIndex = index.clamp(0, _alarms.length);
          setState(() {
            _alarms.insert(insertIndex, deletedAlarm);
          });
          await _saveAlarmsToStorage();
          if (deletedAlarm.isEnabled) {
            await AlarmService.scheduleAlarm(deletedAlarm);
          }
        },
      ),
    );
  }

  Future<void> _toggleAlarm(int index, bool val) async {
    setState(() {
      _alarms[index].isEnabled = val;
    });

    await _saveAlarmsToStorage();

    if (val) {
      await _scheduleAndNotify(_alarms[index]);
    } else {
      await AlarmService.cancelAlarm(_alarms[index]);
    }
  }

  void _openAddAlarmModal() {
    HapticFeedback.mediumImpact();
    showDialog(
      context: context,
      builder: (context) => AlarmDialog(
        onSave: (newAlarm) {
          _addOrUpdateAlarm(newAlarm);
          setState(() => _currentIndex = 1);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primaryDark),
              )
            : IndexedStack(
                index: _currentIndex,
                children: [
                  ClockView(isActive: _currentIndex == 0),
                  AlarmView(
                    alarms: _alarms,
                    onAddOrUpdateAlarm: _addOrUpdateAlarm,
                    onDeleteAlarm: _deleteAlarm,
                    onToggleAlarm: _toggleAlarm,
                    permissionStatus: _permissionStatus,
                    onOpenSettings: openAppSettings,
                  ),
                  StopwatchView(isActive: _currentIndex == 2),
                ],
              ),
      ),
      floatingActionButton: (_currentIndex == 1 && !_isLoading)
          ? FloatingActionButton(
              onPressed: _openAddAlarmModal,
              tooltip: 'Add Alarm',
              backgroundColor: Colors.transparent,
              elevation: 0,
              highlightElevation: 0,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF5252), Color(0xFFFF7E7E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.9),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF5252).withValues(alpha: 0.45),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: CustomBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../models/alarm_model.dart';
import '../../services/alarm_service.dart';
import '../../widgets/neumorphic_container.dart';
import 'alarm_dialog.dart';
import 'vertical_switch.dart';

class AlarmView extends StatelessWidget {
  final List<AlarmModel> alarms;
  final Function(AlarmModel) onAddOrUpdateAlarm;
  final Function(int) onDeleteAlarm;
  final Function(int, bool) onToggleAlarm;
  final AlarmPermissionStatus? permissionStatus;
  final VoidCallback? onOpenSettings;

  const AlarmView({
    super.key,
    required this.alarms,
    required this.onAddOrUpdateAlarm,
    required this.onDeleteAlarm,
    required this.onToggleAlarm,
    this.permissionStatus,
    this.onOpenSettings,
  });

  void _openAlarmDialog(BuildContext context, [AlarmModel? alarm]) {
    showDialog(
      context: context,
      builder: (context) =>
          AlarmDialog(alarmToEdit: alarm, onSave: onAddOrUpdateAlarm),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isSupported = AlarmService.isSupportedPlatform;
    final bool showPermissionBanner =
        isSupported &&
        permissionStatus != null &&
        !permissionStatus!.allGranted;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(width: 48),
              Text(
                'ALARM',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  letterSpacing: 1.5,
                  color: AppColors.primaryDark.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          if (!isSupported) ...[
            const SizedBox(height: 14),
            _StatusBanner(
              icon: Icons.info_outline_rounded,
              color: AppColors.primaryDark,
              message:
                  'Background alarms require Android or iOS. You can preview and manage schedules here.',
            ),
          ] else if (showPermissionBanner) ...[
            const SizedBox(height: 14),
            _StatusBanner(
              icon: Icons.notifications_off_outlined,
              color: AppColors.redAccent,
              message: !permissionStatus!.notificationsGranted
                  ? 'Notification permission is required so alarms can alert you.'
                  : 'Exact alarm permission is needed for on-time alarms.',
              actionLabel: 'SETTINGS',
              onAction: onOpenSettings,
            ),
          ],
          const SizedBox(height: 18),
          Expanded(
            child: alarms.isEmpty
                ? const Center(
                    child: Text(
                      'No alarms set yet!\nTap + to create one.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textGrey, fontSize: 16),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 84),
                    itemCount: alarms.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 18),
                    itemBuilder: (context, index) {
                      final alarm = alarms[index];
                      return Dismissible(
                        key: Key(alarm.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => onDeleteAlarm(index),
                        child: Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                button: true,
                                label:
                                    'Edit alarm ${alarm.formattedHourMinute} ${alarm.period}, ${alarm.displayTitle}',
                                child: GestureDetector(
                                  onTap: () => _openAlarmDialog(context, alarm),
                                  child: NeumorphicContainer(
                                    borderRadius: 25,
                                    color: alarm.isEnabled
                                        ? AppColors.accentLightYellow
                                        : AppColors.cardBg,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 22,
                                      vertical: 16,
                                    ),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 82,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          if (alarm.label.isNotEmpty) ...[
                                            Text(
                                              alarm.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.primaryDark,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                          ],
                                          Text(
                                            alarm.scheduleSummary,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primaryDark
                                                  .withValues(alpha: 0.7),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.baseline,
                                            textBaseline:
                                                TextBaseline.alphabetic,
                                            children: [
                                              Text(
                                                alarm.formattedHourMinute,
                                                style: const TextStyle(
                                                  fontSize: 34,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.primaryDark,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                alarm.period,
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.primaryDark
                                                      .withValues(alpha: 0.5),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            VerticalSwitch(
                              value: alarm.isEnabled,
                              semanticLabel:
                                  'Toggle ${alarm.formattedHourMinute} ${alarm.period} alarm',
                              onChanged: (val) {
                                HapticFeedback.lightImpact();
                                onToggleAlarm(index, val);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _StatusBanner({
    required this.icon,
    required this.color,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark.withValues(alpha: 0.85),
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

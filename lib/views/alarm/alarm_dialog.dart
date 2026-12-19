import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../models/alarm_model.dart';
import '../../widgets/neumorphic_container.dart';

class AlarmDialog extends StatefulWidget {
  final AlarmModel? alarmToEdit;
  final Function(AlarmModel) onSave;

  const AlarmDialog({super.key, this.alarmToEdit, required this.onSave});

  @override
  State<AlarmDialog> createState() => _AlarmDialogState();
}

class _AlarmDialogState extends State<AlarmDialog> {
  late TimeOfDay _selectedTime;
  late List<int> _selectedDays;
  late bool _isOnce;
  late TextEditingController _labelController;

  static const List<String> _fullDayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _selectedTime = widget.alarmToEdit?.time ?? TimeOfDay.now();
    _selectedDays = List<int>.from(
      widget.alarmToEdit?.selectedDays ?? const [1, 2, 3, 4, 5, 6, 7],
    );
    _isOnce = widget.alarmToEdit?.isOnce ?? false;
    _labelController = TextEditingController(
      text: widget.alarmToEdit?.label ?? '',
    );
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    HapticFeedback.lightImpact();
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryDark,
              onPrimary: Colors.white,
              surface: AppColors.background,
              onSurface: AppColors.primaryDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  void _toggleDay(int dayIndex) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_isOnce) _isOnce = false;
      if (_selectedDays.contains(dayIndex)) {
        _selectedDays.remove(dayIndex);
      } else {
        _selectedDays.add(dayIndex);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final int hour = _selectedTime.hourOfPeriod == 0
        ? 12
        : _selectedTime.hourOfPeriod;
    final String min = _selectedTime.minute.toString().padLeft(2, '0');
    final String period = _selectedTime.period == DayPeriod.am ? 'AM' : 'PM';
    final bool canSave = _isOnce || _selectedDays.isNotEmpty;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: NeumorphicContainer(
        borderRadius: 28,
        padding: const EdgeInsets.all(22),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.alarmToEdit == null ? 'ADD ALARM' : 'EDIT ALARM',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  letterSpacing: 1.5,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 18),

              // Time Picker
              Semantics(
                button: true,
                label: 'Select alarm time, currently $hour:$min $period',
                child: GestureDetector(
                  onTap: _pickTime,
                  child: NeumorphicContainer(
                    borderRadius: 20,
                    color: AppColors.accentLightYellow.withValues(alpha: 0.55),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${hour.toString().padLeft(2, '0')}:$min',
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            period,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark.withValues(
                                alpha: 0.55,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Optional Alarm Label
              NeumorphicContainer(
                borderRadius: 14,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: TextField(
                  controller: _labelController,
                  maxLength: 32,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                  decoration: const InputDecoration(
                    counterText: '',
                    icon: Icon(
                      Icons.label_outline_rounded,
                      color: AppColors.textGrey,
                      size: 20,
                    ),
                    hintText: 'Label (optional)',
                    hintStyle: TextStyle(
                      color: AppColors.textGrey,
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Only for once option
              Semantics(
                toggled: _isOnce,
                button: true,
                label: 'Ring once only',
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() {
                      _isOnce = !_isOnce;
                      if (_isOnce) {
                        _selectedDays.clear();
                      } else if (_selectedDays.isEmpty) {
                        _selectedDays = [1, 2, 3, 4, 5, 6, 7];
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: _isOnce
                          ? AppColors.primaryDark.withValues(alpha: 0.06)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _isOnce
                            ? AppColors.primaryDark
                            : AppColors.shadowDark.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _isOnce
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: _isOnce
                              ? AppColors.primaryDark
                              : AppColors.textGrey,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Only for once',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Ring once',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGrey.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // 7 Days Week Selection (Responsive, zero overflow on narrow screens)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'REPEAT DAYS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppColors.textGrey.withValues(alpha: 0.95),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              Row(
                children: List.generate(7, (index) {
                  final dayIndex = index + 1;
                  final isSelected =
                      !_isOnce && _selectedDays.contains(dayIndex);
                  final fullDay = _fullDayNames[index];
                  final dayShort = fullDay.substring(0, 1);

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Semantics(
                        selected: isSelected,
                        button: true,
                        label:
                            '$fullDay, ${isSelected ? 'selected' : 'not selected'}',
                        child: GestureDetector(
                          onTap: () => _toggleDay(dayIndex),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              constraints: const BoxConstraints(
                                minHeight: 36,
                                maxHeight: 44,
                              ),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? AppColors.primaryDark
                                    : AppColors.cardBg,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primaryDark
                                      : AppColors.shadowDark.withValues(
                                          alpha: 0.5,
                                        ),
                                  width: 1.2,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: AppColors.primaryDark
                                              .withValues(alpha: 0.3),
                                          blurRadius: 6,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : const [],
                              ),
                              child: Center(
                                child: Text(
                                  dayShort,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: isSelected
                                        ? const Color(0xFFFFC444)
                                        : AppColors.textGrey,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 26),

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'CANCEL',
                        style: TextStyle(
                          color: AppColors.textGrey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                        disabledBackgroundColor: AppColors.shadowDark
                            .withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: canSave ? 2 : 0,
                      ),
                      onPressed: canSave
                          ? () {
                              HapticFeedback.mediumImpact();
                              final updated = AlarmModel(
                                id:
                                    widget.alarmToEdit?.id ??
                                    DateTime.now().millisecondsSinceEpoch
                                        .toString(),
                                notificationId:
                                    widget.alarmToEdit?.notificationId,
                                label: _labelController.text.trim(),
                                time: _selectedTime,
                                isEnabled:
                                    widget.alarmToEdit?.isEnabled ?? true,
                                selectedDays: _selectedDays,
                                isOnce: _isOnce,
                              );
                              widget.onSave(updated);
                              Navigator.pop(context);
                            }
                          : null,
                      child: Text(
                        'SAVE',
                        style: TextStyle(
                          color: canSave
                              ? Colors.white
                              : AppColors.textGrey.withValues(alpha: 0.7),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

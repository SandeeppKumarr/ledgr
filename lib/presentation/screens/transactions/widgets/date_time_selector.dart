import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class DateTimeSelectorBar extends StatelessWidget {
  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static final DateFormat _dateFormat = DateFormat('MMM d, y');

  final DateTime selectedDateTime;
  final ValueChanged<DateTime> onDateTimeChanged;
  final Color accentColor;

  const DateTimeSelectorBar({
    super.key,
    required this.selectedDateTime,
    required this.onDateTimeChanged,
    this.accentColor = Colors.white,
  });

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  Future<void> _pickCustomDate(BuildContext context) async {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final safeInitial = selectedDateTime.isAfter(now) ? now : selectedDateTime;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: DateTime(2020),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Colors.white,
              onPrimary: Colors.black,
              surface: Color(0xFF11141B),
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: const Color(0xFF11141B),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      final combined = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        selectedDateTime.hour,
        selectedDateTime.minute,
      );
      final now2 = DateTime.now();
      onDateTimeChanged(combined.isAfter(now2) ? now2 : combined);
    }
  }

  Future<void> _pickTime(BuildContext context) async {
    HapticFeedback.selectionClick();
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(selectedDateTime),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Colors.white,
              onPrimary: Colors.black,
              surface: Color(0xFF11141B),
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: const Color(0xFF11141B),
          ),
          child: child!,
        );
      },
    );

    if (pickedTime != null) {
      final combined = DateTime(
        selectedDateTime.year,
        selectedDateTime.month,
        selectedDateTime.day,
        pickedTime.hour,
        pickedTime.minute,
      );
      final now2 = DateTime.now();
      onDateTimeChanged(combined.isAfter(now2) ? now2 : combined);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isToday = _isToday(selectedDateTime);
    final isCustom = !isToday;

    final timeStr = _timeFormat.format(selectedDateTime);
    final dateStr = isToday
        ? 'Today'
        : _dateFormat.format(selectedDateTime);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildQuickChip(
              label: 'Today',
              isSelected: isToday,
              onTap: () {
                final now = DateTime.now();
                onDateTimeChanged(DateTime(
                  now.year,
                  now.month,
                  now.day,
                  selectedDateTime.hour,
                  selectedDateTime.minute,
                ));
              },
            ),
            const SizedBox(width: 8),
            _buildQuickChip(
              label: isCustom ? dateStr : 'Custom',
              isSelected: isCustom,
              icon: Icons.calendar_today_rounded,
              onTap: () => _pickCustomDate(context),
            ),
          ],
        ),

        // Time Badge (Tap to pick time)
        GestureDetector(
          onTap: () => _pickTime(context),
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.white.withOpacity(0.12),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 13,
                  color: Colors.white.withOpacity(0.80),
                ),
                const SizedBox(width: 5),
                Text(
                  timeStr,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.90),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickChip({
    required String label,
    required bool isSelected,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withOpacity(0.16)
              : Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? Colors.white.withOpacity(0.42)
                : Colors.white.withOpacity(0.12),
            width: isSelected ? 1.0 : 0.8,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.white.withOpacity(0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 12,
                color: isSelected
                    ? Colors.white
                    : Colors.white.withOpacity(0.65),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white.withOpacity(0.75),
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontFamily: 'PlusJakartaSans',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

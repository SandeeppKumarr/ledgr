import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';

class DateTimeSelectorBar extends StatelessWidget {
  final DateTime selectedDateTime;
  final ValueChanged<DateTime> onDateTimeChanged;
  final Color accentColor;

  const DateTimeSelectorBar({
    super.key,
    required this.selectedDateTime,
    required this.onDateTimeChanged,
    this.accentColor = AppColors.cyan,
  });

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  bool _isYesterday(DateTime d) {
    final y = DateTime.now().subtract(const Duration(days: 1));
    return d.year == y.year && d.month == y.month && d.day == y.day;
  }

  Future<void> _pickCustomDate(BuildContext context) async {
    HapticFeedback.selectionClick();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDateTime,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: accentColor,
              onPrimary: Colors.black,
              surface: const Color(0xFF141927),
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: const Color(0xFF141927),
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
      onDateTimeChanged(combined);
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
            colorScheme: ColorScheme.dark(
              primary: accentColor,
              onPrimary: Colors.black,
              surface: const Color(0xFF141927),
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: const Color(0xFF141927),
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
      onDateTimeChanged(combined);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isToday = _isToday(selectedDateTime);
    final isYesterday = _isYesterday(selectedDateTime);
    final isCustom = !isToday && !isYesterday;

    final timeStr = DateFormat('h:mm a').format(selectedDateTime);
    final dateStr = isToday
        ? 'Today'
        : isYesterday
            ? 'Yesterday'
            : DateFormat('MMM d, y').format(selectedDateTime);

    return Row(
      children: [
        // Today Pill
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

        // Yesterday Pill
        _buildQuickChip(
          label: 'Yesterday',
          isSelected: isYesterday,
          onTap: () {
            final y = DateTime.now().subtract(const Duration(days: 1));
            onDateTimeChanged(DateTime(
              y.year,
              y.month,
              y.day,
              selectedDateTime.hour,
              selectedDateTime.minute,
            ));
          },
        ),
        const SizedBox(width: 8),

        // Custom Date Pill
        _buildQuickChip(
          label: isCustom ? dateStr : 'Custom',
          isSelected: isCustom,
          icon: Icons.calendar_today_rounded,
          onTap: () => _pickCustomDate(context),
        ),

        const Spacer(),

        // Time Badge (Tap to pick time)
        GestureDetector(
          onTap: () => _pickTime(context),
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.white.withOpacity(0.18),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 13,
                  color: accentColor,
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
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: isSelected
              ? accentColor.withOpacity(0.20)
              : Colors.white.withOpacity(0.07),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? accentColor.withOpacity(0.80)
                : Colors.white.withOpacity(0.12),
            width: isSelected ? 1.2 : 0.8,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: accentColor.withOpacity(0.25),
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
                color: isSelected ? accentColor : Colors.white.withOpacity(0.7),
              ),
              const SizedBox(width: 4),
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

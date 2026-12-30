import 'package:flutter/material.dart';
import 'package:nepali_utils/nepali_utils.dart';
import '../utils/constants.dart';

class NepaliCalendarWidget extends StatefulWidget {
  final Function(NepaliDateTime)? onDateSelected;
  final NepaliDateTime? initialDate;
  final bool initiallyExpanded;

  const NepaliCalendarWidget({
    super.key,
    this.onDateSelected,
    this.initialDate,
    this.initiallyExpanded = false,
  });

  @override
  State<NepaliCalendarWidget> createState() => _NepaliCalendarWidgetState();
}

class _NepaliCalendarWidgetState extends State<NepaliCalendarWidget> {
  late NepaliDateTime _currentMonth;
  late NepaliDateTime _selectedDate;
  late NepaliDateTime _today;
  late bool _expanded;

  final List<String> _nepaliMonths = [
    'बैशाख', 'जेठ', 'असार', 'श्रावण',
    'भदौ', 'असोज', 'कार्तिक', 'मंसिर',
    'पौष', 'माघ', 'फागुन', 'चैत्र',
  ];

  final List<String> _nepaliDays = [
    'आइत', 'सोम', 'मंगल', 'बुध', 'बिही', 'शुक्र', 'शनि',
  ];

  final List<String> _nepaliDigits = [
    '०', '१', '२', '३', '४', '५', '६', '७', '८', '९',
  ];

  @override
  void initState() {
    super.initState();
    _today = widget.initialDate ?? NepaliDateTime.now();
    _currentMonth = NepaliDateTime(_today.year, _today.month);
    _selectedDate = _today;
    _expanded = widget.initiallyExpanded;
  }

  String _toNepaliDigits(int number) {
    return number.toString().split('').map((d) {
      int digit = int.parse(d);
      return _nepaliDigits[digit];
    }).join();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairlineOf(context)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: _expanded
                  ? Column(
                      key: const ValueKey('calendar-grid'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildDayLabels(),
                        _buildCalendarGrid(),
                        const SizedBox(height: 6),
                      ],
                    )
                  : _buildCollapsedStrip(
                      key: const ValueKey('calendar-strip'),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCollapsedStrip({Key? key}) {
    final muted = AppColors.mutedInkOf(context);
    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          Icon(
            Icons.calendar_today_rounded,
            size: 15,
            color: muted,
          ),
          const SizedBox(width: 10),
          Text(
            'आज: ${_nepaliMonths[_today.month - 1]} '
            '${_toNepaliDigits(_today.day)}, '
            '${_toNepaliDigits(_today.year)}',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: AppColors.inkOf(context),
            ),
          ),
          const Spacer(),
          Text(
            'महिना',
            style: TextStyle(fontSize: 11.5, color: muted),
          ),
          const SizedBox(width: 2),
          Icon(
            Icons.keyboard_arrow_down_rounded,
            color: muted,
            size: 18,
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final ink = AppColors.inkOf(context);
    final muted = AppColors.mutedInkOf(context);

    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 8, 8, 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.hairlineOf(context)),
          ),
        ),
        child: Row(
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Previous month',
              onPressed: () {
                setState(() {
                  if (_currentMonth.month == 1) {
                    _currentMonth =
                        NepaliDateTime(_currentMonth.year - 1, 12);
                  } else {
                    _currentMonth = NepaliDateTime(
                        _currentMonth.year, _currentMonth.month - 1);
                  }
                });
              },
              icon: Icon(Icons.chevron_left_rounded, color: muted, size: 20),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    '${_nepaliMonths[_currentMonth.month - 1]} '
                    '${_toNepaliDigits(_currentMonth.year)}',
                    style: TextStyle(
                      color: ink,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    _getEnglishMonthRange(),
                    style: TextStyle(color: muted, fontSize: 10.5),
                  ),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Next month',
              onPressed: () {
                setState(() {
                  if (_currentMonth.month == 12) {
                    _currentMonth = NepaliDateTime(_currentMonth.year + 1, 1);
                  } else {
                    _currentMonth = NepaliDateTime(
                        _currentMonth.year, _currentMonth.month + 1);
                  }
                });
              },
              icon: Icon(Icons.chevron_right_rounded, color: muted, size: 20),
            ),
            Icon(
              _expanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              color: muted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayLabels() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: _nepaliDays.map((day) {
          final isSaturday = day == 'शनि';
          return SizedBox(
            width: 34,
            child: Text(
              day,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSaturday
                    ? AppColors.danger.withValues(alpha: 0.85)
                    : AppColors.mutedInkOf(context),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final firstDayOfMonth = NepaliDateTime(
        _currentMonth.year, _currentMonth.month, 1);
    // NepaliDateTime.weekday is 1=Sunday .. 7=Saturday, matching the
    // _nepaliDays label order (index 0 = Sunday). Convert to a 0-based
    // column index so Sunday lands in the first column.
    final startWeekday = firstDayOfMonth.weekday - 1;

    final daysInMonth = _currentMonth.totalDays;

    final prevMonth = _currentMonth.month == 1
        ? 12
        : _currentMonth.month - 1;
    final prevYear = _currentMonth.month == 1
        ? _currentMonth.year - 1
        : _currentMonth.year;
    final daysInPrevMonth = NepaliDateTime(prevYear, prevMonth).totalDays;

    List<Widget> dayWidgets = [];

    for (int i = 0; i < startWeekday; i++) {
      final day = daysInPrevMonth - startWeekday + 1 + i;
      dayWidgets.add(_buildDayCell(
        day: day,
        isCurrentMonth: false,
        isToday: false,
        isSelected: false,
        isSaturday: (i % 7) == 6,
        cellKey: ValueKey('prev-$day'),
      ));
    }

    for (int day = 1; day <= daysInMonth; day++) {
      final date = NepaliDateTime(
          _currentMonth.year, _currentMonth.month, day);
      final isToday = date.year == _today.year &&
          date.month == _today.month &&
          date.day == _today.day;
      final isSelected = date.year == _selectedDate.year &&
          date.month == _selectedDate.month &&
          date.day == _selectedDate.day;
      final isSaturday = date.weekday == 7;

      dayWidgets.add(_buildDayCell(
        day: day,
        isCurrentMonth: true,
        isToday: isToday,
        isSelected: isSelected,
        isSaturday: isSaturday,
        onTap: () {
          setState(() => _selectedDate = date);
          widget.onDateSelected?.call(date);
        },
        cellKey: ValueKey('current-$day'),
      ));
    }

    final remaining = 42 - dayWidgets.length;
    for (int i = 1; i <= remaining; i++) {
      dayWidgets.add(_buildDayCell(
        day: i,
        isCurrentMonth: false,
        isToday: false,
        isSelected: false,
        isSaturday: ((startWeekday + daysInMonth + i - 1) % 7) == 6,
        cellKey: ValueKey('next-$i'),
      ));
    }

    // Exactly 7 cells per row (one row per week). A Wrap would fit as many
    // cells as the width allows, showing ~10-11 days in a single row.
    final rows = <List<Widget>>[];
    for (var i = 0; i < dayWidgets.length; i += 7) {
      final end = i + 7 > dayWidgets.length ? dayWidgets.length : i + 7;
      rows.add(dayWidgets.sublist(i, end));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in rows)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: row,
            ),
        ],
      ),
    );
  }

  Widget _buildDayCell({
    required int day,
    required bool isCurrentMonth,
    required bool isToday,
    required bool isSelected,
    required bool isSaturday,
    VoidCallback? onTap,
    Key? cellKey,
  }) {
    final accent = AppColors.accentOf(context);
    final onAccent = AppColors.onAccentOf(context);
    final ink = AppColors.inkOf(context);
    final faint = AppColors.faintInkOf(context);
    return GestureDetector(
      key: cellKey,
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        margin: const EdgeInsets.symmetric(vertical: 1),
        decoration: BoxDecoration(
          color: isSelected ? accent : Colors.transparent,
          shape: BoxShape.circle,
          border: isToday && !isSelected
              ? Border.all(color: accent, width: 1)
              : null,
        ),
        child: Center(
          child: Text(
            _toNepaliDigits(day),
            style: TextStyle(
              fontSize: 13.5,
              fontWeight:
                  isToday || isSelected ? FontWeight.w600 : FontWeight.w400,
              color: !isCurrentMonth
                  ? faint
                  : isSelected
                      ? onAccent
                      : isSaturday
                          ? AppColors.danger
                          : ink,
            ),
          ),
        ),
      ),
    );
  }

  String _getEnglishMonthRange() {
    final adDate = _currentMonth.toDateTime();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[adDate.month - 1]} - ${months[(adDate.month) % 12]} ${adDate.year}';
  }
}

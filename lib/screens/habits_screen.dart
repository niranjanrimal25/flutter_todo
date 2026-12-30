import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/habit.dart';
import '../models/habit_log.dart';
import '../providers/habit_provider.dart';
import '../utils/constants.dart';
import '../widgets/app_feedback.dart';
import '../widgets/empty_state.dart';

const Map<String, IconData> _habitIcons = {
  'check': Icons.check_circle_rounded,
  'fitness': Icons.fitness_center_rounded,
  'water': Icons.water_drop_rounded,
  'book': Icons.menu_book_rounded,
  'mindfulness': Icons.self_improvement_rounded,
  'work': Icons.work_rounded,
  'health': Icons.favorite_rounded,
  'sleep': Icons.bedtime_rounded,
};

/// Muted accents for habits — the same restrained family as the rest of the
/// app, so a screen with six habits still reads as one composition.
const List<Color> _habitColors = [
  Color(0xFF3D4A57), // slate
  Color(0xFF3E6B52), // sage
  Color(0xFF8A6B4F), // clay
  Color(0xFF5B6480), // denim
  Color(0xFF7A5F73), // plum
  Color(0xFF8A7A3F), // olive
];

IconData _habitIcon(String? key) =>
    _habitIcons[key] ?? Icons.check_circle_rounded;

Color _habitColor(Habit habit) =>
    habit.colorValue == null ? AppColors.primary : Color(habit.colorValue!);

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Habits')),
      body: Consumer<HabitProvider>(
        builder: (context, provider, _) {
          if (provider.habits.isEmpty) {
            return const EmptyState(
              message: 'Build a habit, one day at a time',
              icon: Icons.local_florist_rounded,
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            itemCount: provider.habits.length,
            itemBuilder: (context, index) {
              final habit = provider.habits[index];
              return HabitCard(
                key: ValueKey(habit.id),
                habit: habit,
                onEdit: () => _openHabitForm(context, habit: habit),
                onDelete: () => _confirmDelete(context, habit),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openHabitForm(context),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text('New habit'),
      ),
    );
  }

  static Future<void> _openHabitForm(
    BuildContext context, {
    Habit? habit,
  }) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => HabitFormScreen(habit: habit),
      ),
    );
  }

  static Future<void> _confirmDelete(
    BuildContext context,
    Habit habit,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete habit?'),
        content: Text(
          'Delete “${habit.title}” and its completion history? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !context.mounted || habit.id == null) return;

    try {
      await context.read<HabitProvider>().deleteHabit(habit.id!);
      if (context.mounted) {
        AppFeedback.success(context, 'Habit deleted');
      }
    } catch (_) {
      if (context.mounted) {
        AppFeedback.error(context, 'Could not delete habit');
      }
    }
  }
}

class HabitCard extends StatelessWidget {
  final Habit habit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const HabitCard({
    super.key,
    required this.habit,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final habitId = habit.id!;

    // Rebuild this card only when *this* habit's history changes. Watching
    // the provider directly rebuilt every visible card whenever any habit
    // was toggled, which is what made the screen feel sticky.
    return Selector<HabitProvider, int>(
      selector: (_, provider) => _signature(provider, habitId, today),
      builder: (context, _, __) {
        final provider = context.read<HabitProvider>();
        final accent = _habitColor(habit);
        final streak = provider.currentStreak(habitId);
        final completedToday = provider.isCompletedOn(habitId, today);
        final completedDays = provider.completedDays(habitId);

        return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.push<void>(
          context,
          MaterialPageRoute<void>(
            builder: (_) => HabitDetailScreen(habitId: habit.id!),
          ),
        ),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_habitIcon(habit.icon), color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          habit.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: 14,
                              color: streak > 0
                                  ? AppColors.warning
                                  : AppColors.faintInkOf(context),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$streak day streak',
                              style: TextStyle(
                                color: streak > 0
                                    ? AppColors.warning
                                    : AppColors.mutedInkOf(context),
                                fontWeight: FontWeight.w500,
                                fontSize: 11.5,
                              ),
                            ),
                            if (habit.hasReminder) ...[
                              const SizedBox(width: 10),
                              Icon(
                                Icons.notifications_active_outlined,
                                size: 14,
                                color: accent,
                              ),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  _formatReminderTime(context),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Last 14 days',
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkTextSecondary
                      : AppColors.textGrey,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: List.generate(14, (index) {
                  final day = DateTime(
                    today.year,
                    today.month,
                    today.day,
                  ).subtract(Duration(days: 13 - index));
                  final done = completedDays.contains(day);
                  final isToday = _isSameDay(day, today);
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: index == 13 ? 0 : 4),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.easeOut,
                          decoration: BoxDecoration(
                            color: done
                                ? accent
                                : AppColors.surfaceMutedOf(context),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: isToday
                                  ? accent
                                  : AppColors.hairlineOf(context),
                              width: 1,
                            ),
                          ),
                          child: done
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 13,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: habit.id == null
                      ? null
                      : () async {
                          try {
                            await provider.toggleDay(habit.id!, today);
                          } catch (_) {
                            if (context.mounted) {
                              AppFeedback.error(
                                context,
                                'Could not update habit',
                              );
                            }
                          }
                        },
                  icon: Icon(
                    completedToday
                        ? Icons.check_circle_rounded
                        : Icons.today_rounded,
                    size: 18,
                  ),
                  label: Text(
                    completedToday ? 'Done today' : 'Mark today done',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: completedToday
                        ? AppColors.success
                        : accent,
                    side: BorderSide(
                      color: completedToday
                          ? AppColors.success.withValues(alpha: 0.45)
                          : accent.withValues(alpha: 0.45),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }

  /// Bitmask of the last 14 days + streak + today's state: a cheap,
  /// structurally comparable key for [Selector].
  static int _signature(HabitProvider provider, int habitId, DateTime today) {
    final days = provider.completedDays(habitId);
    final startOfToday = DateTime(today.year, today.month, today.day);
    var mask = 0;
    for (var i = 0; i < 14; i++) {
      final day = startOfToday.subtract(Duration(days: 13 - i));
      if (days.contains(day)) mask |= 1 << i;
    }
    return Object.hash(
      mask,
      provider.currentStreak(habitId),
      days.contains(startOfToday),
    );
  }

  String _formatReminderTime(BuildContext context) {
    final start = TimeOfDay(
      hour: habit.reminderStartHour,
      minute: habit.reminderStartMinute,
    ).format(context);
    final end = TimeOfDay(
      hour: habit.reminderEndHour,
      minute: habit.reminderEndMinute,
    ).format(context);
    return 'Every ${habit.reminderIntervalHours}h, $start–$end';
  }

  static bool _isSameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

class _HabitTimePickerRow extends StatelessWidget {
  final String label;
  final TimeOfDay time;
  final VoidCallback onTap;

  const _HabitTimePickerRow({
    required this.label,
    required this.time,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.access_time_rounded),
      title: Text(label),
      trailing: Text(
        time.format(context),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      onTap: onTap,
    );
  }
}

class HabitFormScreen extends StatefulWidget {
  final Habit? habit;

  const HabitFormScreen({super.key, this.habit});

  @override
  State<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends State<HabitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late String _selectedIcon;
  late Color _selectedColor;
  late bool _reminderEnabled;
  late int _reminderIntervalHours;
  late TimeOfDay _reminderStartTime;
  late TimeOfDay _reminderEndTime;
  bool _saving = false;

  bool get _isEditing => widget.habit != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.habit?.title ?? '');
    _selectedIcon = widget.habit?.icon ?? 'check';
    _selectedColor = widget.habit?.colorValue == null
        ? AppColors.primary
        : Color(widget.habit!.colorValue!);
    _reminderEnabled = widget.habit?.reminderEnabled ?? false;
    _reminderIntervalHours = widget.habit?.reminderIntervalHours ?? 2;
    _reminderStartTime = TimeOfDay(
      hour: widget.habit?.reminderStartHour ?? 8,
      minute: widget.habit?.reminderStartMinute ?? 0,
    );
    _reminderEndTime = TimeOfDay(
      hour: widget.habit?.reminderEndHour ?? 22,
      minute: widget.habit?.reminderEndMinute ?? 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Habit' : 'New Habit'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _titleController,
              autofocus: !_isEditing,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Habit name',
                hintText: 'e.g. Daily exercise',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a habit name'
                  : null,
            ),
            const SizedBox(height: 24),
            const Text(
              'Choose an icon',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _habitIcons.entries.map((entry) {
                final selected = _selectedIcon == entry.key;
                return InkWell(
                  onTap: () => setState(() => _selectedIcon = entry.key),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: selected
                          ? _selectedColor.withValues(alpha: 0.18)
                          : Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? _selectedColor
                            : _selectedColor.withValues(alpha: 0.2),
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Icon(
                      entry.value,
                      color: selected
                          ? _selectedColor
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            const Text(
              'Accent color',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              children: _habitColors.map((color) {
                final selected = color.toARGB32() == _selectedColor.toARGB32();
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = color),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? AppColors.inkOf(context)
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 18,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _reminderEnabled,
                      onChanged: (value) =>
                          setState(() => _reminderEnabled = value),
                      title: const Text('Remind me'),
                      subtitle: const Text(
                        'Repeat a reminder during your active window',
                      ),
                      secondary:
                          const Icon(Icons.notifications_active_outlined),
                    ),
                    if (_reminderEnabled) ...[
                      const Divider(),
                      DropdownButtonFormField<int>(
                        initialValue: _reminderIntervalHours,
                        decoration: const InputDecoration(
                          labelText: 'Remind every',
                          prefixIcon: Icon(Icons.repeat_rounded),
                        ),
                        items: List.generate(24, (index) {
                          final hours = index + 1;
                          return DropdownMenuItem<int>(
                            value: hours,
                            child: Text(
                              '$hours ${hours == 1 ? 'hour' : 'hours'}',
                            ),
                          );
                        }),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _reminderIntervalHours = value);
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      _HabitTimePickerRow(
                        label: 'Start time',
                        time: _reminderStartTime,
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _reminderStartTime,
                          );
                          if (picked != null && mounted) {
                            setState(() => _reminderStartTime = picked);
                          }
                        },
                      ),
                      _HabitTimePickerRow(
                        label: 'End time',
                        time: _reminderEndTime,
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _reminderEndTime,
                          );
                          if (picked != null && mounted) {
                            setState(() => _reminderEndTime = picked);
                          }
                        },
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _reminderPreview(),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 34),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(_isEditing ? 'Save changes' : 'Create habit'),
            ),
          ],
        ),
      ),
    );
  }

  String _reminderPreview() {
    final preview = Habit(
      title: _titleController.text,
      reminderEnabled: true,
      reminderIntervalHours: _reminderIntervalHours,
      reminderStartHour: _reminderStartTime.hour,
      reminderStartMinute: _reminderStartTime.minute,
      reminderEndHour: _reminderEndTime.hour,
      reminderEndMinute: _reminderEndTime.minute,
    );
    final count = preview.reminderCountPerDay;
    return 'You\'ll be reminded every $_reminderIntervalHours '
        '${_reminderIntervalHours == 1 ? 'hour' : 'hours'} between '
        '${_reminderStartTime.format(context)} and '
        '${_reminderEndTime.format(context)} ($count '
        '${count == 1 ? 'time' : 'times'} a day).';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final habit = Habit(
      id: widget.habit?.id,
      title: _titleController.text.trim(),
      createdAt: widget.habit?.createdAt,
      icon: _selectedIcon,
      colorValue: _selectedColor.toARGB32(),
      reminderEnabled: _reminderEnabled,
      reminderIntervalHours: _reminderIntervalHours,
      reminderStartHour: _reminderStartTime.hour,
      reminderStartMinute: _reminderStartTime.minute,
      reminderEndHour: _reminderEndTime.hour,
      reminderEndMinute: _reminderEndTime.minute,
    );

    try {
      final provider = context.read<HabitProvider>();
      if (_isEditing) {
        await provider.updateHabit(habit);
      } else {
        await provider.addHabit(habit);
      }
      if (!mounted) return;
      AppFeedback.success(
        context,
        _isEditing ? 'Habit updated' : 'Habit created',
      );
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        AppFeedback.error(context, 'Could not save habit');
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }
}

class HabitDetailScreen extends StatefulWidget {
  final int habitId;

  const HabitDetailScreen({super.key, required this.habitId});

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  late DateTime _focusedDay;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    final today = _dateOnly(DateTime.now());
    _focusedDay = today;
    _selectedDay = today;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HabitProvider>(
      builder: (context, provider, _) {
        final habit = provider.habitById(widget.habitId);
        if (habit == null) {
          return const Scaffold(
            body: Center(child: Text('Habit no longer exists')),
          );
        }
        final accent = _habitColor(habit);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final completedDays = provider.completedDays(habit.id!);

        return Scaffold(
          appBar: AppBar(title: Text(habit.title)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: [
              Row(
                children: [
                  _StatCard(
                    value: provider.currentStreak(habit.id!),
                    label: 'Current streak',
                    icon: Icons.local_fire_department_rounded,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 8),
                  _StatCard(
                    value: provider.longestStreak(habit.id!),
                    label: 'Best streak',
                    icon: Icons.emoji_events_rounded,
                    color: accent,
                  ),
                  const SizedBox(width: 8),
                  _StatCard(
                    value: provider.totalCompleted(habit.id!),
                    label: 'Completed',
                    icon: Icons.check_circle_rounded,
                    color: AppColors.success,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: TableCalendar<HabitLog>(
                    firstDay: DateTime(2000),
                    lastDay: DateTime(2100, 12, 31),
                    focusedDay: _focusedDay,
                    selectedDayPredicate: (day) =>
                        _isSameDay(day, _selectedDay),
                    // Markers are hidden (markerSize: 0); day completion is
                    // rendered from the pre-computed `completedDays` set, so
                    // there is no per-day log scan here.
                    eventLoader: (day) => const <HabitLog>[],
                    onDaySelected: (selectedDay, focusedDay) {
                      final day = _dateOnly(selectedDay);
                      setState(() {
                        _selectedDay = day;
                        _focusedDay = _dateOnly(focusedDay);
                      });
                      if (day.isAfter(_dateOnly(DateTime.now()))) return;
                      unawaited(
                        provider.toggleDay(habit.id!, day).catchError((error) {
                          if (context.mounted) {
                            AppFeedback.error(
                              context,
                              'Could not update habit day',
                            );
                          }
                        }),
                      );
                    },
                    onPageChanged: (focusedDay) {
                      _focusedDay = _dateOnly(focusedDay);
                    },
                    calendarFormat: CalendarFormat.month,
                    availableCalendarFormats: const {
                      CalendarFormat.month: 'Month',
                    },
                    headerStyle: HeaderStyle(
                      titleCentered: true,
                      formatButtonVisible: false,
                      leftChevronIcon: Icon(
                        Icons.chevron_left_rounded,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textDark,
                      ),
                      rightChevronIcon: Icon(
                        Icons.chevron_right_rounded,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textDark,
                      ),
                    ),
                    daysOfWeekStyle: DaysOfWeekStyle(
                      weekdayStyle: TextStyle(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textGrey,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                      weekendStyle: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    calendarStyle: CalendarStyle(
                      outsideDaysVisible: false,
                      cellMargin: const EdgeInsets.all(3),
                      markerSize: 0,
                      defaultTextStyle: TextStyle(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textDark,
                        fontSize: 13,
                      ),
                      weekendTextStyle: TextStyle(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textDark,
                        fontSize: 13,
                      ),
                    ),
                    calendarBuilders: CalendarBuilders<HabitLog>(
                      defaultBuilder: (context, day, focusedDay) =>
                          _buildDayCell(
                        day,
                        completedDays.contains(_dateOnly(day)),
                        accent,
                        isDark,
                      ),
                      todayBuilder: (context, day, focusedDay) => _buildDayCell(
                        day,
                        completedDays.contains(_dateOnly(day)),
                        accent,
                        isDark,
                        isToday: true,
                      ),
                      selectedBuilder: (context, day, focusedDay) =>
                          _buildDayCell(
                        day,
                        completedDays.contains(_dateOnly(day)),
                        accent,
                        isDark,
                        isSelected: true,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Tap any past or today date to mark it complete or incomplete.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textGrey,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDayCell(
    DateTime day,
    bool completed,
    Color accent,
    bool isDark, {
    bool isToday = false,
    bool isSelected = false,
  }) {
    final foreground = completed
        ? Colors.white
        : AppColors.inkOf(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: completed ? accent : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected
              ? accent
              : isToday
                  ? accent.withValues(alpha: 0.6)
                  : AppColors.hairlineOf(context),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Center(
        child: Text(
          '${day.day}',
          style: TextStyle(
            color: completed && !isSelected ? Colors.white : foreground,
            fontSize: 13,
            fontWeight:
                isToday || isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool _isSameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

class _StatCard extends StatelessWidget {
  final int value;
  final String label;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            children: [
              Icon(icon, color: color.withValues(alpha: 0.9), size: 18),
              const SizedBox(height: 6),
              Text(
                '$value',
                style: TextStyle(
                  color: AppColors.inkOf(context),
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.mutedInkOf(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

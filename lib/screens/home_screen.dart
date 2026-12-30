import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb, listEquals;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:nepali_utils/nepali_utils.dart';
import '../models/todo.dart';
import '../providers/habit_provider.dart';
import '../providers/todo_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/quiet_hours_provider.dart';
import '../models/quiet_hours.dart';
import '../services/firebase_sync_service.dart';
import '../utils/constants.dart';
import '../widgets/todo_card.dart';
import '../widgets/app_feedback.dart';
import '../widgets/empty_state.dart';
import '../widgets/nepali_calendar_widget.dart';
import '../widgets/todo_kanban_view.dart';
import 'add_edit_todo_screen.dart';
import 'voice_input_screen.dart';

enum _HomeViewMode { list, kanban }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isSearching = false;
  _HomeViewMode _viewMode = _HomeViewMode.list;
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  // Todos are loaded once by MainShell before this screen is shown. All
  // animation controllers that used to live here (an elastic FAB entrance)
  // have been removed: animating a scale on an elevated surface on the first
  // frame of the app is pure cost, and the bounce is what made the screen
  // feel "wobbly" rather than crisp.

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  IconData _syncIcon(CloudSyncState state) {
    switch (state) {
      case CloudSyncState.unavailable:
        return Icons.cloud_off_rounded;
      case CloudSyncState.signedOut:
        return Icons.cloud_queue_rounded;
      case CloudSyncState.syncing:
        return Icons.cloud_sync_rounded;
      case CloudSyncState.synced:
        return Icons.cloud_done_rounded;
      case CloudSyncState.error:
        return Icons.cloud_off_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(isDark),
            _buildQuietHoursIndicator(isDark),
            _buildSummaryRow(isDark),
            _buildFilterChips(isDark),
            if (_isSearching) _buildSearchBar(),
            Expanded(
              child: switch (_viewMode) {
                _HomeViewMode.list => _buildTodoList(isDark),
                _HomeViewMode.kanban => _buildKanbanView(),
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToAddEdit(context),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text('New task'),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    final theme = Theme.of(context);
    final ink = AppColors.inkOf(context);
    final muted = AppColors.mutedInkOf(context);
    final nepaliDate = _nepaliDateLine();

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 10, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getGreeting(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 25,
                      color: ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$nepaliDate  ·  ${DateFormat('EEE, MMM d').format(DateTime.now())}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: muted,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Voice command',
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const VoiceInputScreen(autoStart: true),
                ),
              ),
              icon: const Icon(Icons.mic_none_rounded, size: 21),
              color: muted,
            ),
            PopupMenuButton<String>(
              tooltip: 'More',
              icon: Icon(Icons.more_horiz_rounded, size: 22, color: muted),
              onSelected: _handleMenuAction,
              itemBuilder: _buildMenuItems,
            ),
          ],
        ),
      ),
    );
  }

  String _nepaliDateLine() {
    final today = NepaliDateTime.now();
    const months = [
      'बैशाख', 'जेठ', 'असार', 'श्रावण',
      'भदौ', 'असोज', 'कार्तिक', 'मंसिर',
      'पौष', 'माघ', 'फागुन', 'चैत्र',
    ];
    return '${_toNepaliDigits(today.day)} ${months[today.month - 1]} '
        '${_toNepaliDigits(today.year)}';
  }

  static const List<String> _nepaliDigits = [
    '०', '१', '२', '३', '४', '५', '६', '७', '८', '९',
  ];

  String _toNepaliDigits(int number) {
    return number
        .toString()
        .split('')
        .map((digit) => _nepaliDigits[int.parse(digit)])
        .join();
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'quiet':
        _showQuietHoursDialog();
        break;
      case 'sync':
        _showSyncDialog();
        break;
      case 'theme':
        context.read<ThemeProvider>().toggleTheme();
        break;
      case 'list':
        setState(() => _viewMode = _HomeViewMode.list);
        break;
      case 'kanban':
        setState(() => _viewMode = _HomeViewMode.kanban);
        break;
      case 'search':
        setState(() {
          _isSearching = !_isSearching;
          if (!_isSearching) {
            _searchController.clear();
            context.read<TodoProvider>().search('');
          }
        });
        break;
    }
  }

  List<PopupMenuEntry<String>> _buildMenuItems(BuildContext context) {
    final isList = _viewMode == _HomeViewMode.list;
    return [
      const PopupMenuItem(
        value: 'search',
        child: _MenuRow(icon: Icons.search_rounded, label: 'Search'),
      ),
      const PopupMenuItem(
        value: 'quiet',
        child: _MenuRow(icon: Icons.nightlight_outlined, label: 'Quiet hours'),
      ),
      const PopupMenuItem(
        value: 'sync',
        child: _MenuRow(icon: Icons.cloud_sync_rounded, label: 'Sync tasks'),
      ),
      PopupMenuItem(
        value: 'theme',
        child: _MenuRow(
          icon: Theme.of(context).brightness == Brightness.dark
              ? Icons.light_mode_rounded
              : Icons.dark_mode_rounded,
          label: Theme.of(context).brightness == Brightness.dark
              ? 'Light theme'
              : 'Dark theme',
        ),
      ),
      PopupMenuItem(
        value: 'list',
        child: _MenuRow(
          icon: Icons.view_list_rounded,
          label: 'List view',
          trailingCheck: isList,
        ),
      ),
      PopupMenuItem(
        value: 'kanban',
        child: _MenuRow(
          icon: Icons.view_kanban_rounded,
          label: 'Board view',
          trailingCheck: !isList,
        ),
      ),
    ];
  }

  /// One quiet line of stats and a 3px completion bar instead of three
  /// coloured, animated tiles. Less ink, less noise, and it never rebuilds
  /// an integer tween on every provider notification.
  Widget _buildSummaryRow(bool isDark) {
    return Selector<TodoProvider, (int, int, int)>(
      selector: (_, p) => (p.totalCount, p.pendingCount, p.completedCount),
      builder: (context, counts, _) {
        final (total, pending, completed) = counts;
        final ink = AppColors.inkOf(context);
        final muted = AppColors.mutedInkOf(context);
        final hairline = AppColors.hairlineOf(context);
        final ratio = total == 0 ? 0.0 : completed / total;

        return RepaintBoundary(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Wrap, not Row: this can never overflow on a narrow phone
                // or at a large system text scale.
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '$total ${total == 1 ? 'task' : 'tasks'}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    _dot(muted),
                    Text(
                      '$pending pending',
                      style: TextStyle(fontSize: 12.5, color: muted),
                    ),
                    _dot(muted),
                    Text(
                      '$completed done',
                      style: TextStyle(fontSize: 12.5, color: muted),
                    ),
                  ],
                ),
                if (total > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 3,
                        backgroundColor: hairline,
                        color: ink,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _dot(Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        '·',
        style: TextStyle(color: color, fontSize: 12.5),
      ),
    );
  }

  Widget _buildFilterChips(bool isDark) {
    return Selector<TodoProvider, TodoFilter>(
      selector: (_, p) => p.currentFilter,
      builder: (context, current, _) {
        final theme = Theme.of(context);
        final accent = theme.colorScheme.primary;
        final onAccent = theme.colorScheme.onPrimary;
        final muted = AppColors.mutedInkOf(context);
        final hairline = AppColors.hairlineOf(context);

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: TodoFilter.values.map((filter) {
              final selected = current == filter;
              return ChoiceChip(
                selected: selected,
                showCheckmark: false,
                avatar: Icon(
                  filter.icon,
                  size: 15,
                  color: selected ? onAccent : muted,
                ),
                label: Text(filter.displayName),
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: selected ? onAccent : muted,
                ),
                selectedColor: accent,
                backgroundColor: Colors.transparent,
                side: BorderSide(color: selected ? accent : hairline),
                shape: const StadiumBorder(),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onSelected: (_) => context.read<TodoProvider>().setFilter(filter),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        textInputAction: TextInputAction.search,
        onChanged: (value) {
          _searchDebounce?.cancel();
          _searchDebounce = Timer(const Duration(milliseconds: 220), () {
            if (mounted) context.read<TodoProvider>().search(value);
          });
        },
        decoration: InputDecoration(
          hintText: 'Search tasks',
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchController,
            builder: (context, value, _) {
              if (value.text.isEmpty) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                tooltip: 'Clear',
                onPressed: () {
                  _searchController.clear();
                  context.read<TodoProvider>().search('');
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildQuietHoursIndicator(bool isDark) {
    return Selector<QuietHoursProvider, bool>(
      selector: (_, provider) => provider.isActiveNow,
      builder: (context, active, _) {
        if (!active) return const SizedBox.shrink();
        final provider = context.read<QuietHoursProvider>();
        final until = TimeOfDay.fromDateTime(
          provider.settings.endTimeForDisplay,
        ).format(context);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 2),
          child: Row(
            children: [
              Icon(
                Icons.nightlight_round,
                size: 13,
                color: AppColors.mutedInkOf(context),
              ),
              const SizedBox(width: 6),
              Text(
                'Quiet hours until $until',
                style: TextStyle(
                  color: AppColors.mutedInkOf(context),
                  fontSize: 11.5,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showQuietHoursDialog() async {
    final provider = context.read<QuietHoursProvider>();
    var enabled = provider.settings.enabled;
    var start = TimeOfDay(
      hour: provider.settings.startMinutes ~/ 60,
      minute: provider.settings.startMinutes % 60,
    );
    var end = TimeOfDay(
      hour: provider.settings.endMinutes ~/ 60,
      minute: provider.settings.endMinutes % 60,
    );
    var saving = false;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> pickStart() async {
            final picked = await showTimePicker(
              context: context,
              initialTime: start,
            );
            if (picked != null) setDialogState(() => start = picked);
          }

          Future<void> pickEnd() async {
            final picked = await showTimePicker(
              context: context,
              initialTime: end,
            );
            if (picked != null) setDialogState(() => end = picked);
          }

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.nightlight_round, color: AppColors.primary),
                SizedBox(width: 8),
                Text('Quiet Hours'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: enabled,
                    onChanged: saving
                        ? null
                        : (value) => setDialogState(() => enabled = value),
                    title: const Text('Silence task reminders'),
                    subtitle: const Text(
                      'Only repeating task reminders are affected. Alarms and timers always ring.',
                    ),
                  ),
                  if (enabled) ...[
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.bedtime_outlined),
                      title: const Text('Start time'),
                      trailing: Text(
                        start.format(context),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      onTap: pickStart,
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.wb_sunny_outlined),
                      title: const Text('End time'),
                      trailing: Text(
                        end.format(context),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      onTap: pickEnd,
                    ),
                    Text(
                      'Windows can cross midnight, for example 10:00 PM to 7:00 AM.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      error!,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        setDialogState(() {
                          saving = true;
                          error = null;
                        });
                        // Extract providers before any await.
                        final todoProvider = context.read<TodoProvider>();
                        final habitProvider = context.read<HabitProvider>();
                        try {
                          await provider.update(
                            QuietHoursSettings(
                              enabled: enabled,
                              startMinutes: QuietHoursSettings.minutes(
                                start.hour,
                                start.minute,
                              ),
                              endMinutes: QuietHoursSettings.minutes(
                                end.hour,
                                end.minute,
                              ),
                            ),
                          );
                          // The Android companion receives the setting through
                          // NotificationService; this also rebuilds Dart/iOS
                          // scheduled occurrences with the same window.
                          await Future.wait([
                            todoProvider.rescheduleAllTaskReminders(),
                            habitProvider.rescheduleAllHabitReminders(),
                          ]);
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                        } catch (_) {
                          if (context.mounted) {
                            setDialogState(() {
                              saving = false;
                              error = 'Could not save quiet-hours settings.';
                            });
                          }
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showSyncDialog() async {
    final provider = context.read<TodoProvider>();
    await provider.initializeSync();
    if (!mounted) return;

    final emailController = TextEditingController(text: provider.syncEmail);
    final passwordController = TextEditingController();
    var busy = false;
    String? message;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final isSignedIn = provider.isSyncSignedIn;
              final syncState = provider.syncState;

              Future<void> runAction(Future<void> Function() action) async {
                if (busy) return;
                setDialogState(() {
                  busy = true;
                  message = null;
                });
                try {
                  await action();
                  if (!context.mounted) return;
                  setDialogState(() {
                    message = 'Tasks synced successfully.';
                  });
                } catch (_) {
                  if (!context.mounted) return;
                  setDialogState(() {
                    message = provider.syncError ??
                        'Could not sync right now. Local tasks are safe.';
                  });
                } finally {
                  if (context.mounted) setDialogState(() => busy = false);
                }
              }

              final errorText = message ?? provider.syncError;
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                title: Row(
                  children: [
                    Icon(
                      _syncIcon(syncState),
                      color: syncState == CloudSyncState.error
                          ? AppColors.danger
                          : AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    const Text('Sync tasks'),
                  ],
                ),
                content: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: !provider.isSyncAvailable
                      ? const Text(
                          kIsWeb
                              ? 'Connecting to Firebase…\n\n'
                                'If this keeps appearing, the web app ID in '
                                'firebase_options.dart needs to be updated '
                                'with the one from Firebase Console → '
                                'Project Settings → Your apps → Web.'
                              : 'Firebase is not configured for this build. '
                                'Run flutterfire configure, then restart the app.',
                        )
                      : isSignedIn
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'This account syncs your tasks between your '
                                  'Android and iPhone.',
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  provider.syncEmail ?? 'Signed in',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (errorText != null) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    errorText,
                                    style: TextStyle(
                                      color: syncState == CloudSyncState.error
                                          ? AppColors.danger
                                          : AppColors.success,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextField(
                                  controller: emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Email',
                                    prefixIcon: Icon(Icons.email_outlined),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: passwordController,
                                  obscureText: true,
                                  onSubmitted: (_) => runAction(
                                    () => provider.signInToSync(
                                      email: emailController.text,
                                      password: passwordController.text,
                                    ),
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Password',
                                    prefixIcon: Icon(Icons.lock_outline),
                                  ),
                                ),
                                if (errorText != null) ...[
                                  const SizedBox(height: 12),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      errorText,
                                      style: const TextStyle(
                                        color: AppColors.danger,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                ),
                actions: !provider.isSyncAvailable
                    ? [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('Close'),
                        ),
                      ]
                    : isSignedIn
                        ? [
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => runAction(provider.syncNow),
                              child: busy
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Sync now'),
                            ),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => runAction(
                                        provider.signOutOfSync,
                                      ),
                              child: const Text('Sign out'),
                            ),
                          ]
                        : [
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () {
                                      final email =
                                          emailController.text.trim();
                                      final password =
                                          passwordController.text;
                                      if (email.isEmpty ||
                                          password.isEmpty) {
                                        setDialogState(() => message =
                                            'Please enter your email and password.');
                                        return;
                                      }
                                      runAction(
                                        () => provider.createSyncAccount(
                                          email: email,
                                          password: password,
                                        ),
                                      );
                                    },
                              child: const Text('Create account'),
                            ),
                            FilledButton(
                              onPressed: busy
                                  ? null
                                  : () {
                                      final email =
                                          emailController.text.trim();
                                      final password =
                                          passwordController.text;
                                      if (email.isEmpty ||
                                          password.isEmpty) {
                                        setDialogState(() => message =
                                            'Please enter your email and password.');
                                        return;
                                      }
                                      runAction(
                                        () => provider.signInToSync(
                                          email: email,
                                          password: password,
                                        ),
                                      );
                                    },
                              child: busy
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Sign in'),
                            ),
                          ],
              );
            },
          );
        },
      );
    } finally {
      emailController.dispose();
      passwordController.dispose();
    }
  }

  Widget _buildKanbanView() {
    return TodoKanbanView(
      onStatusChanged: (todo, status) =>
          context.read<TodoProvider>().updateTodoStatus(todo.id!, status),
      onToggle: _toggleTodo,
      onEdit: (todo) => _navigateToAddEdit(context, todo: todo),
      onDelete: (todo) => _showDeleteDialog(context, todo.id!),
    );
  }

  Widget _buildTodoList(bool isDark) {
    return Selector<TodoProvider, List<Todo>>(
      // Only rebuild the list when the visible rows actually change — not on
      // unrelated notifications such as a cloud-sync state change.
      selector: (_, provider) => provider.todos,
      shouldRebuild: (previous, next) => !listEquals(previous, next),
      builder: (context, todos, _) {

        // A single ListView.builder: lazy layout, one repaint boundary per
        // row. The previous version wrapped the whole list in an
        // AnimatedSwitcher keyed by the active filter, which cross-faded
        // (and therefore rebuilt/rasterised) every visible card whenever a
        // filter or search result changed.
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 120),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          itemCount: todos.isEmpty ? 2 : todos.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return const Padding(
                padding: EdgeInsets.fromLTRB(0, 2, 0, 2),
                child: NepaliCalendarWidget(),
              );
            }
            if (index == 1 && todos.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(top: 36),
                child: EmptyState(
                  message: 'Nothing here yet.\nAdd your first task to begin.',
                ),
              );
            }
            final todoIndex = todos.isEmpty ? index - 2 : index - 1;
            final todo = todos[todoIndex];
            return _TodoListItem(
              key: ValueKey(todo.id ?? todo.createdAt.toIso8601String()),
              todo: todo,
              onToggle: () => _toggleTodo(todo),
              onEdit: () => _navigateToAddEdit(context, todo: todo),
              onDelete: () => _showDeleteDialog(context, todo.id!),
            );
          },
        );
      },
    );
  }

  Future<void> _toggleTodo(Todo todo) async {
    final provider = context.read<TodoProvider>();
    await provider.toggleTodo(todo.id!);
    if (!mounted) return;

    AppFeedback.success(
      context,
      todo.isCompleted
          ? 'Task marked as incomplete'
          : 'Task marked as complete',
    );
  }

  void _navigateToAddEdit(BuildContext context, {Todo? todo}) {
    // The shared page transition (a horizontal slide on every platform) is
    // both lighter than a custom 400 ms slide-up and consistent with the
    // rest of the app.
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => AddEditTodoScreen(todo: todo),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete task?'),
        content: const Text(
          'This removes the task, its reminder and any attached image.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final provider = context.read<TodoProvider>();
              await provider.deleteTodo(id);
              if (!context.mounted) return;
              AppFeedback.success(context, 'Task deleted');
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }
}

/// One task row. Wrapped in its own repaint boundary so toggling a checkbox
/// never repaints the rest of the list.
class _TodoListItem extends StatelessWidget {
  final Todo todo;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TodoListItem({
    super.key,
    required this.todo,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: TodoCard(
        todo: todo,
        onToggle: onToggle,
        onEdit: onEdit,
        onDelete: onDelete,
      ),
    );
  }
}

/// Compact, text-first menu row used by the overflow menu.
class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool trailingCheck;

  const _MenuRow({
    required this.icon,
    required this.label,
    this.trailingCheck = false,
  });

  @override
  Widget build(BuildContext context) {
    final ink = AppColors.inkOf(context);
    final muted = AppColors.mutedInkOf(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: muted),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 13.5, color: ink),
          ),
        ),
        if (trailingCheck)
          Icon(Icons.check_rounded, size: 16, color: ink),
      ],
    );
  }
}

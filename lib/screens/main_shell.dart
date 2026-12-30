import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/alarm_provider.dart';
import '../providers/habit_provider.dart';
import '../providers/quiet_hours_provider.dart';
import '../providers/todo_provider.dart';
import '../services/notification_navigation.dart';
import 'alarm_timer_screen.dart';
import 'habits_screen.dart';
import 'home_screen.dart';

/// Hosts the three destinations, the single bottom navigation bar and the
/// short branded hand-off from the native splash.
///
/// Performance notes
/// -----------------
/// * Tabs are built lazily. `IndexedStack` builds *every* child immediately,
///   so the previous version constructed the Tasks, Alarm/Timer and Habits
///   screens (plus their controllers, timers and list views) in the very
///   first frame. That is the main reason the app felt heavy while starting
///   up and while switching tabs for the first time.
/// * The splash is a static composition with a short cross-fade. It used to
///   drive three repeating animation controllers and two full-screen
///   opacity layers, and it was held on screen for a fixed 850 ms even when
///   the (local, fast) database was ready.
/// * The bottom bar sits inside a hairline divider instead of a shadow, so
///   it does not need an extra blurred layer on every frame.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const Duration _splashMinimum = Duration(milliseconds: 240);
  static const Duration _splashFade = Duration(milliseconds: 220);

  int _selectedIndex = 0;
  bool _loaded = false;
  bool _splashVisible = true;
  final Set<int> _visitedTabs = <int>{0};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    // Only local SQLite reads are awaited. They run after runApp while the
    // splash is already visible; the very short minimum just avoids a
    // one-frame flash, it never delays a slow load beyond its real duration.
    final minimumSplash = Future<void>.delayed(_splashMinimum);
    try {
      await Future.wait<void>([
        context.read<TodoProvider>().loadTodos(),
        context.read<AlarmProvider>().loadAlarms(),
        context.read<HabitProvider>().loadHabits(),
        context.read<QuietHoursProvider>().load(),
        minimumSplash,
      ]);
    } catch (error) {
      debugPrint('Startup data load failed: $error');
      await minimumSplash;
    }
    if (!mounted) return;

    if (context.read<QuietHoursProvider>().enabled) {
      // Rebuilding scheduled reminders is background work; it must never
      // hold the first interactive frame.
      unawaited(
        Future.wait([
          context.read<TodoProvider>().rescheduleAllTaskReminders(),
          context.read<HabitProvider>().rescheduleAllHabitReminders(),
        ]).catchError((error) {
          debugPrint('Quiet-hours reminder refresh failed: $error');
          return <void>[];
        }),
      );
    }

    setState(() => _loaded = true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) NotificationNavigation.tryOpenPendingNotification();
    });
  }

  void _handleSplashFadeEnd() {
    if (_loaded && _splashVisible) {
      setState(() => _splashVisible = false);
    }
  }

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedIndex = index;
      _visitedTabs.add(index);
    });
  }

  /// Only tabs the user has actually opened are built, and once built they
  /// stay alive in the [IndexedStack] so switching back is instant.
  Widget _tabAt(int index) {
    if (!_visitedTabs.contains(index)) return const SizedBox.shrink();
    switch (index) {
      case 0:
        return const HomeScreen();
      case 1:
        return const AlarmTimerScreen();
      default:
        return const HabitsScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = theme.colorScheme.surface;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Status and navigation bar icons now follow the active theme. The old
      // app forced dark icons at start-up, which made them invisible the
      // moment dark mode was enabled.
      value: isDark
          ? SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: surface,
              systemNavigationBarDividerColor: surface,
            )
          : SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: surface,
              systemNavigationBarDividerColor: surface,
            ),
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  for (var i = 0; i < 3; i++) _tabAt(i),
                ],
              ),
            ),
            if (_splashVisible)
              IgnorePointer(
                ignoring: _loaded,
                child: AnimatedOpacity(
                  opacity: _loaded ? 0 : 1,
                  duration: _splashFade,
                  curve: Curves.easeOut,
                  onEnd: _handleSplashFadeEnd,
                  child: const _Splash(),
                ),
              ),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: surface,
            border: Border(
              top: BorderSide(
                color: isDark ? const Color(0xFF2C2C2F) : const Color(0xFFE5E2DA),
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _selectTab,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.checklist_rounded),
                  label: 'Tasks',
                ),
                NavigationDestination(
                  icon: Icon(Icons.alarm_rounded),
                  label: 'Alarms',
                ),
                NavigationDestination(
                  icon: Icon(Icons.local_florist_rounded),
                  label: 'Habits',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Minimal, static launch hand-off: the brand mark on ink, one wordmark line,
/// one descriptor. No repeating controllers, no gradients, no shaders.
class _Splash extends StatelessWidget {
  const _Splash();

  static const Color _ink = Color(0xFF1C1C1E);

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: _ink,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 84,
              height: 84,
              child: Image(
                image: AssetImage('assets/images/splash_logo.png'),
                fit: BoxFit.contain,
              ),
            ),
            SizedBox(height: 26),
            Text(
              'NS TODO',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                letterSpacing: 3.0,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Tasks  ·  Alarms  ·  Habits',
              style: TextStyle(
                color: Color(0x99FFFFFF),
                fontSize: 12.5,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

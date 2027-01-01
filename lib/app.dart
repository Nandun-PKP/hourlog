import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'data/database/app_database.dart';
import 'data/repositories/hour_log_repository.dart';
import 'features/calendar_search/calendar_search_screen.dart';
import 'features/categories/categories_screen.dart';
import 'features/reports/daily_report_screen.dart';
import 'features/reports/monthly_report_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/timeline/timeline_screen.dart';
import 'services/notification_service.dart';

class HourLogApp extends ConsumerStatefulWidget {
  const HourLogApp({super.key});

  @override
  ConsumerState<HourLogApp> createState() => _HourLogAppState();
}

class _HourLogAppState extends ConsumerState<HourLogApp> {
  int _currentIndex = 0;
  int? _pendingHour;
  StreamSubscription<int?>? _notifSub;

  @override
  void initState() {
    super.initState();
    _notifSub = NotificationService.instance.onNotificationTap.listen((hour) {
      if (!mounted) return;
      if (hour == -1) {
        setState(() => _currentIndex = 1); // Daily report
      } else if (hour != null) {
        setState(() {
          _currentIndex = 0;
          _pendingHour = hour;
        });
      }
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(repositoryProvider);

    return StreamBuilder<AppSetting>(
      stream: repo.watchSettings(),
      builder: (context, snapshot) {
        final darkMode = snapshot.data?.darkMode ?? false;

        final pages = [
          TimelineScreen(
            key: ValueKey(_pendingHour),
            initialHourToOpen: _pendingHour,
          ),
          const DailyReportScreen(),
          const MonthlyReportScreen(),
          const CalendarSearchScreen(),
          const CategoriesScreen(),
          const SettingsScreen(),
        ];

        return MaterialApp(
          title: 'HourLog',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
          home: Scaffold(
            body: pages[_currentIndex],
            bottomNavigationBar: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (i) => setState(() {
                _currentIndex = i;
                _pendingHour = null;
              }),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.view_timeline_outlined),
                  selectedIcon: Icon(Icons.view_timeline),
                  label: 'Today',
                ),
                NavigationDestination(
                  icon: Icon(Icons.pie_chart_outline),
                  selectedIcon: Icon(Icons.pie_chart),
                  label: 'Daily',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(Icons.bar_chart),
                  label: 'Monthly',
                ),
                NavigationDestination(
                  icon: Icon(Icons.search),
                  label: 'Search',
                ),
                NavigationDestination(
                  icon: Icon(Icons.category_outlined),
                  selectedIcon: Icon(Icons.category),
                  label: 'Categories',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Settings',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

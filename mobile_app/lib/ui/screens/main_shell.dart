import 'package:flutter/material.dart';
import '../../state/app_controller.dart';
import 'attendance_screen.dart';
import 'courses_screen.dart';
import 'home_screen.dart';
import 'timetable_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  static const _titles = <String>[
    'Home',
    'Courses',
    'Timetable',
    'Attendance',
  ];

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text(
          'This will clear your session token and cached student data from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_logout_button'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await widget.controller.logout();
    }
  }

  Future<void> _refreshCurrentTab() async {
    switch (_selectedIndex) {
      case 0:
        await widget.controller.loadAllDashboardData(isRefresh: true);
        break;
      case 1:
        await widget.controller.loadCourses(isRefresh: true);
        break;
      case 2:
        await widget.controller.loadTimetable(isRefresh: true);
        break;
      case 3:
        await widget.controller.loadAttendance(isRefresh: true);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final screens = [
          HomeScreen(
            controller: widget.controller,
            onNavigateToTab: (idx) => setState(() => _selectedIndex = idx),
          ),
          CoursesScreen(controller: widget.controller),
          TimetableScreen(controller: widget.controller),
          AttendanceScreen(controller: widget.controller),
        ];

        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_selectedIndex]),
            actions: [
              IconButton(
                key: const Key('appbar_refresh_button'),
                tooltip: 'Refresh data',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _refreshCurrentTab,
              ),
              IconButton(
                key: const Key('appbar_logout_button'),
                tooltip: 'Sign out',
                icon: const Icon(Icons.logout_rounded),
                onPressed: _confirmLogout,
              ),
            ],
          ),
          body: SafeArea(
            child: IndexedStack(
              index: _selectedIndex,
              children: screens,
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: 'Courses',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_today_outlined),
                selectedIcon: Icon(Icons.calendar_today_rounded),
                label: 'Timetable',
              ),
              NavigationDestination(
                icon: Icon(Icons.fact_check_outlined),
                selectedIcon: Icon(Icons.fact_check_rounded),
                label: 'Attendance',
              ),
            ],
          ),
        );
      },
    );
  }
}

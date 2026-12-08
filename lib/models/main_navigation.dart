import 'package:flutter/material.dart';

import 'account_screens.dart';
import 'dashboard_screen.dart';
import 'training_history_screen.dart';
import 'training_planner_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key, this.initialProfile});

  final AthleteProfile? initialProfile;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  static const _navy = Color(0xFF101D36);
  static const _dashboardTint = Color(0xD9101D36);
  static const _lightBlue = Color(0xFFEAF2FF);
  static const _darkBlue = Color(0xFF1046A2);

  int _selectedTab = 0;

  void _selectTab(int index) {
    if (_selectedTab == index) return;
    setState(() => _selectedTab = index);
  }

  @override
  Widget build(BuildContext context) {
    final isDashboard = _selectedTab == 0;

    return Scaffold(
      extendBody: isDashboard,
      body: IndexedStack(
        index: _selectedTab,
        children: [
          DashboardScreen(onOpenProfile: () => _selectTab(3)),
          const TrainingPlannerScreen(),
          TrainingHistoryScreen(),
          ProfileScreen(
            initialProfile: widget.initialProfile,
            onBack: () => _selectTab(0),
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: isDashboard ? _dashboardTint : _navy,
          border: const Border(
            top: BorderSide(color: Color(0x26FFFFFF)),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 1),
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              indicatorColor: _lightBlue,
              indicatorShape: const StadiumBorder(),
              elevation: 0,
              height: 64,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
                    (states) {
                  final selected = states.contains(WidgetState.selected);
                  return IconThemeData(
                    color: selected ? _darkBlue : Colors.white70,
                    size: 23,
                  );
                },
              ),
              labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
                    (states) {
                  final selected = states.contains(WidgetState.selected);
                  return TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  );
                },
              ),
            ),
            child: NavigationBar(
              selectedIndex: _selectedTab,
              onDestinationSelected: _selectTab,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_today_outlined),
                  selectedIcon: Icon(Icons.event),
                  label: 'Planner',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history),
                  label: 'History',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
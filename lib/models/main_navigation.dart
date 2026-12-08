import 'package:flutter/material.dart';

import 'account_screens.dart';
import 'dashboard_screen.dart';
import 'training_history_screen.dart';
import 'training_planner_screen.dart';

class MainNavigation extends StatefulWidget {
  final AthleteProfile? initialProfile;

  const MainNavigation({super.key, this.initialProfile});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int selectedTab = 0;

  void _selectTab(int index) {
    if (selectedTab == index) return;

    setState(() {
      selectedTab = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: selectedTab,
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
      bottomNavigationBar: NavigationBarTheme(
        data: const NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: Color(0xFFECE4FF),
          labelTextStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 11),
          ),
        ),
        child: NavigationBar(
          height: 64,
          selectedIndex: selectedTab,
          onDestinationSelected: _selectTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: Color(0xFF473195)),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined),
              selectedIcon: Icon(Icons.event, color: Color(0xFF473195)),
              label: 'Planner',
            ),
            NavigationDestination(
              icon: Icon(Icons.history),
              selectedIcon: Icon(Icons.history, color: Color(0xFF473195)),
              label: 'History',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person, color: Color(0xFF473195)),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
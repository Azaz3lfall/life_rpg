import 'package:flutter/material.dart';

import 'dashboard_screen.dart';
import 'treasury_screen.dart';

import 'destiny_screen.dart'; // New tab
import 'alarms_menu_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  // Re-reading user request: "abas de gemas, grimório, habitos, metas, alarmes"
  // That is exactly 5.
  // Gemas, Grimório, Habitos, Metas, Alarmes.
  // Where is the Dashboard (Quest Board)?
  // I will assume "Hábitos" maps to -> Quest Board (Dashboard).
  // Or "Hábitos" maps to Habit List, and I need a Home.

  // Solution:
  // Tab 0: Dashboard (Home/Missions) -> Label "Início"
  // Tab 1: Habits (List) -> Label "Hábitos"
  // Tab 2: Treasury (Gems) -> Label "Gemas"
  // Tab 3: Goals (Metas) -> Label "Metas"
  // Tab 4: Alarms -> Label "Alarmes"
  // Grimório can be accessed from Dashboard or replace one?
  // Let's use a PageView or IndexedStack.

  // Let's go with 5 tabs provided by standard Flutter BottomNavigationBar (Action: fixed).
  // 0: Dashboard
  // 1: Habits
  // 2: Treasury
  // 3: Goals
  // 4: Alarms
  // And put Grimoire as a Floating Action Button on Dashboard or top icon.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          DashboardScreen(),
          DestinyScreen(), // Was HabitsScreen
          TreasuryScreen(),
          // GoalsScreen(), // Moved to DestinyScreen
          AlarmsMenuScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        backgroundColor: const Color(0xFF1E1E1E),
        indicatorColor: const Color(0xFFBB86FC).withOpacity(0.2),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book, color: Color(0xFFBB86FC)),
            label: 'Códice',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_fire_department_outlined),
            selectedIcon: Icon(
              Icons.local_fire_department,
              color: Color(0xFFBB86FC),
            ),
            label: 'Destino',
          ),
          NavigationDestination(
            icon: Icon(Icons.diamond_outlined),
            selectedIcon: Icon(Icons.diamond, color: Color(0xFFBB86FC)),
            label: 'Gemas',
          ),
          // NavigationDestination for Goals removed
          NavigationDestination(
            icon: Icon(Icons.nights_stay_outlined),
            selectedIcon: Icon(Icons.nights_stay, color: Color(0xFFBB86FC)),
            label: 'Nyx',
          ),
        ],
      ),
    );
  }
}

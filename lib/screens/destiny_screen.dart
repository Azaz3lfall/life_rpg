import 'package:flutter/material.dart';
import 'habits_screen.dart';
import 'goals_screen.dart';
import 'routines_screen.dart';

class DestinyScreen extends StatelessWidget {
  const DestinyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFF121212),
        appBar: AppBar(
          title: const Text('Destino'),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          bottom: const TabBar(
            indicatorColor: Color(0xFFBB86FC),
            labelColor: Color(0xFFBB86FC),
            unselectedLabelColor: Colors.grey,
            tabs: [
              Tab(icon: Icon(Icons.list_alt), text: 'Hábitos'),
              Tab(icon: Icon(Icons.schedule), text: 'Rotinas'),
              Tab(icon: Icon(Icons.flag), text: 'Metas'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [HabitsScreen(), RoutinesScreen(), GoalsScreen()],
        ),
      ),
    );
  }
}

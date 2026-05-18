import 'package:flutter/material.dart';

import '../../features/courts/presentation/home_page.dart';
import '../../features/leaderboard/presentation/leaderboard_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/teams/presentation/teams_page.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  final _pages = const [
    HomePage(),
    TeamsPage(),
    LeaderboardPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: NavigationBar(
        height: 72,
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.sports_basketball),
            label: 'Terrains',
          ),
          NavigationDestination(icon: Icon(Icons.groups), label: 'Equipes'),
          NavigationDestination(
            icon: Icon(Icons.leaderboard),
            label: 'Classement',
          ),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}

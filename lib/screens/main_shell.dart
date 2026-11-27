import 'package:flutter/material.dart';

import '../widgets/road_nav_bar.dart';
import 'exam_screens.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'practice_screens.dart';
import 'progress_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _openTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = <Widget>[
      HomeScreen(onOpenTab: _openTab),
      PracticeHomeScreen(),
      ExamIntroScreen(),
      ProgressScreen(),
      MoreScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: RoadNavBar(
        currentIndex: _index,
        onTap: _openTab,
        items: const <RoadNavItem>[
          RoadNavItem('Ahabanza', Icons.home_outlined, Icons.home),
          RoadNavItem('Imyitozo', Icons.edit_note_outlined, Icons.edit_note),
          RoadNavItem(
              'Ikizamini', Icons.assignment_outlined, Icons.assignment),
          RoadNavItem('Iterambere', Icons.insights_outlined, Icons.insights),
          RoadNavItem('Ibindi', Icons.menu, Icons.menu_open),
        ],
      ),
    );
  }
}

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
  final PageController _pages = PageController();

  /// True while a tap is sliding to a page, so the pages passed on the way do
  /// not move the nav bar.
  bool _sliding = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// Opens a tab from the nav bar (or another screen).
  Future<void> _openTab(int i) async {
    if (i == _index) return;
    final bool neighbour = (i - _index).abs() == 1;
    setState(() => _index = i);
    if (!neighbour || MediaQuery.of(context).disableAnimations) {
      _pages.jumpToPage(i);
      return;
    }
    _sliding = true;
    await _pages.animateToPage(i,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic);
    _sliding = false;
  }

  /// The learner swiped to another page.
  void _onSwiped(int i) {
    if (_sliding || i == _index) return;
    setState(() => _index = i);
  }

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
      // Swipe left or right to move between the tabs. Each page keeps its
      // scroll position, as before.
      body: PageView(
        controller: _pages,
        onPageChanged: _onSwiped,
        children: <Widget>[
          for (final Widget tab in tabs) _KeptPage(child: tab)
        ],
      ),
      bottomNavigationBar: RoadNavBar(
        currentIndex: _index,
        onTap: _openTab,
        items: const <RoadNavItem>[
          RoadNavItem('Ahabanza', Icons.home_outlined, Icons.home),
          RoadNavItem('Imyitozo', Icons.edit_note_outlined, Icons.edit_note),
          RoadNavItem('Ikizamini', Icons.assignment_outlined, Icons.assignment),
          RoadNavItem('Iterambere', Icons.insights_outlined, Icons.insights),
          RoadNavItem('Ibindi', Icons.menu, Icons.menu_open),
        ],
      ),
    );
  }
}

class _KeptPage extends StatefulWidget {
  const _KeptPage({required this.child});

  final Widget child;

  @override
  State<_KeptPage> createState() => _KeptPageState();
}

class _KeptPageState extends State<_KeptPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

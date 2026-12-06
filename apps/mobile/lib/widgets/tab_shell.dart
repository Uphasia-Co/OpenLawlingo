import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The bottom tab bar around the four main pages. Lessons open full screen, outside it.
class TabShell extends StatelessWidget {
  final Widget child;
  final String location;
  const TabShell({super.key, required this.child, required this.location});

  static const tabs = [
    ('/home', 'เรียน', Icons.menu_book_outlined, Icons.menu_book_rounded),
    ('/cards', 'การ์ด', Icons.style_outlined, Icons.style_rounded),
    ('/ranking', 'อันดับ', Icons.leaderboard_outlined, Icons.leaderboard_rounded),
    ('/settings', 'โปรไฟล์', Icons.account_circle_outlined, Icons.account_circle_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final at = tabs.indexWhere((t) => location.startsWith(t.$1));
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        key: const Key('tabs'),
        selectedIndex: at < 0 ? 0 : at,
        onDestinationSelected: (i) => context.go(tabs[i].$1),
        destinations: [
          for (final (_, label, icon, active) in tabs) NavigationDestination(icon: Icon(icon), selectedIcon: Icon(active), label: label),
        ],
      ),
    );
  }
}

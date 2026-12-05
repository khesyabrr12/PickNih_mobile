import 'package:flutter/material.dart';
import 'explore_screen.dart';
import 'home_screen.dart';
import 'my_rentals_screen.dart';
import 'profile_screen.dart';
import 'package:frontend_picknih/widgets/floating_pill_navigation_bar.dart';

class UserNavigationBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int>? onDestinationSelected;

  const UserNavigationBar({
    super.key,
    required this.selectedIndex,
    this.onDestinationSelected,
  });

  static const _destinations = [
    FloatingPillDestination(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    FloatingPillDestination(
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore,
      label: 'Explore',
    ),
    FloatingPillDestination(
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today,
      label: 'My Rentals',
    ),
    FloatingPillDestination(
      icon: Icons.person_outline,
      activeIcon: Icons.person,
      label: 'Profile',
    ),
  ];

  void _handleDefaultNavigation(BuildContext context, int index) {
    if (index == selectedIndex) return;
    final page = switch (index) {
      0 => const HomeScreen(),
      1 => const ExploreScreen(),
      2 => const MyRentalsScreen(),
      3 => const ProfileScreen(),
      _ => null,
    };
    if (page == null) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) => FloatingPillNavigationBar(
    destinations: _destinations,
    selectedIndex: selectedIndex,
    onDestinationSelected: (index) {
      if (onDestinationSelected != null) {
        onDestinationSelected!(index);
      } else {
        _handleDefaultNavigation(context, index);
      }
    },
  );
}

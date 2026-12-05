import 'package:flutter/material.dart';
import 'package:frontend_picknih/widgets/floating_pill_navigation_bar.dart';

class AdminNavigationBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const AdminNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  static const _destinations = [
    FloatingPillDestination(
      icon: Icons.grid_view_outlined,
      activeIcon: Icons.grid_view_rounded,
      label: 'Dashboard',
    ),
    FloatingPillDestination(
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today,
      label: 'Booking',
    ),
    FloatingPillDestination(
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2,
      label: 'Inventaris',
    ),
    FloatingPillDestination(
      icon: Icons.local_shipping_outlined,
      activeIcon: Icons.local_shipping,
      label: 'Jadwal',
    ),
  ];

  @override
  Widget build(BuildContext context) => FloatingPillNavigationBar(
    destinations: _destinations,
    selectedIndex: selectedIndex,
    onDestinationSelected: onDestinationSelected,
  );
}

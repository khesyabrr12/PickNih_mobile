import 'package:flutter/material.dart';
import 'package:frontend_picknih/models/item_model.dart';
import 'package:frontend_picknih/models/package_model.dart';
import 'package:frontend_picknih/services/api_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';
import 'admin_navigation_bar.dart';
import 'booking_management_screen.dart';
import 'dashboard_overview_screen.dart';
import 'inventory_screen.dart';
import 'operational_schedule_screen.dart';
import 'admin_item_form_screen.dart';
import 'admin_package_form_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _selectedTab = 0;
  final _inventoryKey = GlobalKey<InventoryScreenState>();

  static const _titles = [
    'Dashboard',
    'Kelola Booking',
    'Inventaris Alat',
    'Jadwal Operasional',
  ];

  Future<void> _openItemForm([ItemModel? item]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AdminItemFormScreen(item: item)),
    );
    if (saved == true) _inventoryKey.currentState?.reload();
  }

  Future<void> _openPackageForm([PackageModel? package]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminPackageFormScreen(package: package),
      ),
    );
    if (saved == true) _inventoryKey.currentState?.reloadPackages();
  }

  Future<void> _logout() async {
    try {
      await ApiService.logout();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal keluar: $error')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.surface,
    appBar: AppBar(
      backgroundColor: Colors.white,
      title: Text(
        _titles[_selectedTab],
        style: const TextStyle(
          fontFamily: 'Georgia',
          fontWeight: FontWeight.w700,
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Keluar',
          onPressed: _logout,
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: IndexedStack(
      index: _selectedTab,
      children: [
        DashboardOverviewScreen(
          onViewBookings: () => setState(() => _selectedTab = 1),
        ),
        const BookingManagementScreen(),
        InventoryScreen(
          key: _inventoryKey,
          onAddItem: () => _openItemForm(),
          onEditItem: _openItemForm,
          onAddPackage: () => _openPackageForm(),
          onEditPackage: _openPackageForm,
        ),
        const OperationalScheduleScreen(),
      ],
    ),
    bottomNavigationBar: AdminNavigationBar(
      selectedIndex: _selectedTab,
      onDestinationSelected: (index) {
        if (index == 2) _inventoryKey.currentState?.refresh();
        setState(() => _selectedTab = index);
      },
    ),
  );
}

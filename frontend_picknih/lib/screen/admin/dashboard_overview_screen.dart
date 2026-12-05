import 'package:flutter/material.dart';
import 'package:frontend_picknih/models/item_model.dart';
import 'package:frontend_picknih/services/api_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';
import 'admin_widgets.dart';

class DashboardOverviewScreen extends StatefulWidget {
  final VoidCallback onViewBookings;

  const DashboardOverviewScreen({super.key, required this.onViewBookings});

  @override
  State<DashboardOverviewScreen> createState() =>
      _DashboardOverviewScreenState();
}

class _DashboardOverviewScreenState extends State<DashboardOverviewScreen> {
  bool _isLoading = true;
  String? _error;
  String _adminName = 'Admin';
  List<ItemModel> _items = [];
  List<Map<String, dynamic>> _bookings = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Map<String, dynamic>>([
        ApiService.get('/items'),
        ApiService.get('/bookings', authenticated: true),
      ]);
      final user = await ApiService.getCurrentUser();
      if (!mounted) return;
      setState(() {
        _items = (results[0]['data'] as List<dynamic>)
            .map((item) => ItemModel.fromJson(item as Map<String, dynamic>))
            .toList();
        _bookings = (results[1]['data'] as List<dynamic>)
            .map((booking) => Map<String, dynamic>.from(booking as Map))
            .toList();
        _adminName = user?['name']?.toString() ?? 'Admin';
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return _errorView();
    }
    final pending = _bookings.where((booking) {
      final status = booking['status']?.toString();
      return status == 'pending_payment' || status == 'waiting_verification';
    }).toList();
    final active = _bookings.where((booking) {
      final status = booking['status']?.toString();
      return status == 'confirmed' || status == 'rented';
    }).length;
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selamat datang, $_adminName',
                      style: const TextStyle(color: AppColors.textGrey),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Ringkasan operasional PickNih',
                      style: TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: _loadData,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _statCard(
                'Total Booking',
                '${_bookings.length}',
                Icons.receipt_long,
              ),
              const SizedBox(width: 10),
              _statCard(
                'Perlu Konfirmasi',
                '${pending.length}',
                Icons.pending_actions,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _statCard('Sedang Disewa', '$active', Icons.calendar_month),
              const SizedBox(width: 10),
              _statCard('Barang Aktif', '${_items.length}', Icons.inventory_2),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Perlu Konfirmasi',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              TextButton(
                onPressed: widget.onViewBookings,
                child: const Text('Lihat semua'),
              ),
            ],
          ),
          if (pending.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'Tidak ada booking yang perlu dikonfirmasi',
                style: TextStyle(color: AppColors.textGrey),
              ),
            )
          else
            ...pending.take(3).map(_bookingSummary),
        ],
      ),
    );
  }

  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 42),
          const SizedBox(height: 12),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );

  Widget _statCard(String title, String value, IconData icon) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2DECF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          Text(
            title,
            style: const TextStyle(fontSize: 10, color: AppColors.textGrey),
          ),
        ],
      ),
    ),
  );

  Widget _bookingSummary(Map<String, dynamic> booking) => Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 9),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: ListTile(
      title: Text(
        '#PKN-${booking['id']} • ${booking['customer_name'] ?? 'Pelanggan'}',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${adminFormatDate(booking['rental_start'])} • ${adminFormatCurrency(booking['total_amount'])}',
      ),
      trailing: adminStatusBadge(booking['status']?.toString() ?? ''),
    ),
  );
}

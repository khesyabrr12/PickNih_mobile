import 'package:flutter/material.dart';
import 'package:frontend_picknih/services/api_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';
import 'admin_widgets.dart';

class BookingManagementScreen extends StatefulWidget {
  const BookingManagementScreen({super.key});

  @override
  State<BookingManagementScreen> createState() =>
      _BookingManagementScreenState();
}

class _BookingManagementScreenState extends State<BookingManagementScreen> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _bookings = [];

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await ApiService.get('/bookings', authenticated: true);
      if (!mounted) return;
      setState(() {
        _bookings = (response['data'] as List<dynamic>)
            .map((booking) => Map<String, dynamic>.from(booking as Map))
            .toList();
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

  Future<void> _updateStatus(int id, String status) async {
    try {
      final response = await ApiService.patch('/bookings/$id/status', {
        'status': status,
      }, authenticated: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'] ?? 'Status diperbarui')),
      );
      await _loadBookings();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return _errorView();
    }
    return RefreshIndicator(
      onRefresh: _loadBookings,
      child: _bookings.isEmpty
          ? adminEmptyMessage('Belum ada booking')
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Daftar penyewaan',
                        style: TextStyle(
                          fontFamily: 'Georgia',
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Muat ulang',
                      onPressed: _loadBookings,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                ..._bookings.map(_bookingCard),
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
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loadBookings,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );

  Widget _bookingCard(Map<String, dynamic> booking) {
    final id = int.tryParse(booking['id'].toString()) ?? 0;
    final status = booking['status']?.toString() ?? 'unknown';
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE2DECF)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '#PKN-${booking['id']} • ${booking['customer_name'] ?? 'Pelanggan'}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                adminStatusBadge(status),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              '${adminFormatDate(booking['rental_start'])} – ${adminFormatDate(booking['rental_end'])}'
              ' • ${booking['pickup_method'] == 'delivery' ? 'Antar Kurir' : 'Ambil Sendiri'}',
              style: const TextStyle(fontSize: 11, color: AppColors.textGrey),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    adminFormatCurrency(booking['total_amount']),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (status != 'completed' && status != 'cancelled')
                  PopupMenuButton<String>(
                    tooltip: 'Ubah status booking',
                    onSelected: (value) => _updateStatus(id, value),
                    itemBuilder: (_) => adminBookingStatuses
                        .map(
                          (option) => PopupMenuItem(
                            value: option,
                            child: Text(adminStatusLabel(option)),
                          ),
                        )
                        .toList(),
                    child: const Chip(
                      label: Text('Kelola'),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: AppColors.primaryContainer,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:frontend_picknih/services/api_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';
import 'admin_widgets.dart';

class OperationalScheduleScreen extends StatefulWidget {
  const OperationalScheduleScreen({super.key});

  @override
  State<OperationalScheduleScreen> createState() =>
      _OperationalScheduleScreenState();
}

class _OperationalScheduleScreenState extends State<OperationalScheduleScreen> {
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
      final response = await ApiService.get(
        '/bookings/schedule',
        authenticated: true,
      );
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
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
    }
    return RefreshIndicator(
      onRefresh: _loadBookings,
      child: _bookings.isEmpty
          ? adminEmptyMessage('Belum ada jadwal pengambilan atau pengembalian')
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Jadwal pengambilan & pengembalian',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ..._bookings.map((booking) {
                  final details = (booking['details'] as List<dynamic>? ?? [])
                      .map((detail) => Map<String, dynamic>.from(detail as Map))
                      .map((detail) {
                        final name =
                            detail['item_name']?.toString() ??
                            detail['package_name']?.toString() ??
                            'Produk';
                        return '$name × ${detail['quantity'] ?? 1}';
                      })
                      .join(', ');
                  return Card(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  booking['customer_name']?.toString() ??
                                      'Pelanggan',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              adminStatusBadge(
                                booking['status']?.toString() ?? '',
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            details.isEmpty
                                ? 'Rincian barang tidak tersedia'
                                : details,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Ambil: ${adminFormatDate(booking['rental_start'])}  •  '
                            'Kembali: ${adminFormatDate(booking['rental_end'])}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGrey,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            booking['pickup_method'] == 'delivery'
                                ? 'Antar Kurir${booking['delivery_address'] == null ? '' : ' • ${booking['delivery_address']}'}'
                                : 'Ambil Sendiri',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}

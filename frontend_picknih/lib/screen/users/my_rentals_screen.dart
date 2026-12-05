import 'package:flutter/material.dart';
import 'package:frontend_picknih/services/api_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';
import 'user_navigation_bar.dart';

class MyRentalsScreen extends StatefulWidget {
  final int? initialBookingId;

  const MyRentalsScreen({super.key, this.initialBookingId});

  @override
  State<MyRentalsScreen> createState() => _MyRentalsScreenState();
}

class _MyRentalsScreenState extends State<MyRentalsScreen> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _rentals = [];
  bool _openedInitialBooking = false;

  @override
  void initState() {
    super.initState();
    _loadRentals();
  }

  Future<void> _loadRentals() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await ApiService.get('/bookings', authenticated: true);
      if (!mounted) return;
      setState(() {
        _rentals = (response['data'] as List<dynamic>)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
        _isLoading = false;
      });
      final bookingId = widget.initialBookingId;
      if (bookingId != null && !_openedInitialBooking) {
        _openedInitialBooking = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showRentalDetails(bookingId);
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _showRentalDetails(int id) async {
    final future = ApiService.get('/bookings/$id', authenticated: true);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: FutureBuilder<Map<String, dynamic>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 240,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return SizedBox(
                  height: 200,
                  child: Center(
                    child: Text(
                      'Gagal memuat detail: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              final booking = snapshot.data?['data'] as Map<String, dynamic>?;
              if (booking == null) {
                return const SizedBox(
                  height: 180,
                  child: Center(child: Text('Detail booking tidak tersedia')),
                );
              }
              final details = (booking['details'] as List<dynamic>? ?? [])
                  .map((detail) => Map<String, dynamic>.from(detail as Map))
                  .toList();
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD8D5C9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Booking #${booking['id']}',
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _detailRow(
                      'Status',
                      _statusLabel(booking['status']?.toString() ?? ''),
                    ),
                    _detailRow(
                      'Tanggal sewa',
                      '${_formatDate(booking['rental_start'])} – ${_formatDate(booking['rental_end'])}',
                    ),
                    _detailRow(
                      'Pengambilan',
                      booking['pickup_method'] == 'delivery'
                          ? 'Antar kurir'
                          : 'Ambil sendiri',
                    ),
                    if (booking['delivery_address'] != null)
                      _detailRow(
                        'Alamat',
                        booking['delivery_address'].toString(),
                      ),
                    const Divider(height: 24),
                    const Text(
                      'Barang yang disewa',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    ...details.map(
                      (detail) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          detail['item_name']?.toString() ??
                              detail['package_name']?.toString() ??
                              'Produk',
                        ),
                        subtitle: Text('Jumlah ${detail['quantity']}'),
                        trailing: Text(_currency(detail['subtotal'])),
                      ),
                    ),
                    const Divider(height: 24),
                    _detailRow(
                      'Total',
                      _currency(booking['total_amount']),
                      bold: true,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAF7F0),
    appBar: AppBar(
      backgroundColor: Colors.white,
      title: const Text(
        'My Rentals',
        style: TextStyle(fontFamily: 'Georgia', fontWeight: FontWeight.w700),
      ),
      actions: [
        IconButton(
          tooltip: 'Muat ulang',
          onPressed: _loadRentals,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    bottomNavigationBar: const UserNavigationBar(selectedIndex: 2),
    body: _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? _errorView()
        : RefreshIndicator(
            onRefresh: _loadRentals,
            child: _rentals.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 120),
                      Icon(
                        Icons.calendar_month_outlined,
                        size: 52,
                        color: AppColors.textGrey,
                      ),
                      SizedBox(height: 12),
                      Center(
                        child: Text(
                          'Belum ada penyewaan',
                          style: TextStyle(color: AppColors.textGrey),
                        ),
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Riwayat dan status sewa kamu',
                          style: TextStyle(color: AppColors.textGrey),
                        ),
                      ),
                      ..._rentals.map(_rentalCard),
                    ],
                  ),
          ),
  );

  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loadRentals,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );

  Widget _rentalCard(Map<String, dynamic> booking) {
    final status = booking['status']?.toString() ?? '';
    final id = int.tryParse(booking['id'].toString());
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE3DEC8)),
      ),
      child: InkWell(
        onTap: id == null ? null : () => _showRentalDetails(id),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Booking #${booking['id']}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  _statusBadge(status),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.date_range_outlined,
                    size: 17,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '${_formatDate(booking['rental_start'])} – ${_formatDate(booking['rental_end'])}',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                  Text(
                    _currency(booking['total_amount']),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                booking['pickup_method'] == 'delivery'
                    ? 'Antar kurir'
                    : 'Ambil sendiri',
                style: const TextStyle(fontSize: 10, color: AppColors.textGrey),
              ),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Lihat detail  ›',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    final active = status == 'confirmed' || status == 'rented';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: active ? AppColors.primaryContainer : const Color(0xFFFFE7C8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        _statusLabel(status),
        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _detailRow(String title, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: const TextStyle(color: AppColors.textGrey)),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(fontWeight: bold ? FontWeight.w800 : null),
          ),
        ),
      ],
    ),
  );

  String _statusLabel(String status) => switch (status) {
    'pending_payment' => 'Menunggu pembayaran',
    'waiting_verification' => 'Menunggu verifikasi',
    'confirmed' => 'Dikonfirmasi',
    'rented' => 'Sedang disewa',
    'completed' => 'Selesai',
    'cancelled' => 'Dibatalkan',
    _ => status,
  };

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '-';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _currency(dynamic value) {
    final digits = (double.tryParse(value?.toString() ?? '') ?? 0)
        .toStringAsFixed(0);
    return 'Rp ${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
  }
}

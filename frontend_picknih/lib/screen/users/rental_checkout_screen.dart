import 'package:flutter/material.dart';
import 'package:frontend_picknih/screen/users/rental_payment_screen.dart';
import 'package:frontend_picknih/services/api_service.dart';
import 'package:frontend_picknih/services/rental_cart_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';

class RentalCheckoutScreen extends StatefulWidget {
  const RentalCheckoutScreen({super.key});

  @override
  State<RentalCheckoutScreen> createState() => _RentalCheckoutScreenState();
}

class _RentalCheckoutScreenState extends State<RentalCheckoutScreen> {
  static const double _deliveryFee = 25000;
  final _addressController = TextEditingController();
  late Future<Map<String, dynamic>> _profileFuture;
  String _pickupMethod = 'self_pickup';
  bool _isCreatingBooking = false;
  int? _bookingId;
  double? _bookingTotal;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  Future<Map<String, dynamic>> _loadProfile() async {
    final response = await ApiService.get('/users/me', authenticated: true);
    final profile = Map<String, dynamic>.from(response['data'] as Map);
    if (mounted && _addressController.text.isEmpty) {
      _addressController.text = profile['address']?.toString() ?? '';
    }
    return profile;
  }

  Future<void> _continueToPayment() async {
    final cart = RentalCartService.instance;
    if (cart.selectedEntries.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal satu barang untuk checkout'),
        ),
      );
      return;
    }
    if (_pickupMethod == 'delivery' && _addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alamat pengantaran wajib diisi')),
      );
      return;
    }

    final existingBookingId = _bookingId;
    if (existingBookingId != null) {
      await _openPayment(existingBookingId, _bookingTotal ?? cart.subtotal);
      return;
    }

    setState(() => _isCreatingBooking = true);
    try {
      final response = await ApiService.post('/bookings', {
        'rental_start': _dateForApi(cart.rentalStart),
        'rental_end': _dateForApi(cart.rentalEnd),
        'pickup_method': _pickupMethod,
        'delivery_fee': _pickupMethod == 'delivery' ? _deliveryFee : 0,
        if (_pickupMethod == 'delivery')
          'delivery_address': _addressController.text.trim(),
        'details': cart.selectedEntries
            .map(
              (entry) => {
                if (entry.isPackage) 'package_id': entry.id,
                if (!entry.isPackage) 'item_id': entry.id,
                'quantity': entry.quantity,
              },
            )
            .toList(),
      }, authenticated: true);
      final booking = Map<String, dynamic>.from(response['data'] as Map);
      final bookingId = int.parse(booking['booking_id'].toString());
      final amount = double.parse(booking['total_amount'].toString());
      if (!mounted) return;
      setState(() {
        _bookingId = bookingId;
        _bookingTotal = amount;
      });
      await _openPayment(bookingId, amount);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isCreatingBooking = false);
    }
  }

  Future<void> _openPayment(int bookingId, double amount) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            RentalPaymentScreen(bookingId: bookingId, amount: amount),
      ),
    );
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = RentalCartService.instance;
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F0),
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Checkout Sewa',
          style: TextStyle(fontFamily: 'Georgia', fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Gagal memuat profil: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () =>
                          setState(() => _profileFuture = _loadProfile()),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }
          final profile = snapshot.data ?? {};
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _stepLabel('Langkah 1 dari 3 • Ringkasan Penyewa'),
              const SizedBox(height: 12),
              _sectionCard(
                title: 'Informasi Penyewa',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile['name']?.toString() ?? '-',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                            profile['phone']?.toString(),
                            profile['email']?.toString(),
                          ]
                          .where((value) => value != null && value.isNotEmpty)
                          .join(' • '),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _sectionCard(
                title: 'Daftar Sewa (${cart.selectedItemCount} item dipilih)',
                child: Column(
                  children: [
                    for (final entry in cart.selectedEntries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.name,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${entry.quantity} unit • ${cart.durationDays} hari',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppColors.textGrey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              _currency(
                                entry.pricePerDay *
                                    entry.quantity *
                                    cart.durationDays,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Divider(),
                    _totalRow('Subtotal Sewa', cart.selectedSubtotal),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _stepLabel('Langkah 2 dari 3 • Antar atau Ambil Sendiri'),
              const SizedBox(height: 8),
              _pickupOption(
                method: 'delivery',
                title: 'Antar ke Lokasi',
                subtitle: 'Kurir PickNih antar dan jemput alat piknikmu',
                trailing: _currency(_deliveryFee),
                icon: Icons.local_shipping_outlined,
              ),
              if (_pickupMethod == 'delivery') ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _addressController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Alamat pengantaran',
                    hintText: 'Masukkan alamat lengkap',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              _pickupOption(
                method: 'self_pickup',
                title: 'Ambil Sendiri',
                subtitle: 'Ambil langsung di PickNih Hub terdekat',
                trailing: 'Gratis',
                icon: Icons.storefront_outlined,
              ),
              const SizedBox(height: 14),
              _sectionCard(
                title: 'Ringkasan Pembayaran',
                child: Column(
                  children: [
                    _totalRow('Biaya Sewa', cart.selectedSubtotal),
                    const SizedBox(height: 8),
                    _totalRow(
                      _pickupMethod == 'delivery'
                          ? 'Biaya Antar'
                          : 'Biaya Pengambilan',
                      _pickupMethod == 'delivery' ? _deliveryFee : 0,
                    ),
                    const Divider(height: 20),
                    _totalRow(
                      'Total Pembayaran',
                      cart.selectedSubtotal +
                          (_pickupMethod == 'delivery' ? _deliveryFee : 0),
                      bold: true,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: FilledButton.icon(
            onPressed: _isCreatingBooking ? null : _continueToPayment,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            icon: _isCreatingBooking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.arrow_forward),
            label: Text(
              _bookingId == null
                  ? 'Lanjut ke Pembayaran'
                  : 'Lanjutkan Pembayaran',
            ),
          ),
        ),
      ),
    );
  }

  Widget _pickupOption({
    required String method,
    required String title,
    required String subtitle,
    required String trailing,
    required IconData icon,
  }) {
    final selected = _pickupMethod == method;
    return InkWell(
      onTap: () => setState(() => _pickupMethod = method),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE7EFDF) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFFE3DEC8),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textGrey,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              trailing,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 5),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 18,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE3DEC8)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );

  Widget _stepLabel(String label) => Text(
    label,
    style: const TextStyle(fontSize: 10, color: AppColors.textGrey),
  );

  Widget _totalRow(String label, double amount, {bool bold = false}) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: bold ? FontWeight.w700 : null,
          ),
        ),
      ),
      Text(
        _currency(amount),
        style: TextStyle(
          fontSize: 12,
          fontWeight: bold ? FontWeight.w800 : null,
        ),
      ),
    ],
  );

  String _dateForApi(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  String _currency(num value) {
    final digits = value.toStringAsFixed(0);
    return 'Rp ${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
  }
}

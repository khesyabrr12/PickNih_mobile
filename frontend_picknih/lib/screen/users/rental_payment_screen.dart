import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:frontend_picknih/screen/users/booking_success_screen.dart';
import 'package:frontend_picknih/services/api_service.dart';
import 'package:frontend_picknih/services/rental_cart_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';
import 'package:image_picker/image_picker.dart';

class RentalPaymentScreen extends StatefulWidget {
  final int bookingId;
  final double amount;

  const RentalPaymentScreen({
    super.key,
    required this.bookingId,
    required this.amount,
  });

  @override
  State<RentalPaymentScreen> createState() => _RentalPaymentScreenState();
}

class _RentalPaymentScreenState extends State<RentalPaymentScreen> {
  static const _maxImageBytes = 2 * 1024 * 1024;
  final _imagePicker = ImagePicker();
  String _paymentMethod = 'qris';
  XFile? _proofFile;
  Uint8List? _proofBytes;
  bool _isSubmitting = false;

  Future<void> _pickProof() async {
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) return;
      final extension = file.name.split('.').last.toLowerCase();
      if (!['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
        _showMessage('Pilih bukti pembayaran JPG, PNG, atau WEBP');
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > _maxImageBytes) {
        _showMessage('Ukuran bukti pembayaran maksimal 2 MB');
        return;
      }
      if (!mounted) return;
      setState(() {
        _proofFile = file;
        _proofBytes = bytes;
      });
    } catch (error) {
      _showMessage('Bukti pembayaran tidak dapat dipilih: $error');
    }
  }

  Future<void> _submitPayment() async {
    final file = _proofFile;
    final bytes = _proofBytes;
    if (file == null || bytes == null) {
      _showMessage('Unggah bukti pembayaran terlebih dahulu');
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final extension = file.name.split('.').last.toLowerCase();
      final subtype = extension == 'jpg' ? 'jpeg' : extension;
      await ApiService.uploadImage(
        '/payments',
        {'booking_id': widget.bookingId, 'payment_method': _paymentMethod},
        bytes: bytes,
        filename: file.name,
        mimeType: 'image/$subtype',
        method: 'POST',
        fileField: 'payment_proof',
      );
      if (!mounted) return;
      RentalCartService.instance.removeSelected();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => BookingSuccessScreen(
            bookingId: widget.bookingId,
            amount: widget.amount,
          ),
        ),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAF7F0),
    appBar: AppBar(
      backgroundColor: Colors.white,
      title: const Text(
        'Pembayaran Sewa',
        style: TextStyle(fontFamily: 'Georgia', fontWeight: FontWeight.w700),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          'Langkah 3 dari 3 • Pilih Metode Bayar',
          style: const TextStyle(fontSize: 10, color: AppColors.textGrey),
        ),
        const SizedBox(height: 10),
        _paymentOption(
          method: 'qris',
          title: 'QRIS',
          subtitle: 'GoPay, OVO, Dana, ShopeePay, BCA Mobile',
          icon: Icons.qr_code_2,
        ),
        const SizedBox(height: 8),
        _paymentOption(
          method: 'bank_transfer',
          title: 'Transfer Bank',
          subtitle: 'BCA, Mandiri, BNI, BRI',
          icon: Icons.account_balance_outlined,
        ),
        const SizedBox(height: 14),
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
              const Text(
                'Bukti Pembayaran',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'Unggah bukti transfer atau pembayaran QRIS agar pesanan dapat diverifikasi.',
                style: TextStyle(fontSize: 10, color: AppColors.textGrey),
              ),
              const SizedBox(height: 10),
              if (_proofBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    _proofBytes!,
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickProof,
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(
                  _proofFile == null ? 'Pilih Bukti Pembayaran' : 'Ganti Bukti',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F2E9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE3DEC8)),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Pembayaran',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                _currency(widget.amount),
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: FilledButton(
          onPressed: _isSubmitting ? null : _submitPayment,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Konfirmasi Booking Sewa'),
        ),
      ),
    ),
  );

  Widget _paymentOption({
    required String method,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final selected = _paymentMethod == method;
    return InkWell(
      onTap: () => setState(() => _paymentMethod = method),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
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
            const SizedBox(width: 11),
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
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }

  String _currency(num value) {
    final digits = value.toStringAsFixed(0);
    return 'Rp ${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
  }
}

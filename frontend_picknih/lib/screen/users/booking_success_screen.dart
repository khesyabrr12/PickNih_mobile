import 'package:flutter/material.dart';
import 'package:frontend_picknih/screen/users/home_screen.dart';
import 'package:frontend_picknih/screen/users/my_rentals_screen.dart';
import 'package:frontend_picknih/theme/app_colors.dart';

class BookingSuccessScreen extends StatelessWidget {
  final int bookingId;
  final double amount;

  const BookingSuccessScreen({
    super.key,
    required this.bookingId,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAF7F0),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: 130,
              height: 130,
              decoration: const BoxDecoration(
                color: Color(0xFFE7EFDF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_outline,
                size: 78,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE7EFDF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Booking #$bookingId',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Bukti Pembayaran Terkirim',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Georgia',
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1D241E),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Booking kamu sedang menunggu verifikasi pembayaran. Status terbaru dapat dilihat di My Rentals.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.textGrey,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE3DEC8)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Total pembayaran',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                  Text(
                    _currency(amount),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) =>
                        MyRentalsScreen(initialBookingId: bookingId),
                  ),
                  (_) => false,
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: const Text('Lihat Detail Booking'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                  (_) => false,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  backgroundColor: const Color(0xFFE7EFDF),
                  side: BorderSide.none,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: const Text('Kembali ke Beranda'),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  String _currency(num value) {
    final digits = value.toStringAsFixed(0);
    return 'Rp ${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
  }
}

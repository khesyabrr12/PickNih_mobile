import 'package:flutter/material.dart';
import 'package:frontend_picknih/theme/app_colors.dart';

const adminBookingStatuses = [
  'pending_payment',
  'waiting_verification',
  'confirmed',
  'rented',
  'completed',
  'cancelled',
];

String adminStatusLabel(String status) {
  switch (status) {
    case 'pending_payment':
      return 'Menunggu pembayaran';
    case 'waiting_verification':
      return 'Perlu verifikasi';
    case 'confirmed':
      return 'Dikonfirmasi';
    case 'rented':
      return 'Sedang disewa';
    case 'completed':
      return 'Selesai';
    case 'cancelled':
      return 'Dibatalkan';
    default:
      return status;
  }
}

Widget adminStatusBadge(String status) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
  decoration: BoxDecoration(
    color: status == 'confirmed' || status == 'rented'
        ? AppColors.primaryContainer
        : const Color(0xFFFFE4C0),
    borderRadius: BorderRadius.circular(14),
  ),
  child: Text(
    adminStatusLabel(status),
    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
  ),
);

String adminFormatCurrency(dynamic raw) {
  final number = double.tryParse(raw?.toString() ?? '') ?? 0;
  final digits = number.toStringAsFixed(0);
  final grouped = digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp $grouped';
}

String adminFormatDate(dynamic raw) {
  if (raw == null) return '-';
  final parsed = DateTime.tryParse(raw.toString());
  if (parsed == null) return raw.toString();
  return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
}

Widget adminEmptyMessage(String message) => ListView(
  physics: const AlwaysScrollableScrollPhysics(),
  children: [
    const SizedBox(height: 130),
    Icon(
      Icons.inbox_outlined,
      size: 44,
      color: AppColors.textGrey.withValues(alpha: .6),
    ),
    const SizedBox(height: 12),
    Center(
      child: Text(message, style: const TextStyle(color: AppColors.textGrey)),
    ),
  ],
);

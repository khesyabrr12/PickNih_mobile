import 'package:flutter/material.dart';
import 'package:frontend_picknih/screen/users/rental_checkout_screen.dart';
import 'package:frontend_picknih/services/item_service.dart';
import 'package:frontend_picknih/services/package_service.dart';
import 'package:frontend_picknih/services/rental_cart_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';

class RentalCartScreen extends StatelessWidget {
  const RentalCartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = RentalCartService.instance;
    return AnimatedBuilder(
      animation: cart,
      builder: (context, _) => Scaffold(
        backgroundColor: const Color(0xFFFAF7F0),
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: const Text(
            'Keranjang Sewa',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: cart.entries.isEmpty
            ? const Center(
                child: Text(
                  'Keranjang masih kosong',
                  style: TextStyle(color: AppColors.textGrey),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${cart.selectedItemCount} dipilih dari ${cart.itemCount} item',
                          style: const TextStyle(color: AppColors.textGrey),
                        ),
                      ),
                      TextButton(
                        onPressed: cart.toggleSelectAll,
                        child: Text(
                          cart.allSelected
                              ? 'Batal Pilih Semua'
                              : 'Pilih Semua',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final entry in cart.entries) ...[
                    _entryCard(context, cart, entry),
                    const SizedBox(height: 12),
                  ],
                  _summaryCard(cart),
                ],
              ),
        bottomNavigationBar: cart.entries.isEmpty
            ? null
            : SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFE3DEC8))),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Expanded(child: Text('Estimasi Total')),
                            Text(
                              _currency(cart.selectedSubtotal),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed:
                              cart.selectedEntries.isEmpty ||
                                  cart.selectedEntries.any(
                                    (entry) =>
                                        entry.maxQuantity == 0 ||
                                        entry.quantity > entry.maxQuantity,
                                  )
                              ? null
                              : () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const RentalCheckoutScreen(),
                                  ),
                                ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          child: const Text('Lanjut ke Ringkasan Sewa'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _entryCard(
    BuildContext context,
    RentalCartService cart,
    RentalCartEntry entry,
  ) {
    final subtotal = entry.pricePerDay * entry.quantity * cart.durationDays;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE3DEC8)),
      ),
      child: Column(
        children: [
          CheckboxListTile(
            value: entry.isSelected,
            onChanged: (selected) => cart.setSelected(entry, selected ?? false),
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              entry.isPackage ? 'Pilih paket ini' : 'Pilih barang ini',
              style: const TextStyle(fontSize: 11),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: entry.image == null || entry.image!.isEmpty
                    ? _imagePlaceholder()
                    : Image.network(
                        entry.image!,
                        width: 68,
                        height: 68,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _imagePlaceholder(),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _badge(entry.isPackage ? 'Paket Piknik' : 'Alat Satuan'),
                    const SizedBox(height: 5),
                    Text(
                      entry.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_currency(entry.pricePerDay)} / hari',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus dari keranjang',
                onPressed: () => cart.remove(entry),
                icon: const Icon(Icons.delete_outline, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tersedia untuk tanggal ini: ${entry.maxQuantity} ${entry.isPackage ? 'paket' : 'unit'}',
                  style: TextStyle(
                    fontSize: 10,
                    color: entry.maxQuantity == 0
                        ? AppColors.error
                        : AppColors.textGrey,
                  ),
                ),
              ),
              if (entry.quantity > entry.maxQuantity)
                const Text(
                  'Jumlah melebihi stok',
                  style: TextStyle(fontSize: 10, color: AppColors.error),
                ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => _selectDates(context, cart),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: const BoxDecoration(color: Color(0xFFF6F2E9)),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_month_outlined,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '${_date(cart.rentalStart)} – ${_date(cart.rentalEnd)} (${cart.durationDays} hari)',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                  const Text(
                    'Ubah Tanggal',
                    style: TextStyle(
                      fontSize: 9,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _quantityButton(
                icon: Icons.remove,
                onTap: entry.quantity > 1
                    ? () => cart.updateQuantity(entry, entry.quantity - 1)
                    : null,
              ),
              SizedBox(
                width: 36,
                child: Text(
                  '${entry.quantity}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              _quantityButton(
                icon: Icons.add,
                filled: true,
                onTap: entry.quantity < entry.maxQuantity
                    ? () => cart.updateQuantity(entry, entry.quantity + 1)
                    : null,
              ),
              const Spacer(),
              Text(
                _currency(subtotal),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(RentalCartService cart) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF6F2E9),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE3DEC8)),
    ),
    child: Column(
      children: [
        _summaryRow('Subtotal dipilih', _currency(cart.selectedSubtotal)),
        const SizedBox(height: 8),
        const Row(
          children: [
            Expanded(
              child: Text(
                'Biaya antar / ambil sendiri dihitung di langkah berikutnya',
                style: TextStyle(fontSize: 10, color: AppColors.textGrey),
              ),
            ),
          ],
        ),
        const Divider(height: 18),
        _summaryRow(
          'Estimasi Total Dipilih',
          _currency(cart.selectedSubtotal),
          bold: true,
        ),
      ],
    ),
  );

  Widget _summaryRow(String label, String value, {bool bold = false}) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(fontWeight: bold ? FontWeight.w700 : null),
        ),
      ),
      Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w800 : null)),
    ],
  );

  Widget _badge(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0xFFE5EFE0),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 9, color: AppColors.primary),
    ),
  );

  Widget _imagePlaceholder() => Container(
    width: 68,
    height: 68,
    color: AppColors.surfaceContainer,
    child: const Icon(Icons.image_outlined),
  );

  Widget _quantityButton({
    required IconData icon,
    required VoidCallback? onTap,
    bool filled = false,
  }) => IconButton(
    onPressed: onTap,
    visualDensity: VisualDensity.compact,
    icon: Icon(icon, size: 17),
    style: IconButton.styleFrom(
      foregroundColor: filled ? Colors.white : AppColors.primary,
      backgroundColor: filled ? AppColors.primary : const Color(0xFFF6F2E9),
      fixedSize: const Size(30, 30),
    ),
  );

  Future<void> _selectDates(
    BuildContext context,
    RentalCartService cart,
  ) async {
    final selectedStart = await showDatePicker(
      context: context,
      initialDate: cart.rentalStart,
      firstDate: DateUtils.dateOnly(DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selectedStart == null || !context.mounted) return;
    final selectedEnd = await showDatePicker(
      context: context,
      initialDate: cart.rentalEnd.isBefore(selectedStart)
          ? selectedStart
          : cart.rentalEnd,
      firstDate: selectedStart,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selectedEnd == null) return;

    try {
      final items = await ItemService.getItems(
        start: selectedStart,
        end: selectedEnd,
      );
      final packages = await PackageService.getPackages(
        start: selectedStart,
        end: selectedEnd,
      );
      if (!context.mounted) return;

      final availableByEntry = <String, int>{};
      for (final item in items) {
        availableByEntry['item:${item.id}'] = item.availableToday;
      }
      for (final package in packages) {
        availableByEntry['package:${package.id}'] =
            package.availableQuantity ?? 0;
      }
      cart.setRentalDates(selectedStart, selectedEnd, notify: false);
      cart.updateAvailability(availableByEntry);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Stok untuk tanggal tersebut gagal diperiksa: ${error.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    }
  }

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  String _currency(num value) {
    final digits = value.toStringAsFixed(0);
    return 'Rp ${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
  }
}

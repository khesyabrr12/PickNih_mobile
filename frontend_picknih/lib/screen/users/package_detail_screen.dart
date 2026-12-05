import 'package:flutter/material.dart';
import 'package:frontend_picknih/models/package_model.dart';
import 'package:frontend_picknih/screen/users/rental_cart_screen.dart';
import 'package:frontend_picknih/services/package_service.dart';
import 'package:frontend_picknih/services/rental_cart_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';

class PackageDetailScreen extends StatefulWidget {
  final int packageId;

  const PackageDetailScreen({super.key, required this.packageId});

  @override
  State<PackageDetailScreen> createState() => _PackageDetailScreenState();
}

class _PackageDetailScreenState extends State<PackageDetailScreen> {
  late Future<PackageModel> _packageFuture;
  late DateTime _rentalStart;
  late DateTime _rentalEnd;
  bool _isAddingToCart = false;

  @override
  void initState() {
    super.initState();
    final cart = RentalCartService.instance;
    _rentalStart = cart.rentalStart;
    _rentalEnd = cart.rentalEnd;
    _packageFuture = PackageService.getPackageById(
      widget.packageId,
      start: _rentalStart,
      end: _rentalEnd,
    );
  }

  int get _duration => _rentalEnd.difference(_rentalStart).inDays + 1;

  Future<void> _selectDate({required bool start}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: start ? _rentalStart : _rentalEnd,
      firstDate: DateUtils.dateOnly(DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (start) {
        _rentalStart = selected;
        if (_rentalEnd.isBefore(selected)) _rentalEnd = selected;
      } else if (!selected.isBefore(_rentalStart)) {
        _rentalEnd = selected;
      }
      _packageFuture = PackageService.getPackageById(
        widget.packageId,
        start: _rentalStart,
        end: _rentalEnd,
      );
    });
  }

  Future<void> _addPackageToCart(PackageModel package) async {
    final availableQuantity = package.availableQuantity ?? 0;
    final cart = RentalCartService.instance;
    if (cart.entries.isNotEmpty &&
        (DateUtils.dateOnly(cart.rentalStart) !=
                DateUtils.dateOnly(_rentalStart) ||
            DateUtils.dateOnly(cart.rentalEnd) !=
                DateUtils.dateOnly(_rentalEnd))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Samakan tanggal sewa dengan keranjang atau ubah tanggal dari keranjang.',
          ),
        ),
      );
      return;
    }
    if (availableQuantity == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Untuk tanggal ini, stok paket habis')),
      );
      return;
    }
    setState(() => _isAddingToCart = true);
    cart.add(
      id: package.id,
      isPackage: true,
      name: package.name,
      pricePerDay: package.price,
      image: package.image,
      quantity: 1,
      maxQuantity: availableQuantity,
      start: _rentalStart,
      end: _rentalEnd,
    );
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RentalCartScreen()),
    );
    if (mounted) setState(() => _isAddingToCart = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAF7F0),
    body: SafeArea(
      bottom: false,
      child: FutureBuilder<PackageModel>(
        future: _packageFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _errorView(snapshot.error.toString());
          }
          final package = snapshot.data;
          if (package == null) {
            return _errorView('Data paket tidak ditemukan');
          }
          return _packageContent(package);
        },
      ),
    ),
  );

  Widget _errorView(String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Gagal memuat detail paket:\n$message',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => setState(
              () => _packageFuture = PackageService.getPackageById(
                widget.packageId,
              ),
            ),
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );

  Widget _packageContent(PackageModel package) {
    final itemCount = package.items.fold<int>(
      0,
      (total, item) => total + (int.tryParse(item['quantity'].toString()) ?? 0),
    );
    final total = package.price * _duration;
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _hero(package)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCE9D6),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        (package.availableQuantity ?? 0) == 0
                            ? 'Stok habis untuk tanggal ini'
                            : 'Tersedia ${package.availableQuantity ?? 0} paket',
                        style: TextStyle(
                          color: (package.availableQuantity ?? 0) == 0
                              ? AppColors.error
                              : AppColors.primary,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      package.name,
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 21,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D241E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_currency(package.price)} / hari sewa',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (package.description.isNotEmpty) ...[
                      const SizedBox(height: 7),
                      Text(
                        package.description,
                        style: const TextStyle(
                          fontSize: 11,
                          height: 1.45,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                    const SizedBox(height: 17),
                    Text(
                      'Perlengkapan Termasuk ($itemCount Item)',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _contentsList(package.items),
                    const SizedBox(height: 17),
                    _rentalDates(package.price, total),
                  ]),
                ),
              ),
            ],
          ),
        ),
        _bookingFooter(total, package),
      ],
    );
  }

  Widget _hero(PackageModel package) => SizedBox(
    height: 190,
    child: Stack(
      fit: StackFit.expand,
      children: [
        package.image != null && package.image!.isNotEmpty
            ? Image.network(
                package.image!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _heroPlaceholder(),
              )
            : _heroPlaceholder(),
        Positioned(
          left: 14,
          top: 12,
          child: _roundButton(Icons.arrow_back, () => Navigator.pop(context)),
        ),
        Positioned(
          right: 12,
          top: 14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFE7B368),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Text(
              'Paket piknik',
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _heroPlaceholder() => Container(
    color: const Color(0xFFDCE9D6),
    child: const Icon(
      Icons.card_giftcard_outlined,
      size: 52,
      color: AppColors.primary,
    ),
  );

  Widget _contentsList(List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE3DEC8)),
        ),
        child: const Text(
          'Rincian perlengkapan paket belum tersedia.',
          style: TextStyle(fontSize: 11, color: AppColors.textGrey),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3DEC8)),
      ),
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            _packageItem(items[index]),
            if (index != items.length - 1)
              const Divider(height: 1, indent: 12, endIndent: 12),
          ],
        ],
      ),
    );
  }

  Widget _packageItem(Map<String, dynamic> item) {
    final image = item['item_image']?.toString();
    final quantity = int.tryParse(item['quantity']?.toString() ?? '') ?? 1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: image != null && image.isNotEmpty
                ? Image.network(
                    image,
                    width: 35,
                    height: 35,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _itemIcon(),
                  )
                : _itemIcon(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item['item_name']?.toString() ?? 'Perlengkapan piknik',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            quantity == 1 ? '1x' : '${quantity}x',
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemIcon() => Container(
    width: 35,
    height: 35,
    color: const Color(0xFFDCE9D6),
    child: const Icon(
      Icons.outdoor_grill_outlined,
      size: 17,
      color: AppColors.primary,
    ),
  );

  Widget _rentalDates(double dailyPrice, double total) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE3DEC8)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Tanggal Sewa Paket',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '${_duration == 1 ? 'Sewa' : 'Sewa'} $_duration hari',
              style: const TextStyle(fontSize: 9, color: AppColors.textGrey),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Row(
          children: [
            Expanded(child: Text('Mulai Sewa', style: TextStyle(fontSize: 9))),
            SizedBox(width: 8),
            Expanded(
              child: Text('Tanggal Kembali', style: TextStyle(fontSize: 9)),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: _dateBox(_formatDate(_rentalStart), () {
                _selectDate(start: true);
              }),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _dateBox(_formatDate(_rentalEnd), () {
                _selectDate(start: false);
              }),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          color: const Color(0xFFE7EFDF),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Durasi: $_duration hari',
                  style: const TextStyle(fontSize: 10),
                ),
              ),
              Text(
                '${_currency(dailyPrice)} × $_duration',
                style: const TextStyle(fontSize: 9, color: AppColors.textGrey),
              ),
              const SizedBox(width: 9),
              Text(
                _currency(total),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _bookingFooter(double total, PackageModel package) => Container(
    padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFE3DEC8))),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Total Sewa ($_duration ${_duration == 1 ? 'Hari' : 'Hari'})',
                style: const TextStyle(fontSize: 9, color: AppColors.textGrey),
              ),
              Text(
                _currency(total),
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: _isAddingToCart || (package.availableQuantity ?? 0) == 0
              ? null
              : () => _addPackageToCart(package),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25),
            ),
          ),
          icon: _isAddingToCart
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.add_shopping_cart_outlined, size: 17),
          label: Text(
            (package.availableQuantity ?? 0) == 0
                ? 'Stok Habis'
                : 'Tambah ke Keranjang',
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  Widget _dateBox(String date, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F5EF),
        border: Border.all(color: const Color(0xFFE3DEC8)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(child: Text(date, style: const TextStyle(fontSize: 10))),
          const Icon(Icons.calendar_month_outlined, size: 14),
        ],
      ),
    ),
  );

  Widget _roundButton(IconData icon, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(24),
    child: Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .94),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 18, color: AppColors.primary),
    ),
  );

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  String _currency(double value) {
    final digits = value.toStringAsFixed(0);
    final grouped = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp $grouped';
  }
}

import 'package:flutter/material.dart';
import 'package:frontend_picknih/screen/users/rental_cart_screen.dart';
import 'package:frontend_picknih/services/api_service.dart';
import 'package:frontend_picknih/services/rental_cart_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';

class ItemDetailScreen extends StatefulWidget {
  final int? itemId;
  final int? packageId;
  final bool isPackage;
  final String title;
  final String price;
  final double? pricePerDay;
  final int stock;
  final String? description;
  final String? imageUrl;
  const ItemDetailScreen({
    super.key,
    this.itemId,
    this.packageId,
    this.isPackage = false,
    this.title = 'Keranjang Piknik Rotan Klasik',
    this.price = 'Rp 45.000',
    this.pricePerDay,
    this.stock = 6,
    this.description,
    this.imageUrl,
  });

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  int quantity = 1;
  bool favorite = false;
  bool _isAddingToCart = false;
  bool _isCheckingStock = false;
  int _availabilityRequest = 0;
  int _availableStock = 0;
  String? _stockError;
  late DateTime _rentalStart;
  late DateTime _rentalEnd;

  @override
  void initState() {
    super.initState();
    final cart = RentalCartService.instance;
    _rentalStart = cart.rentalStart;
    _rentalEnd = cart.rentalEnd;
    _availableStock = widget.stock;
    _refreshAvailability();
  }

  int get _durationDays => _rentalEnd.difference(_rentalStart).inDays + 1;

  String _dateForApi(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  double get _dailyPrice =>
      widget.pricePerDay ??
      double.tryParse(widget.price.replaceAll(RegExp(r'[^0-9]'), '')) ??
      0;

  double get _estimatedTotal => _dailyPrice * quantity * _durationDays;

  Future<void> _selectDate({required bool start}) async {
    final initial = start ? _rentalStart : _rentalEnd;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateUtils.dateOnly(DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _rentalStart = picked;
        if (_rentalEnd.isBefore(picked)) {
          _rentalEnd = picked;
        }
      } else if (!picked.isBefore(_rentalStart)) {
        _rentalEnd = picked;
      }
    });
    await _refreshAvailability();
  }

  Future<void> _refreshAvailability() async {
    final itemId = widget.itemId;
    if (itemId == null || widget.isPackage) return;

    final request = ++_availabilityRequest;
    setState(() {
      _isCheckingStock = true;
      _stockError = null;
    });
    try {
      final response = await ApiService.get(
        '/items/$itemId?rental_start=${_dateForApi(_rentalStart)}'
        '&rental_end=${_dateForApi(_rentalEnd)}',
      );
      final data = Map<String, dynamic>.from(response['data'] as Map);
      final available = int.parse(data['available_today'].toString());
      if (!mounted || request != _availabilityRequest) return;
      setState(() {
        _availableStock = available;
        _isCheckingStock = false;
      });
    } catch (error) {
      if (!mounted || request != _availabilityRequest) return;
      setState(() {
        _stockError = error.toString().replaceFirst('Exception: ', '');
        _isCheckingStock = false;
      });
    }
  }

  Future<void> _addToCart() async {
    if (widget.itemId == null && widget.packageId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk ini belum terhubung ke katalog API'),
        ),
      );
      return;
    }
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
    if (_isCheckingStock || _stockError != null || _availableStock <= 0) {
      return;
    }
    if (quantity > _availableStock) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Stok tersedia hanya $_availableStock unit untuk tanggal ini',
          ),
        ),
      );
      return;
    }
    setState(() => _isAddingToCart = true);
    cart.add(
      id: widget.isPackage ? widget.packageId! : widget.itemId!,
      isPackage: widget.isPackage,
      name: widget.title,
      pricePerDay: _dailyPrice,
      image: widget.imageUrl,
      quantity: quantity,
      maxQuantity: widget.isPackage ? 99 : _availableStock,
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      children: [
                        Image.network(
                          widget.imageUrl != null && widget.imageUrl!.isNotEmpty
                              ? widget.imageUrl!
                              : 'https://images.unsplash.com/photo-1528605105345-5344ea20e269?w=900',
                          width: double.infinity,
                          height: 300,
                          fit: BoxFit.cover,
                        ),
                        Positioned(
                          left: 14,
                          top: 12,
                          child: _roundButton(
                            context,
                            Icons.arrow_back,
                            () => Navigator.pop(context),
                          ),
                        ),
                        Positioned(
                          right: 14,
                          top: 12,
                          child: _roundButton(
                            context,
                            favorite ? Icons.favorite : Icons.favorite_border,
                            () => setState(() => favorite = !favorite),
                            iconColor: favorite
                                ? AppColors.mutedTerracotta
                                : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Align(
                            alignment: Alignment.center,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE7EBD8),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                widget.isPackage
                                    ? 'Paket siap disewa'
                                    : _isCheckingStock
                                    ? 'Memeriksa stok...'
                                    : _stockError != null
                                    ? 'Stok belum dapat diperiksa'
                                    : _availableStock == 0
                                    ? 'Stok habis untuk tanggal ini'
                                    : 'Tersedia $_availableStock unit untuk disewa',
                                style: const TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          if (_stockError != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Gagal memeriksa stok: $_stockError',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.error,
                                fontSize: 10,
                              ),
                            ),
                            TextButton(
                              onPressed: _isCheckingStock
                                  ? null
                                  : _refreshAvailability,
                              child: const Text('Coba periksa lagi'),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  widget.title,
                                  style: const TextStyle(
                                    fontFamily: 'Georgia',
                                    fontSize: 20,
                                    height: 1.05,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                '★ 4.8 (42 sewa)',
                                style: TextStyle(
                                  fontSize: 9,
                                  color: AppColors.tertiary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Text(
                            '${widget.price} / ${widget.isPackage ? 'paket' : 'hari'}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            widget.description?.isNotEmpty == true
                                ? widget.description!
                                : 'Informasi barang dan ketentuan sewa.',
                            style: const TextStyle(
                              fontSize: 9,
                              height: 1.45,
                              color: AppColors.textGrey,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pilih Tanggal & Jumlah Sewa',
                                  style: TextStyle(
                                    fontFamily: 'Georgia',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Tanggal Mulai',
                                        style: TextStyle(fontSize: 9),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        'Tanggal Kembali',
                                        style: TextStyle(fontSize: 9),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _dateBox(
                                        _formatDate(_rentalStart),
                                        () => _selectDate(start: true),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _dateBox(
                                        _formatDate(_rentalEnd),
                                        () => _selectDate(start: false),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  height: 1,
                                  color: const Color(0xFFE7E4D8),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            widget.isPackage
                                                ? 'Jumlah Paket'
                                                : 'Jumlah Unit',
                                            style: TextStyle(fontSize: 9),
                                          ),
                                          Text(
                                            widget.isPackage
                                                ? 'Pilih jumlah paket'
                                                : _isCheckingStock
                                                ? 'Memeriksa stok tanggal sewa...'
                                                : 'Maks. $_availableStock unit tersedia',
                                            style: const TextStyle(
                                              fontSize: 8,
                                              color: AppColors.textGrey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    _quantityButton(
                                      Icons.remove,
                                      () => setState(() {
                                        if (quantity > 1) quantity--;
                                      }),
                                    ),
                                    SizedBox(
                                      width: 34,
                                      child: Text(
                                        '$quantity',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    _quantityButton(
                                      Icons.add,
                                      () => setState(() {
                                        if (quantity < _availableStock) {
                                          quantity++;
                                        }
                                      }),
                                      filled: true,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  height: 1,
                                  color: const Color(0xFFE7E4D8),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Durasi: $_durationDays hari',
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                    Text(
                                      _formatCurrency(_estimatedTotal),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Spesifikasi & Ketentuan Sewa',
                            style: TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Ukuran',
                                      style: TextStyle(fontSize: 9),
                                    ),
                                    Text(
                                      '42 x 30 x 22 cm',
                                      style: TextStyle(fontSize: 9),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 9),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Material',
                                      style: TextStyle(fontSize: 9),
                                    ),
                                    Text(
                                      'Rotan Alami & Kain Linen',
                                      style: TextStyle(fontSize: 9),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 9),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Kebersihan',
                                      style: TextStyle(fontSize: 9),
                                    ),
                                    Text(
                                      'Dicuci dan diseterilkan',
                                      style: TextStyle(fontSize: 9),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 9),
                                Text(
                                  'Tanpa uang jaminan. Wajib dikembalikan dalam kondisi kering supaya rotan tidak rusak.',
                                  style: TextStyle(
                                    fontSize: 8,
                                    color: AppColors.textGrey,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE7E4D8))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Estimasi Biaya Sewa',
                          style: TextStyle(
                            fontSize: 8,
                            color: AppColors.textGrey,
                          ),
                        ),
                        Text(
                          _formatCurrency(_estimatedTotal),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed:
                        _isAddingToCart ||
                            _isCheckingStock ||
                            _stockError != null ||
                            (!widget.isPackage && _availableStock == 0) ||
                            (!widget.isPackage && quantity > _availableStock)
                        ? null
                        : _addToCart,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                    child: _isAddingToCart
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.shopping_bag_outlined, size: 16),
                              SizedBox(width: 6),
                              Text(
                                'Tambah ke Keranjang',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roundButton(
    BuildContext context,
    IconData icon,
    VoidCallback onTap, {
    Color iconColor = AppColors.primary,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .95),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 18, color: iconColor),
    ),
  );

  Widget _dateBox(String date, VoidCallback onTap) => InkWell(
    onTap: onTap,
    child: Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFDAD7CA)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(date, style: const TextStyle(fontSize: 9))),
          const Icon(Icons.calendar_month_outlined, size: 15),
        ],
      ),
    ),
  );

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  String _formatCurrency(double amount) {
    final digits = amount.toStringAsFixed(0);
    final grouped = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp $grouped';
  }

  Widget _quantityButton(
    IconData icon,
    VoidCallback onTap, {
    bool filled = false,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: filled ? AppColors.primary : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: filled ? AppColors.primary : const Color(0xFFDAD7CA),
        ),
      ),
      child: Icon(
        icon,
        size: 15,
        color: filled ? Colors.white : AppColors.textDark,
      ),
    ),
  );
}

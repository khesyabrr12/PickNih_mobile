import 'package:flutter/material.dart';
import 'package:frontend_picknih/models/item_model.dart';
import 'package:frontend_picknih/models/package_model.dart';
import 'package:frontend_picknih/services/item_service.dart';
import 'package:frontend_picknih/services/package_service.dart';
import 'package:frontend_picknih/services/rental_cart_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';
import 'item_detail_screen.dart';
import 'package_detail_screen.dart';
import 'rental_cart_screen.dart';
import 'user_navigation_bar.dart';

class ExploreScreen extends StatefulWidget {
  final int initialTab;
  final String initialQuery;

  const ExploreScreen({super.key, this.initialTab = 0, this.initialQuery = ''});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  static const Color _forestGreen = Color(0xFF284231);
  static const Color _creamBg = Color(0xFFFAF7F0);
  static const Color _cardBorder = Color(0xFFE3DEC8);
  static const Color _sageButtonBg = Color(0xFFDDE8DA);
  static const Color _amberBadgeBg = Color(0xFFEBC599);
  static const Color _amberBadgeText = Color(0xFF8A4B08);

  late Future<List<ItemModel>> _itemsFuture;
  late Future<List<PackageModel>> _packagesFuture;
  late int _selectedTab;
  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  late final TextEditingController _searchController;

  final List<String> _categories = const [
    'Semua',
    'Tikar Piknik',
    'Keranjang',
    'Meja & Kursi',
  ];

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _searchQuery = widget.initialQuery;
    _searchController = TextEditingController(text: widget.initialQuery);
    final cart = RentalCartService.instance;
    _itemsFuture = ItemService.getItems(
      start: cart.rentalStart,
      end: cart.rentalEnd,
    );
    _packagesFuture = PackageService.getPackages(
      start: cart.rentalStart,
      end: cart.rentalEnd,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _creamBg,
      bottomNavigationBar: const UserNavigationBar(selectedIndex: 1),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 14),
              _buildSegmentedTabs(),
              const SizedBox(height: 12),
              _buildSearchAndFilter(),
              const SizedBox(height: 12),
              if (_selectedTab == 0) ...[
                _buildCategoryChips(),
                const SizedBox(height: 14),
                _buildItemsGrid(),
              ] else
                _buildPackagesGrid(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Explore Sewa',
              style: TextStyle(
                fontFamily: 'Georgia',
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1D241E),
              ),
            ),
          ),
          _cartButton(),
        ],
      ),
    );
  }

  Widget _cartButton() => AnimatedBuilder(
    animation: RentalCartService.instance,
    builder: (context, _) => InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const RentalCartScreen()),
      ),
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: _cardBorder),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              size: 19,
              color: _forestGreen,
            ),
          ),
          if (RentalCartService.instance.itemCount > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: const BoxDecoration(
                  color: _forestGreen,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '${RentalCartService.instance.itemCount}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _buildSegmentedTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFECE9E0),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _cardBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _segmentPill(
              label: 'Alat Satuan',
              selected: _selectedTab == 0,
              onTap: () => setState(() => _selectedTab = 0),
            ),
          ),
          Expanded(
            child: _segmentPill(
              label: 'Paket Piknik',
              selected: _selectedTab == 1,
              onTap: () => setState(() => _selectedTab = 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentPill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? _forestGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFF3E473F),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Cari tikar, kursi, lampu..',
              hintStyle: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textGrey,
              ),
              prefixIcon: const Icon(
                Icons.search,
                size: 18,
                color: AppColors.textGrey,
              ),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 10,
                horizontal: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: const BorderSide(color: _cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: const BorderSide(color: _cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: const BorderSide(color: _forestGreen),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _cardBorder),
          ),
          child: const Row(
            children: [
              Icon(Icons.filter_list, size: 15, color: Color(0xFF3E473F)),
              SizedBox(width: 4),
              Text(
                'Populer',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF3E473F),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final selected = _selectedCategory == category;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = category),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: selected ? _forestGreen : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? _forestGreen : _cardBorder,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                category,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : const Color(0xFF3E473F),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPackagesGrid() => FutureBuilder<List<PackageModel>>(
    future: _packagesFuture,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: CircularProgressIndicator(color: _forestGreen),
          ),
        );
      }
      if (snapshot.hasError) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Column(
              children: [
                Text(
                  'Gagal memuat paket: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => setState(
                    () => _packagesFuture = PackageService.getPackages(
                      start: RentalCartService.instance.rentalStart,
                      end: RentalCartService.instance.rentalEnd,
                    ),
                  ),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        );
      }
      final packages = (snapshot.data ?? []).where((package) {
        return _searchQuery.isEmpty ||
            package.name.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
      if (packages.isEmpty) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 30),
            child: Text('Belum ada paket piknik tersedia'),
          ),
        );
      }
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: packages.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.67,
        ),
        itemBuilder: (context, index) => _packageCard(packages[index]),
      );
    },
  );

  Widget _packageCard(PackageModel package) {
    final price = _formatPrice(package.price);
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PackageDetailScreen(packageId: package.id),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: package.image != null && package.image!.isNotEmpty
                  ? Image.network(
                      package.image!,
                      height: 112,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _packageImagePlaceholder(),
                    )
                  : _packageImagePlaceholder(),
            ),
            const SizedBox(height: 9),
            Text(
              package.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1D241E),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                package.description.isEmpty
                    ? 'Paket piknik siap disewa'
                    : package.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: AppColors.textGrey),
              ),
            ),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: price,
                    style: const TextStyle(
                      fontSize: 11,
                      color: _forestGreen,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const TextSpan(
                    text: ' /hari',
                    style: TextStyle(fontSize: 9.5, color: AppColors.textGrey),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 7),
            Container(
              height: 30,
              decoration: BoxDecoration(
                color: _sageButtonBg,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: const Text(
                'Lihat Paket',
                style: TextStyle(
                  fontSize: 10.5,
                  color: _forestGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _packageImagePlaceholder() => Container(
    height: 112,
    width: double.infinity,
    color: const Color(0xFFE9E5DA),
    child: const Icon(Icons.card_giftcard_outlined, color: AppColors.textGrey),
  );

  Widget _buildItemsGrid() {
    return FutureBuilder<List<ItemModel>>(
      future: _itemsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: CircularProgressIndicator(color: _forestGreen),
            ),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Text(
                'Gagal memuat barang: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final allItems = snapshot.data ?? [];
        final items = allItems.where((item) {
          final matchesSearch =
              _searchQuery.isEmpty ||
              item.name.toLowerCase().contains(_searchQuery.toLowerCase());
          final matchesCategory =
              _selectedCategory == 'Semua' ||
              item.name.toLowerCase().contains(
                _selectedCategory.split(' ').first.toLowerCase(),
              );
          return matchesSearch && matchesCategory;
        }).toList();

        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Text('Belum ada barang tersedia'),
            ),
          );
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.67,
          ),
          itemBuilder: (context, index) => _exploreCard(context, items[index]),
        );
      },
    );
  }

  Widget _exploreCard(BuildContext context, ItemModel item) {
    final price = _formatPrice(item.pricePerDay);
    final isLowStock = item.availableToday > 0 && item.availableToday <= 2;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ItemDetailScreen(
            itemId: item.id,
            title: item.name,
            price: price,
            pricePerDay: item.pricePerDay,
            stock: item.availableToday,
            description: item.description,
            imageUrl: item.image,
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: item.image != null && item.image!.isNotEmpty
                      ? Image.network(
                          item.image!,
                          height: 112,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            height: 112,
                            width: double.infinity,
                            color: const Color(0xFFE9E5DA),
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: AppColors.textGrey,
                            ),
                          ),
                        )
                      : Container(
                          height: 112,
                          width: double.infinity,
                          color: const Color(0xFFE9E5DA),
                          child: const Icon(
                            Icons.image_outlined,
                            color: AppColors.textGrey,
                          ),
                        ),
                ),
                Positioned(
                  left: 7,
                  top: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isLowStock
                          ? _amberBadgeBg
                          : Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      item.availableToday == 0
                          ? 'Habis'
                          : isLowStock
                          ? 'Sisa ${item.availableToday}'
                          : 'Tersedia ${item.availableToday}',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: isLowStock
                            ? _amberBadgeText
                            : const Color(0xFF1D241E),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1D241E),
              ),
            ),
            const SizedBox(height: 4),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: price,
                    style: const TextStyle(
                      fontSize: 11,
                      color: _forestGreen,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const TextSpan(
                    text: ' /hari',
                    style: TextStyle(fontSize: 9.5, color: AppColors.textGrey),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Container(
              height: 30,
              decoration: BoxDecoration(
                color: _sageButtonBg,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: const Text(
                'Sewa Sekarang',
                style: TextStyle(
                  fontSize: 10.5,
                  color: _forestGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatPrice(double price) {
    final digits = price.toStringAsFixed(0);
    final grouped = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp $grouped';
  }
}

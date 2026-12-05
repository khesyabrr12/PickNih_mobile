import 'package:flutter/material.dart';
import 'package:frontend_picknih/models/item_model.dart';
import 'package:frontend_picknih/models/package_model.dart';
import 'package:frontend_picknih/services/api_service.dart';
import 'package:frontend_picknih/services/item_service.dart';
import 'package:frontend_picknih/services/package_service.dart';
import 'package:frontend_picknih/services/rental_cart_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';
import 'explore_screen.dart';
import 'item_detail_screen.dart';
import 'package_detail_screen.dart';
import 'rental_cart_screen.dart';
import 'user_navigation_bar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _forestGreen = Color(0xFF284231);
  static const Color _creamBg = Color(0xFFFAF7F0);
  static const Color _cardBorder = Color(0xFFE3DEC8);
  static const Color _softSageBg = Color(0xFFDCE7D6);

  late Future<List<ItemModel>> _itemsFuture;
  late Future<List<PackageModel>> _packagesFuture;
  late Future<Map<String, dynamic>> _profileFuture;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final cart = RentalCartService.instance;
    _itemsFuture = ItemService.getItems(
      start: cart.rentalStart,
      end: cart.rentalEnd,
    );
    _packagesFuture = PackageService.getPackages(
      start: cart.rentalStart,
      end: cart.rentalEnd,
    );
    _profileFuture = _fetchProfile();
  }

  Future<Map<String, dynamic>> _fetchProfile() async {
    final response = await ApiService.get('/users/me', authenticated: true);
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  void _openSearch(String query) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExploreScreen(initialQuery: query.trim()),
      ),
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
      bottomNavigationBar: const UserNavigationBar(selectedIndex: 0),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const SizedBox(height: 14),
              _searchField(),
              const SizedBox(height: 16),
              _hero(),
              const SizedBox(height: 20),
              _sectionHeader(
                title: 'Kategori Sewa',
                actionLabel: 'Lihat Semua',
                onActionTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const ExploreScreen()),
                ),
              ),
              const SizedBox(height: 12),
              _categories(),
              const SizedBox(height: 18),
              _packageBanner(context),
              const SizedBox(height: 20),
              _sectionHeader(
                title: 'Alat Populer Disewa',
                actionLabel: 'Semua Alat',
                onActionTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const ExploreScreen()),
                ),
              ),
              const SizedBox(height: 12),
              _popularRow(context),
              const SizedBox(height: 20),
              _sectionHeader(
                title: 'Rekomendasi Paket',
                actionLabel: 'Semua Paket',
                onActionTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ExploreScreen(initialTab: 1),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _recommendation(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _cardBorder),
              image: const DecorationImage(
                image: AssetImage('assets/images/pp.jpg'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FutureBuilder<Map<String, dynamic>>(
              future: _profileFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Profil gagal dimuat',
                        style: TextStyle(fontSize: 10, color: AppColors.error),
                      ),
                      GestureDetector(
                        onTap: () =>
                            setState(() => _profileFuture = _fetchProfile()),
                        child: const Text(
                          'Ketuk untuk coba lagi',
                          style: TextStyle(
                            fontSize: 11,
                            color: _forestGreen,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  );
                }
                final name = snapshot.data?['name']?.toString();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selamat sore,',
                      style: TextStyle(fontSize: 11, color: AppColors.textGrey),
                    ),
                    Text(
                      snapshot.connectionState == ConnectionState.waiting
                          ? 'Memuat profil...'
                          : 'Halo, ${name?.isNotEmpty == true ? name : 'Pengguna'}!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D241E),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          _circleButton(Icons.notifications_none),
          const SizedBox(width: 8),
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
          _circleButton(Icons.shopping_bag_outlined),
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

  Widget _circleButton(IconData icon) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      border: Border.all(color: _cardBorder),
    ),
    child: Icon(icon, size: 19, color: _forestGreen),
  );

  Widget _searchField() => TextField(
    controller: _searchController,
    textInputAction: TextInputAction.search,
    onSubmitted: _openSearch,
    decoration: InputDecoration(
      hintText: 'Cari tikar, keranjang, atau paket piknik...',
      hintStyle: const TextStyle(fontSize: 12, color: AppColors.textGrey),
      prefixIcon: const Icon(Icons.search, size: 19, color: AppColors.textGrey),
      suffixIcon: IconButton(
        tooltip: 'Cari',
        onPressed: () => _openSearch(_searchController.text),
        icon: const Icon(Icons.arrow_forward, size: 18),
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: _cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: _cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: _forestGreen),
      ),
    ),
  );

  Widget _hero() => Container(
    height: 155,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      image: const DecorationImage(
        image: AssetImage('assets/images/couple.jpg'),
        fit: BoxFit.cover,
      ),
    ),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [Color(0x33193224), Color(0xE61B3828)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE7B368),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Promo Akhir Pekan',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2B2112),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Hemat 20% Sewa\nPaket Couple',
            style: TextStyle(
              fontFamily: 'Georgia',
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Sudah termasuk tikar, keranjang rotan\n& bantal.',
            style: TextStyle(
              color: Color(0xFFE6ECE7),
              fontSize: 9.5,
              height: 1.3,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _sectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onActionTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Georgia',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1D241E),
          ),
        ),
        GestureDetector(
          onTap: onActionTap,
          child: Text(
            actionLabel,
            style: const TextStyle(
              fontSize: 11,
              color: _forestGreen,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _categories() => Row(
    children: [
      _categoryCard(
        Icons.grid_on_rounded,
        'Tikar',
        const Color(0xFFE5EFE0),
        _forestGreen,
      ),
      const SizedBox(width: 10),
      _categoryCard(
        Icons.shopping_basket_outlined,
        'Keranjang',
        const Color(0xFFE5EFE0),
        _forestGreen,
      ),
      const SizedBox(width: 10),
      _categoryCard(
        Icons.table_restaurant_outlined,
        'Meja Lipat',
        const Color(0xFFE5EFE0),
        _forestGreen,
      ),
      const SizedBox(width: 10),
      _categoryCard(
        Icons.change_history_rounded,
        'Paket',
        const Color(0xFFF6E3CE),
        const Color(0xFFB56928),
      ),
    ],
  );

  Widget _categoryCard(
    IconData icon,
    String label,
    Color circleBg,
    Color iconColor,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ExploreScreen(initialTab: label == 'Paket' ? 1 : 0),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _cardBorder),
          ),
          child: Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: circleBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2B332C),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _packageBanner(BuildContext context) => GestureDetector(
    onTap: () => Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const ExploreScreen(initialTab: 1)),
    ),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _softSageBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Plan Your Perfect Picnic',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: _forestGreen,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Bingung pilih\nalat? Pilih Paket\nSiap Pakai!',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D241E),
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _forestGreen,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Jelajahi Paket',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward, size: 12, color: Colors.white),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              image: const DecorationImage(
                image: AssetImage('assets/images/couple.jpg'),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _popularRow(BuildContext context) => FutureBuilder<List<ItemModel>>(
    future: _itemsFuture,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(18),
            child: CircularProgressIndicator(color: _forestGreen),
          ),
        );
      }
      if (snapshot.hasError) {
        return Text(
          'Gagal memuat barang: ${snapshot.error}',
          style: const TextStyle(fontSize: 11, color: AppColors.textGrey),
        );
      }
      final items = snapshot.data ?? [];
      if (items.isEmpty) {
        return const Text(
          'Belum ada barang tersedia',
          style: TextStyle(fontSize: 11, color: AppColors.textGrey),
        );
      }
      return Row(
        children: [
          for (var index = 0; index < items.length && index < 2; index++) ...[
            if (index > 0) const SizedBox(width: 12),
            Expanded(child: _productCard(context, items[index])),
          ],
          if (items.length == 1) const Spacer(),
        ],
      );
    },
  );

  Widget _productCard(BuildContext context, ItemModel item) {
    final price = _formatPrice(item.pricePerDay);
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
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: item.image == null || item.image!.isEmpty
                  ? Container(
                      height: 92,
                      width: double.infinity,
                      color: AppColors.surfaceContainer,
                      child: const Icon(Icons.image_outlined),
                    )
                  : Image.network(
                      item.image!,
                      height: 92,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 92,
                        width: double.infinity,
                        color: AppColors.surfaceContainer,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1D241E),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Tersedia ${item.availableToday} unit',
              style: const TextStyle(fontSize: 10, color: AppColors.textGrey),
            ),
            const SizedBox(height: 8),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: price,
                    style: const TextStyle(
                      fontSize: 11.5,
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

  Widget _recommendation(BuildContext context) =>
      FutureBuilder<List<PackageModel>>(
        future: _packagesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: CircularProgressIndicator(color: _forestGreen),
              ),
            );
          }
          if (snapshot.hasError) {
            return Text(
              'Gagal memuat paket: ${snapshot.error}',
              style: const TextStyle(fontSize: 11, color: AppColors.textGrey),
            );
          }
          final packages = snapshot.data ?? [];
          if (packages.isEmpty) {
            return const Text(
              'Yah belum ada paket piknik tersedia.',
              style: TextStyle(fontSize: 11, color: AppColors.textGrey),
            );
          }
          final package = packages.first;
          final price = _formatPrice(package.price);
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PackageDetailScreen(packageId: package.id),
              ),
            ),
            child: Container(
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
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(17),
                        ),
                        child:
                            package.image != null && package.image!.isNotEmpty
                            ? Image.network(
                                package.image!,
                                width: double.infinity,
                                height: 128,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _packageImagePlaceholder(),
                              )
                            : _packageImagePlaceholder(),
                      ),
                      Positioned(
                        left: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'Paket Piknik',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1D241E),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                package.name,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1D241E),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                package.description.isEmpty
                                    ? 'Paket perlengkapan piknik siap disewa'
                                    : package.description,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              price,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: _forestGreen,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Text(
                              'per hari',
                              style: TextStyle(
                                fontSize: 9.5,
                                color: AppColors.textGrey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

  Widget _packageImagePlaceholder() => Container(
    width: double.infinity,
    height: 128,
    color: _softSageBg,
    child: const Icon(
      Icons.card_giftcard_outlined,
      size: 34,
      color: _forestGreen,
    ),
  );
}

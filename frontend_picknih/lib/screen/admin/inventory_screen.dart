import 'package:flutter/material.dart';
import 'package:frontend_picknih/models/item_model.dart';
import 'package:frontend_picknih/models/package_model.dart';
import 'package:frontend_picknih/services/api_service.dart';
import 'package:frontend_picknih/services/package_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';
import 'admin_widgets.dart';

class InventoryScreen extends StatefulWidget {
  final VoidCallback onAddItem;
  final ValueChanged<ItemModel> onEditItem;
  final VoidCallback onAddPackage;
  final ValueChanged<PackageModel> onEditPackage;

  const InventoryScreen({
    super.key,
    required this.onAddItem,
    required this.onEditItem,
    required this.onAddPackage,
    required this.onEditPackage,
  });

  @override
  State<InventoryScreen> createState() => InventoryScreenState();
}

class InventoryScreenState extends State<InventoryScreen> {
  static const Color _forestGreen = Color(0xFF284231);
  static const Color _statStripBg = Color(0xFFF6F2E9);
  static const Color _cardBorder = Color(0xFFE3DEC8);
  static const Color _creamBg = Color(0xFFFAF7F0);

  bool _isLoading = true;
  String? _error;
  List<ItemModel> _items = [];
  bool _isLoadingPackages = false;
  String? _packageError;
  List<PackageModel> _packages = [];
  int _selectedTab = 0; // 0: Alat Satuan, 1: Paket Piknik

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await ApiService.get('/items');
      if (!mounted) return;
      setState(() {
        _items = (response['data'] as List<dynamic>)
            .map((item) => ItemModel.fromJson(item as Map<String, dynamic>))
            .toList();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> reloadPackages() async {
    setState(() {
      _isLoadingPackages = true;
      _packageError = null;
    });
    try {
      final packages = await PackageService.getPackages();
      if (!mounted) return;
      setState(() {
        _packages = packages;
        _isLoadingPackages = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _packageError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingPackages = false;
      });
    }
  }

  Future<void> _refresh() async {
    await reload();
    if (_selectedTab == 1) await reloadPackages();
  }

  Future<void> refresh() => _refresh();

  Future<void> _deleteItem(ItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus barang?'),
        content: Text('Barang "${item.name}" akan dinonaktifkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final response = await ApiService.delete(
        '/items/${item.id}',
        authenticated: true,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'] ?? 'Barang dihapus')),
      );
      await reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _deletePackage(PackageModel package) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus paket?'),
        content: Text('Paket "${package.name}" akan dinonaktifkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final response = await ApiService.delete(
        '/packages/${package.id}',
        authenticated: true,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'] ?? 'Paket dihapus')),
      );
      await reloadPackages();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  int _availableCount(ItemModel item) => item.availableToday;
  int _reservedTodayCount(ItemModel item) => item.reservedToday;

  int get _totalActiveUnits => _items.fold(0, (sum, item) => sum + item.stock);

  int get _totalReservedToday =>
      _items.fold(0, (sum, item) => sum + _reservedTodayCount(item));

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _creamBg,
      child: RefreshIndicator(
        color: _forestGreen,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            _buildHeader(),
            const SizedBox(height: 14),
            _buildSegmentedTabs(),
            const SizedBox(height: 16),
            if (_selectedTab == 1)
              _buildPackagesTab()
            else if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: CircularProgressIndicator(color: _forestGreen),
                ),
              )
            else if (_error != null)
              Column(
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _forestGreen,
                    ),
                    onPressed: reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba lagi'),
                  ),
                ],
              )
            else if (_items.isEmpty)
              adminEmptyMessage('Belum ada barang di inventaris')
            else
              ..._items.map(_itemCard),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ringkasan stok',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D241E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$_totalActiveUnits unit total • $_totalReservedToday terbooking hari ini',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Muat ulang stok',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
          Material(
            color: _forestGreen,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _selectedTab == 0 ? widget.onAddItem : widget.onAddPackage,
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.add, color: Colors.white, size: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }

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
            child: _SegmentPill(
              label: 'Alat Satuan (${_items.length})',
              selected: _selectedTab == 0,
              activeColor: _forestGreen,
              onTap: () => setState(() => _selectedTab = 0),
            ),
          ),
          Expanded(
            child: _SegmentPill(
              label: 'Paket Piknik',
              selected: _selectedTab == 1,
              activeColor: _forestGreen,
              onTap: () {
                setState(() => _selectedTab = 1);
                if (_packages.isEmpty && !_isLoadingPackages) {
                  reloadPackages();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackagesTab() {
    if (_isLoadingPackages) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator(color: _forestGreen)),
      );
    }
    if (_packageError != null) {
      return Column(
        children: [
          Text(_packageError!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: _forestGreen),
            onPressed: reloadPackages,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      );
    }
    if (_packages.isEmpty) {
      return Column(
        children: [
          adminEmptyMessage('Belum ada paket piknik'),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: _forestGreen),
            onPressed: widget.onAddPackage,
            icon: const Icon(Icons.add),
            label: const Text('Tambah Paket'),
          ),
        ],
      );
    }
    return Column(children: _packages.map(_packageCard).toList());
  }

  Widget _packageCard(PackageModel package) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _cardBorder),
    ),
    child: Column(
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: package.image == null || package.image!.isEmpty
                  ? Container(
                      width: 58,
                      height: 58,
                      color: AppColors.surfaceContainer,
                      child: const Icon(Icons.card_giftcard_outlined),
                    )
                  : Image.network(
                      package.image!,
                      width: 58,
                      height: 58,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 58,
                        height: 58,
                        color: AppColors.surfaceContainer,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    package.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1D241E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${adminFormatCurrency(package.price)} / hari',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF5F685E),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Edit paket',
              visualDensity: VisualDensity.compact,
              onPressed: () => widget.onEditPackage(package),
              icon: const Icon(Icons.edit_outlined, size: 19),
            ),
            IconButton(
              tooltip: 'Hapus paket',
              visualDensity: VisualDensity.compact,
              onPressed: () => _deletePackage(package),
              color: AppColors.error,
              icon: const Icon(Icons.delete_outline, size: 20),
            ),
          ],
        ),
        if (package.description.isNotEmpty) ...[
          const SizedBox(height: 9),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              package.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.textGrey),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _itemCard(ItemModel item) {
    final available = _availableCount(item);
    final reserved = _reservedTodayCount(item);
    final isLowStock = available <= 3;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: item.image == null || item.image!.isEmpty
                    ? Container(
                        width: 58,
                        height: 58,
                        color: AppColors.surfaceContainer,
                        child: const Icon(Icons.image_outlined),
                      )
                    : Image.network(
                        item.image!,
                        width: 58,
                        height: 58,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 58,
                          height: 58,
                          color: AppColors.surfaceContainer,
                          child: const Icon(Icons.broken_image_outlined),
                        ),
                      ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D241E),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${adminFormatCurrency(item.pricePerDay)} / hari',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF5F685E),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit barang',
                visualDensity: VisualDensity.compact,
                onPressed: () => widget.onEditItem(item),
                icon: const Icon(Icons.edit_outlined, size: 19),
              ),
              IconButton(
                tooltip: 'Hapus barang',
                visualDensity: VisualDensity.compact,
                onPressed: () => _deleteItem(item),
                color: AppColors.error,
                icon: const Icon(Icons.delete_outline, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
            decoration: BoxDecoration(
              color: _statStripBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _StatCell(count: item.stock, label: 'Total'),
                ),
                Container(width: 1, height: 30, color: _cardBorder),
                Expanded(
                  child: _StatCell(
                    count: available,
                    label: 'Siap hari ini',
                    countColor: isLowStock ? AppColors.tertiary : _forestGreen,
                  ),
                ),
                Container(width: 1, height: 30, color: _cardBorder),
                Expanded(
                  child: _StatCell(count: reserved, label: 'Terbooking'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _SegmentPill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : const Color(0xFF3E473F),
          ),
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final int count;
  final String label;
  final Color countColor;

  const _StatCell({
    required this.count,
    required this.label,
    this.countColor = const Color(0xFF1D241E),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: countColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 9, color: Color(0xFF5A635A)),
        ),
      ],
    );
  }
}

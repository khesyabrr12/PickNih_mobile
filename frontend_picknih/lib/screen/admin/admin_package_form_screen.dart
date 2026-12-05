import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:frontend_picknih/models/item_model.dart';
import 'package:frontend_picknih/models/package_model.dart';
import 'package:frontend_picknih/services/api_service.dart';
import 'package:frontend_picknih/services/item_service.dart';
import 'package:frontend_picknih/services/package_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';
import 'package:image_picker/image_picker.dart';

class AdminPackageFormScreen extends StatefulWidget {
  final PackageModel? package;

  const AdminPackageFormScreen({super.key, this.package});

  @override
  State<AdminPackageFormScreen> createState() => _AdminPackageFormScreenState();
}

class _AdminPackageFormScreenState extends State<AdminPackageFormScreen> {
  static const _forestGreen = Color(0xFF284231);
  static const _maxImageBytes = 2 * 1024 * 1024;
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final List<_PackageItemSelection> _selections = [];

  List<ItemModel> _items = [];
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadFormData();
  }

  Future<void> _loadFormData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      _items = await ItemService.getItems();
      final package = widget.package == null
          ? null
          : await PackageService.getPackageById(widget.package!.id);
      if (!mounted) return;
      _nameController.text = package?.name ?? '';
      _descriptionController.text = package?.description ?? '';
      _priceController.text = package?.price.toStringAsFixed(0) ?? '';
      for (final item in package?.items ?? const <Map<String, dynamic>>[]) {
        _selections.add(
          _PackageItemSelection(
            itemId: int.tryParse(item['item_id']?.toString() ?? ''),
            quantityController: TextEditingController(
              text: item['quantity']?.toString() ?? '1',
            ),
          ),
        );
      }
      if (_selections.isEmpty) _addSelection();
      setState(() => _isLoading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _addSelection() {
    setState(
      () => _selections.add(
        _PackageItemSelection(quantityController: TextEditingController()),
      ),
    );
  }

  void _removeSelection(int index) {
    setState(() {
      _selections.removeAt(index).quantityController.dispose();
      if (_selections.isEmpty) _addSelection();
    });
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 82,
      );
      if (image == null) return;
      final extension = image.name.split('.').last.toLowerCase();
      if (!['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
        _showMessage('Pilih gambar JPG, PNG, atau WEBP');
        return;
      }
      final bytes = await image.readAsBytes();
      if (bytes.length > _maxImageBytes) {
        _showMessage('Ukuran foto maksimal 2 MB');
        return;
      }
      if (!mounted) return;
      setState(() {
        _selectedImage = image;
        _selectedImageBytes = bytes;
      });
    } catch (error) {
      _showMessage('Foto tidak dapat dipilih: $error');
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_items.isEmpty) {
      _showMessage('Tambahkan barang ke inventaris terlebih dahulu');
      return;
    }
    final items = <Map<String, int>>[];
    for (final selection in _selections) {
      final itemId = selection.itemId;
      final quantity = int.tryParse(selection.quantityController.text.trim());
      if (itemId == null || quantity == null || quantity < 1) {
        _showMessage('Pilih barang dan masukkan jumlah minimal 1');
        return;
      }
      items.add({'item_id': itemId, 'quantity': quantity});
    }

    setState(() => _isSaving = true);
    final body = <String, dynamic>{
      'name': _nameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'price': double.parse(_priceController.text.trim()),
      'items': items,
    };
    try {
      final package = widget.package;
      final imageBytes = _selectedImageBytes;
      final image = _selectedImage;
      if (imageBytes != null && image != null) {
        final extension = image.name.split('.').last.toLowerCase();
        final subtype = extension == 'jpg' ? 'jpeg' : extension;
        await ApiService.uploadImage(
          package == null ? '/packages' : '/packages/${package.id}',
          body,
          bytes: imageBytes,
          filename: image.name,
          mimeType: 'image/$subtype',
          method: package == null ? 'POST' : 'PUT',
        );
      } else if (package == null) {
        await ApiService.post('/packages', body, authenticated: true);
      } else {
        await ApiService.put(
          '/packages/${package.id}',
          body,
          authenticated: true,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    for (final selection in _selections) {
      selection.quantityController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.package != null;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(editing ? 'Edit Paket Piknik' : 'Tambah Paket Piknik'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _loadFormData,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                children: [
                  _imagePickerWidget(),
                  const SizedBox(height: 18),
                  _label('Nama Paket'),
                  TextFormField(
                    controller: _nameController,
                    decoration: _decoration('Nama Paket '),
                    validator: (value) =>
                        value == null || value.trim().length < 2
                        ? 'Nama minimal 2 karakter'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  _label('Harga / Hari (Rp)'),
                  TextFormField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: _decoration('Rp...'),
                    validator: (value) {
                      final price = double.tryParse(value ?? '');
                      return price == null || price <= 0
                          ? 'Masukkan harga valid'
                          : null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _label('Deskripsi'),
                  TextFormField(
                    controller: _descriptionController,
                    minLines: 2,
                    maxLines: 4,
                    decoration: _decoration('Deskripsi paket (opsional)'),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Isi Paket',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _items.isEmpty ? null : _addSelection,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Tambah Barang'),
                      ),
                    ],
                  ),
                  if (_items.isEmpty)
                    const Text(
                      'Belum ada barang di inventaris.',
                      style: TextStyle(color: AppColors.textGrey),
                    )
                  else
                    for (var index = 0; index < _selections.length; index++)
                      _itemSelection(index),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: _isSaving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: _forestGreen,
                        foregroundColor: Colors.white,
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(editing ? 'Simpan Perubahan' : 'Simpan Paket'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _itemSelection(int index) {
    final selection = _selections[index];
    final validItemIds = _items.map((item) => item.id).toSet();
    final itemId = validItemIds.contains(selection.itemId)
        ? selection.itemId
        : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: DropdownButtonFormField<int>(
              initialValue: itemId,
              isExpanded: true,
              decoration: _decoration('Pilih barang'),
              items: _items
                  .map(
                    (item) => DropdownMenuItem(
                      value: item.id,
                      child: Text(item.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => selection.itemId = value),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextFormField(
              controller: selection.quantityController,
              keyboardType: TextInputType.number,
              decoration: _decoration('Jumlah'),
            ),
          ),
          IconButton(
            tooltip: 'Hapus barang',
            onPressed: _selections.length > 1
                ? () => _removeSelection(index)
                : null,
            icon: const Icon(Icons.remove_circle_outline),
            color: AppColors.error,
          ),
        ],
      ),
    );
  }

  Widget _imagePickerWidget() {
    final imageBytes = _selectedImageBytes;
    final currentImage = widget.package?.image;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Foto Paket'),
        InkWell(
          onTap: _pickImage,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: 174,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFD8D5C9)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (imageBytes != null)
                  Image.memory(imageBytes, fit: BoxFit.cover)
                else if (currentImage != null && currentImage.isNotEmpty)
                  Image.network(
                    currentImage,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _photoPlaceholder(),
                  )
                else
                  _photoPlaceholder(),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 17,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'Pilih Foto',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'JPG, PNG, atau WEBP • Maksimal 2 MB',
          style: TextStyle(fontSize: 10, color: AppColors.textGrey),
        ),
      ],
    );
  }

  Widget _photoPlaceholder() => Container(
    color: const Color(0xFFF4F1E8),
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.card_giftcard_outlined, size: 34, color: AppColors.primary),
        SizedBox(height: 8),
        Text(
          'Unggah foto paket',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE2DECF)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE2DECF)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.3),
    ),
  );
}

class _PackageItemSelection {
  int? itemId;
  final TextEditingController quantityController;

  _PackageItemSelection({this.itemId, required this.quantityController});
}

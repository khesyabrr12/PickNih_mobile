import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:frontend_picknih/models/item_model.dart';
import 'package:frontend_picknih/services/api_service.dart';
import 'package:frontend_picknih/theme/app_colors.dart';
import 'package:image_picker/image_picker.dart';

class AdminItemFormScreen extends StatefulWidget {
  final ItemModel? item;

  const AdminItemFormScreen({super.key, this.item});

  @override
  State<AdminItemFormScreen> createState() => _AdminItemFormScreenState();
}

class _AdminItemFormScreenState extends State<AdminItemFormScreen> {
  static const _maxImageBytes = 2 * 1024 * 1024;
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _descriptionController;
  List<Map<String, dynamic>> _categories = [];
  int? _categoryId;
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item?.name ?? '');
    _priceController = TextEditingController(
      text: item?.pricePerDay.toStringAsFixed(0) ?? '',
    );
    _stockController = TextEditingController(
      text: item?.stock.toString() ?? '',
    );
    _descriptionController = TextEditingController(
      text: item?.description ?? '',
    );
    _categoryId = item?.categoryId;
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final response = await ApiService.get('/categories');
      final categories = (response['data'] as List<dynamic>)
          .map((value) => Map<String, dynamic>.from(value as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        if (_categoryId == null && categories.isNotEmpty) {
          _categoryId = int.tryParse(categories.first['id'].toString());
        }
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
    if (_categoryId == null) {
      _showMessage('Pilih kategori barang');
      return;
    }
    if (widget.item == null && _selectedImageBytes == null) {
      _showMessage('Foto barang wajib ditambahkan');
      return;
    }

    setState(() => _isSaving = true);
    final body = {
      'category_id': _categoryId,
      'name': _nameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'price_per_day': double.parse(_priceController.text.trim()),
      'stock': int.parse(_stockController.text.trim()),
    };
    try {
      final imageBytes = _selectedImageBytes;
      final image = _selectedImage;
      if (imageBytes != null && image != null) {
        final extension = image.name.split('.').last.toLowerCase();
        final subtype = extension == 'jpg' ? 'jpeg' : extension;
        await ApiService.uploadImage(
          widget.item == null ? '/items' : '/items/${widget.item!.id}',
          body,
          bytes: imageBytes,
          filename: image.name,
          mimeType: 'image/$subtype',
          method: widget.item == null ? 'POST' : 'PUT',
        );
      } else if (widget.item != null) {
        await ApiService.put(
          '/items/${widget.item!.id}',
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
    _priceController.dispose();
    _stockController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(editing ? 'Edit Barang Sewa' : 'Tambah Barang Sewa'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            )
          : _categories.isEmpty
          ? const Center(child: Text('Tambahkan kategori terlebih dahulu'))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                children: [
                  _photoPicker(),
                  const SizedBox(height: 18),
                  _label('Nama Barang / Alat'),
                  TextFormField(
                    controller: _nameController,
                    decoration: _decoration('Nama barang'),
                    validator: (value) =>
                        value == null || value.trim().length < 2
                        ? 'Nama minimal 2 karakter'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  _label('Kategori Sewa'),
                  DropdownButtonFormField<int>(
                    initialValue: _categoryId,
                    decoration: _decoration('Pilih kategori'),
                    items: _categories.map((category) {
                      final id = int.parse(category['id'].toString());
                      return DropdownMenuItem(
                        value: id,
                        child: Text(category['name'].toString()),
                      );
                    }).toList(),
                    onChanged: (value) => setState(() => _categoryId = value),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Tarif / Hari (Rp)'),
                            TextFormField(
                              controller: _priceController,
                              keyboardType: TextInputType.number,
                              decoration: _decoration('Rp...'),
                              validator: (value) {
                                final price = double.tryParse(value ?? '');
                                return price == null || price <= 0
                                    ? 'Masukkan tarif valid'
                                    : null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Jumlah Stok'),
                            TextFormField(
                              controller: _stockController,
                              keyboardType: TextInputType.number,
                              decoration: _decoration('...'),
                              validator: (value) {
                                final stock = int.tryParse(value ?? '');
                                return stock == null || stock < 0
                                    ? 'Masukkan stok valid'
                                    : null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _label('Deskripsi & Ketentuan Sewa'),
                  TextFormField(
                    controller: _descriptionController,
                    minLines: 3,
                    maxLines: 5,
                    decoration: _decoration('Deskripsi barang (opsional)'),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: _isSaving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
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
                          : Text(
                              editing
                                  ? 'Simpan Perubahan'
                                  : 'Simpan Barang Baru',
                            ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _photoPicker() {
    final imageBytes = _selectedImageBytes;
    final currentImage = widget.item?.image;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Gambar Barang'),
        InkWell(
          onTap: _pickImage,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: 174,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFD8D5C9),
                style: BorderStyle.solid,
              ),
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          imageBytes != null || currentImage != null
                              ? Icons.edit_outlined
                              : Icons.add_photo_alternate_outlined,
                          size: 17,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          imageBytes != null || currentImage != null
                              ? 'Ganti Foto Barang'
                              : 'Pilih Foto Barang',
                          style: const TextStyle(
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
        Icon(
          Icons.add_photo_alternate_outlined,
          size: 34,
          color: AppColors.primary,
        ),
        SizedBox(height: 8),
        Text(
          'Unggah foto barang',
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

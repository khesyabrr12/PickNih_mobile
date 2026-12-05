import 'package:flutter/material.dart';

class RentalCartEntry {
  final int id;
  final bool isPackage;
  final String name;
  final double pricePerDay;
  final String? image;
  int maxQuantity;
  int quantity;
  bool isSelected;

  RentalCartEntry({
    required this.id,
    required this.isPackage,
    required this.name,
    required this.pricePerDay,
    required this.image,
    required this.quantity,
    required this.maxQuantity,
    this.isSelected = true,
  });

  double get subtotal => pricePerDay * quantity;
}

class RentalCartService extends ChangeNotifier {
  RentalCartService._();

  static final RentalCartService instance = RentalCartService._();

  final List<RentalCartEntry> _entries = [];
  DateTime rentalStart = DateUtils.dateOnly(
    DateTime.now(),
  ).add(const Duration(days: 1));
  DateTime rentalEnd = DateUtils.dateOnly(
    DateTime.now(),
  ).add(const Duration(days: 2));

  List<RentalCartEntry> get entries => List.unmodifiable(_entries);
  List<RentalCartEntry> get selectedEntries =>
      List.unmodifiable(_entries.where((entry) => entry.isSelected));
  int get itemCount =>
      _entries.fold(0, (total, entry) => total + entry.quantity);
  int get selectedItemCount =>
      selectedEntries.fold(0, (total, entry) => total + entry.quantity);
  bool get allSelected =>
      _entries.isNotEmpty && _entries.every((entry) => entry.isSelected);
  int get durationDays => rentalEnd.difference(rentalStart).inDays + 1;
  double get subtotal =>
      _entries.fold(0, (total, entry) => total + entry.subtotal * durationDays);
  double get selectedSubtotal => selectedEntries.fold(
    0,
    (total, entry) => total + entry.subtotal * durationDays,
  );

  void add({
    required int id,
    required bool isPackage,
    required String name,
    required double pricePerDay,
    required String? image,
    required int quantity,
    required int maxQuantity,
    required DateTime start,
    required DateTime end,
  }) {
    if (_entries.isEmpty) {
      setRentalDates(start, end, notify: false);
    }

    final existingIndex = _entries.indexWhere(
      (entry) => entry.id == id && entry.isPackage == isPackage,
    );
    if (existingIndex >= 0) {
      final existing = _entries[existingIndex];
      existing.maxQuantity = maxQuantity;
      existing.quantity = (existing.quantity + quantity)
          .clamp(1, existing.maxQuantity)
          .toInt();
      existing.isSelected = true;
    } else {
      _entries.add(
        RentalCartEntry(
          id: id,
          isPackage: isPackage,
          name: name,
          pricePerDay: pricePerDay,
          image: image,
          quantity: quantity.clamp(1, maxQuantity).toInt(),
          maxQuantity: maxQuantity,
        ),
      );
    }
    notifyListeners();
  }

  void updateQuantity(RentalCartEntry entry, int quantity) {
    entry.quantity = quantity.clamp(1, entry.maxQuantity).toInt();
    notifyListeners();
  }

  void remove(RentalCartEntry entry) {
    _entries.remove(entry);
    notifyListeners();
  }

  void setSelected(RentalCartEntry entry, bool selected) {
    entry.isSelected = selected;
    notifyListeners();
  }

  void toggleSelectAll() {
    final select = !allSelected;
    for (final entry in _entries) {
      entry.isSelected = select;
    }
    notifyListeners();
  }

  void removeSelected() {
    _entries.removeWhere((entry) => entry.isSelected);
    notifyListeners();
  }

  void setRentalDates(DateTime start, DateTime end, {bool notify = true}) {
    rentalStart = DateUtils.dateOnly(start);
    rentalEnd = DateUtils.dateOnly(end.isBefore(start) ? start : end);
    if (notify) notifyListeners();
  }

  void updateAvailability(Map<String, int> availableByEntry) {
    for (final entry in _entries) {
      entry.maxQuantity =
          availableByEntry['${entry.isPackage ? 'package' : 'item'}:${entry.id}'] ??
          0;
    }
    notifyListeners();
  }

  void clear() {
    _entries.clear();
    notifyListeners();
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_picknih/services/rental_cart_service.dart';

void main() {
  final cart = RentalCartService.instance;

  tearDown(() => cart.clear());

  test('combines duplicate products and caps quantity at available stock', () {
    final start = DateTime(2026, 11, 29);
    final end = DateTime(2026, 11, 30);

    cart.add(
      id: 8,
      isPackage: false,
      name: 'Lampu Lentera',
      pricePerDay: 10000,
      image: null,
      quantity: 2,
      maxQuantity: 3,
      start: start,
      end: end,
    );
    cart.add(
      id: 8,
      isPackage: false,
      name: 'Lampu Lentera',
      pricePerDay: 10000,
      image: null,
      quantity: 2,
      maxQuantity: 3,
      start: start,
      end: end,
    );

    expect(cart.entries, hasLength(1));
    expect(cart.entries.single.quantity, 3);
    expect(cart.itemCount, 3);
    expect(cart.durationDays, 2);
    expect(cart.subtotal, 60000);
  });

  test(
    'only selected entries contribute to checkout and are removed after payment',
    () {
      final start = DateTime(2026, 11, 29);
      final end = DateTime(2026, 11, 30);
      cart.add(
        id: 8,
        isPackage: false,
        name: 'Lampu Lentera',
        pricePerDay: 10000,
        image: null,
        quantity: 1,
        maxQuantity: 3,
        start: start,
        end: end,
      );
      cart.add(
        id: 2,
        isPackage: true,
        name: 'Paket Piknik',
        pricePerDay: 50000,
        image: null,
        quantity: 1,
        maxQuantity: 99,
        start: start,
        end: end,
      );

      cart.setSelected(cart.entries.first, false);

      expect(cart.selectedEntries, hasLength(1));
      expect(cart.selectedEntries.single.name, 'Paket Piknik');
      expect(cart.selectedSubtotal, 100000);
      cart.removeSelected();

      expect(cart.entries, hasLength(1));
      expect(cart.entries.single.name, 'Lampu Lentera');
      expect(cart.entries.single.isSelected, isFalse);
    },
  );

  test('availability updates expose cart quantities that exceed stock', () {
    cart.add(
      id: 8,
      isPackage: false,
      name: 'Lampu Lentera',
      pricePerDay: 10000,
      image: null,
      quantity: 2,
      maxQuantity: 3,
      start: DateTime(2026, 11, 29),
      end: DateTime(2026, 11, 30),
    );

    cart.updateAvailability({'item:8': 1});

    expect(cart.entries.single.maxQuantity, 1);
    expect(cart.entries.single.quantity, 2);
  });
}

class ItemModel {
  final int id;
  final int? categoryId;
  final String name;
  final String description;
  final double pricePerDay;
  final int stock;
  final int availableToday;
  final int reservedToday;
  final String? image;
  final String? categoryName;

  ItemModel({
    required this.id,
    this.categoryId,
    required this.name,
    required this.description,
    required this.pricePerDay,
    required this.stock,
    int? availableToday,
    this.reservedToday = 0,
    this.image,
    this.categoryName,
  }) : availableToday = availableToday ?? stock;

  factory ItemModel.fromJson(Map<String, dynamic> json) {
    return ItemModel(
      id: int.parse(json['id'].toString()),
      categoryId: json['category_id'] == null
          ? null
          : int.parse(json['category_id'].toString()),
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      pricePerDay: double.parse((json['price_per_day'] ?? 0).toString()),
      stock: int.parse((json['stock'] ?? 0).toString()),
      availableToday: int.tryParse(
        (json['available_for_range'] ?? json['available_today'])?.toString() ??
            '',
      ),
      reservedToday:
          int.tryParse(json['reserved_today']?.toString() ?? '') ?? 0,
      image: json['image'],
      categoryName: json['category_name'],
    );
  }
}

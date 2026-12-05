class PackageModel {
  final int id;
  final String name;
  final String description;
  final double price;
  final int? availableQuantity;
  final String? image;
  final List<Map<String, dynamic>> items;

  const PackageModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.availableQuantity,
    this.image,
    this.items = const [],
  });

  factory PackageModel.fromJson(Map<String, dynamic> json) => PackageModel(
    id: int.parse(json['id'].toString()),
    name: json['name']?.toString() ?? '',
    description: json['description']?.toString() ?? '',
    price: double.parse((json['price'] ?? 0).toString()),
    availableQuantity: int.tryParse(
      json['available_quantity']?.toString() ?? '',
    ),
    image: json['image']?.toString(),
    items: (json['items'] as List<dynamic>? ?? [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList(),
  );
}

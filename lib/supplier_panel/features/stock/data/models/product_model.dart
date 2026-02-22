/// Product data model
class ProductModel {
  final String id;
  final String name;
  final int stock;
  final bool isAvailable;

  const ProductModel({
    required this.id,
    required this.name,
    required this.stock,
    required this.isAvailable,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'stock': stock,
        'isAvailable': isAvailable,
      };
}


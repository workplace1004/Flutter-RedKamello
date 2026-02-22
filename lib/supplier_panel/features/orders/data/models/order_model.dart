/// Order data model
class OrderModel {
  final String id;
  final String status;
  final double total;
  final DateTime createdAt;

  const OrderModel({
    required this.id,
    required this.status,
    required this.total,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'status': status,
        'total': total,
        'createdAt': createdAt.toIso8601String(),
      };
}


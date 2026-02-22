import '../models/order_model.dart';

/// Order repository interface
abstract class OrderRepository {
  Future<List<OrderModel>> getOrders();
  Future<OrderModel> getOrderById(String id);
  Future<void> updateOrderStatus(String id, String status);
}


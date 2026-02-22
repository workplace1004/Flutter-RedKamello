import '../models/product_model.dart';

/// Stock repository interface
abstract class StockRepository {
  Future<List<ProductModel>> getProducts();
  Future<void> updateStock(String productId, int quantity);
  Future<void> updateAvailability(String productId, bool isAvailable);
}


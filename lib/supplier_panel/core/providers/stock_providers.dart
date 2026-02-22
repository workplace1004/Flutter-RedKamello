import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/stock_repository.dart';
import '../models/provider_product_model.dart';

/// Provider for StockRepository instance
final stockRepositoryProvider = Provider<StockRepository>((ref) {
  return StockRepository();
});

/// Provider for products stream
final productsProvider = StreamProvider.family<List<ProviderProduct>, String>(
  (ref, providerId) {
    final repository = ref.watch(stockRepositoryProvider);
    return repository.watchProducts(providerId);
  },
);


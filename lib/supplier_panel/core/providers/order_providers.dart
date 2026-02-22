import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/order_repository.dart';
import '../models/order_model.dart';

/// Provider for OrderRepository instance
final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepository();
});

/// Provider for active orders stream
/// 
/// Requires providerId to be provided
final activeOrdersProvider = StreamProvider.family<List<Order>, String>(
  (ref, providerId) {
    final repository = ref.watch(orderRepositoryProvider);
    return repository.watchActiveOrders(providerId);
  },
);


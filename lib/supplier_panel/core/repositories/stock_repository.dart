import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/provider_product_model.dart';
import '../utils/logger.dart';

/// Repository for managing stock
class StockRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Watch products for a provider
  Stream<List<ProviderProduct>> watchProducts(String providerId) {
    try {
      Logger.info('Watching products for provider: $providerId');

      return _firestore
          .collection('provider_products')
          .where('providerId', isEqualTo: providerId)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) => ProviderProduct.fromFirestore(doc))
            .toList();
      });
    } catch (e, stackTrace) {
      Logger.error('Error watching products', e, stackTrace);
      return Stream.value([]);
    }
  }

  /// Increment stock
  Future<void> incrementStock(String productId) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final productRef =
            _firestore.collection('provider_products').doc(productId);
        final productDoc = await transaction.get(productRef);

        if (!productDoc.exists) {
          throw Exception('Product not found');
        }

        final currentStock = (productDoc.data()!['stock'] ?? 0) as int;
        final newStock = currentStock + 1;

        transaction.update(productRef, {
          'stock': newStock,
          'isAvailable': true, // Auto-enable when stock > 0
          'updatedAt': FieldValue.serverTimestamp(),
        });

        Logger.info('Stock incremented: $productId -> $newStock');
      });
    } catch (e, stackTrace) {
      Logger.error('Error incrementing stock', e, stackTrace);
      rethrow;
    }
  }

  /// Decrement stock
  Future<void> decrementStock(String productId) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final productRef =
            _firestore.collection('provider_products').doc(productId);
        final productDoc = await transaction.get(productRef);

        if (!productDoc.exists) {
          throw Exception('Product not found');
        }

        final currentStock = (productDoc.data()!['stock'] ?? 0) as int;

        if (currentStock <= 0) {
          throw Exception('Stock cannot be negative');
        }

        final newStock = currentStock - 1;

        transaction.update(productRef, {
          'stock': newStock,
          'isAvailable': newStock > 0, // Auto-disable if stock becomes 0
          'updatedAt': FieldValue.serverTimestamp(),
        });

        Logger.info('Stock decremented: $productId -> $newStock');
      });
    } catch (e, stackTrace) {
      Logger.error('Error decrementing stock', e, stackTrace);
      rethrow;
    }
  }

  /// Toggle product availability
  Future<void> toggleAvailability(String productId, bool value) async {
    try {
      await _firestore.collection('provider_products').doc(productId).update({
        'isAvailable': value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      Logger.info('Availability toggled: $productId -> $value');
    } catch (e, stackTrace) {
      Logger.error('Error toggling availability', e, stackTrace);
      rethrow;
    }
  }
}


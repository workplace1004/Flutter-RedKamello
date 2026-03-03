import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/provider_product_model.dart';
import '../utils/logger.dart';

/// Repository for managing stock
class StockRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Watch products for a provider (from main products collection by providerId)
  Stream<List<ProviderProduct>> watchProducts(String providerId) {
    try {
      Logger.info('Watching products for provider: $providerId');

      return _firestore
          .collection('products')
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
  /// 
  /// Security: Verifies product belongs to the specified provider
  Future<void> incrementStock(String productId, String providerId) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final productRef =
            _firestore.collection('products').doc(productId);
        final productDoc = await transaction.get(productRef);

        if (!productDoc.exists) {
          throw Exception('Product not found');
        }

        final productData = productDoc.data()!;
        
        // Security check: verify product belongs to this provider
        if (productData['providerId'] != providerId) {
          throw Exception('Unauthorized: Product does not belong to this provider');
        }

        final currentStock = (productData['stock'] ?? 0) as int;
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
  /// 
  /// Security: Verifies product belongs to the specified provider
  Future<void> decrementStock(String productId, String providerId) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final productRef =
            _firestore.collection('products').doc(productId);
        final productDoc = await transaction.get(productRef);

        if (!productDoc.exists) {
          throw Exception('Product not found');
        }

        final productData = productDoc.data()!;
        
        // Security check: verify product belongs to this provider
        if (productData['providerId'] != providerId) {
          throw Exception('Unauthorized: Product does not belong to this provider');
        }

        final currentStock = (productData['stock'] ?? 0) as int;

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
  /// 
  /// Security: Verifies product belongs to the specified provider
  Future<void> toggleAvailability(String productId, bool value, String providerId) async {
    try {
      // First verify product belongs to provider
      final productDoc = await _firestore
          .collection('products')
          .doc(productId)
          .get();
      
      if (!productDoc.exists) {
        throw Exception('Product not found');
      }
      
      final productData = productDoc.data()!;
      if (productData['providerId'] != providerId) {
        throw Exception('Unauthorized: Product does not belong to this provider');
      }
      
      await _firestore.collection('products').doc(productId).update({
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


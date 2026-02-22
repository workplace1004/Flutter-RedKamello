import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Repository for managing provider data
class ProviderRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Toggle store open/close status
  Future<void> toggleStoreStatus(String providerId, bool isOpen) async {
    try {
      await _firestore.collection('providers').doc(providerId).update({
        'isOpen': isOpen,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      Logger.info('Store status updated: $providerId -> $isOpen');
    } catch (e, stackTrace) {
      Logger.error('Error toggling store status', e, stackTrace);
      rethrow;
    }
  }

  /// Get provider data
  Future<Map<String, dynamic>?> getProvider(String providerId) async {
    try {
      final doc = await _firestore.collection('providers').doc(providerId).get();
      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e, stackTrace) {
      Logger.error('Error getting provider', e, stackTrace);
      return null;
    }
  }
}


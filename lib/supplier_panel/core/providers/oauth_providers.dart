import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/oauth_service.dart';
import 'auth_providers.dart';

/// Provides the [OAuthService] instance (Tiendanube OAuth + Firestore listener).
final oauthServiceProvider = Provider<OAuthService>((ref) {
  return OAuthService();
});

/// Stream of store connection state for the current user.
///
/// Listens to Firestore document [stores/{userId}] where [userId] is the
/// current Firebase Auth UID, or the provider ID when using mock auth (e.g.
/// main app supplier flow). When the Cloud Function sets [isConnected: true]
/// after OAuth callback, this stream updates and the UI can show "Store Connected".
///
/// **Critical:** The Cloud Function MUST write to the exact same document key
/// the app uses here (e.g. [stores/{providerId}] when using mock auth). If the
/// backend uses a different key, the stream will never update. Pass [providerId]
/// via the OAuth [state] parameter so the callback can write to the correct doc.
final storeConnectionStreamProvider =
    StreamProvider.autoDispose<StoreConnectionState>((ref) {
  final authState = ref.watch(authControllerProvider);
  // Prefer Firebase UID; fall back to providerId when using GeneralAuthService
  final userId = authState.user?.uid ?? authState.providerId;

  if (userId == null || userId.isEmpty) {
    return Stream<StoreConnectionState>.value(
      const StoreConnectionState(isConnected: false),
    );
  }

  final oauthService = ref.watch(oauthServiceProvider);
  return oauthService.watchStoreConnection(userId);
});

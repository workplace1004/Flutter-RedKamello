import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:url_launcher/url_launcher.dart';

/// Tiendanube (Nuvemshop) OAuth 2.0 authorization service.
///
/// Handles only the authorization step: building the auth URL and launching
/// the external browser. Token exchange is done by the Cloud Function at
/// [redirectUri]. This service listens to Firestore for connection state.
class OAuthService {
  OAuthService({
    FirebaseFirestore? firestore,
    String? clientId,
    String? scope,
    String? redirectPath,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _clientId = clientId ?? _defaultClientId,
        _scope = scope ?? _defaultScope,
        _redirectPath = redirectPath ?? _defaultRedirectPath;

  static const String _defaultClientId = '26744';
  static const String _defaultScope =
      'read_products,read_orders,read_customers';
  static const String _defaultRedirectPath = 'oauthCallback';
  // Tiendanube expects app_id in the path: /apps/{app_id}/authorize (not ?client_id=...)
  static const String _authorizationBase =
      'https://www.tiendanube.com/apps';

  final FirebaseFirestore _firestore;
  final String _clientId;
  final String _scope;
  final String _redirectPath;

  /// Builds the Tiendanube authorization URL with proper encoding.
  ///
  /// Uses [Uri] to safely encode query parameters. [redirectUri] is the
  /// full callback URL (e.g. Cloud Function URL). If null, builds one
  /// from the default Firebase project (us-central1-{projectId}.cloudfunctions.net).
  /// [state] is optional: pass e.g. providerId so the Cloud Function can write
  /// to the correct Firestore document (stores/{state}) after the callback.
  Uri buildAuthorizationUrl({String? redirectUri, String? state}) {
    final baseRedirect = redirectUri ?? _defaultRedirectUri;
    final params = <String, String>{
      'scope': _scope,
      'response_type': 'code',
      'redirect_uri': baseRedirect,
    };
    if (state != null && state.isNotEmpty) {
      params['state'] = state;
    }
    // Official format: https://www.tiendanube.com/apps/{app_id}/authorize?...
    final endpoint = '$_authorizationBase/$_clientId/authorize';
    final uri = Uri.parse(endpoint).replace(queryParameters: params);
    return uri;
  }

  /// Default redirect URI: Cloud Function in us-central1.
  /// Uses current Firebase project ID so it works for any project.
  String get _defaultRedirectUri {
    final projectId = Firebase.apps.isNotEmpty
        ? Firebase.apps.first.options.projectId
        : null;
    if (projectId == null || projectId.isEmpty) {
      throw StateError(
        'Firebase not initialized or projectId missing. '
        'Cannot build OAuth redirect_uri.',
      );
    }
    // Raw URL; Uri.queryParameters will encode it when building the auth URL
    return 'https://us-central1-$projectId.cloudfunctions.net/$_redirectPath';
  }

  /// Starts the OAuth flow by opening the authorization URL in the external
  /// browser. Does not perform token exchange; the Cloud Function at
  /// [redirectUri] will receive the code and write to Firestore when done.
  ///
  /// [state] is forwarded to the auth URL so the backend can write to
  /// stores/{state} (e.g. pass providerId for mock-auth flows).
  ///
  /// Returns true if the URL was launched, false otherwise.
  /// Throws if URL building fails (e.g. Firebase not initialized).
  Future<bool> connectStore({String? redirectUri, String? state}) async {
    final url = buildAuthorizationUrl(redirectUri: redirectUri, state: state);
    try {
      final launched = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );
      return launched;
    } catch (_) {
      rethrow;
    }
  }

  /// Stream of the store connection state for [userId].
  ///
  /// Listens to document [stores/{userId}]. When field [isConnected] is true,
  /// the store is considered connected. Optional fields [connectedAt],
  /// [storeId], [accessTokenLastRefresh] are read when present (for debugging,
  /// token rotation, future multi-store).
  Stream<StoreConnectionState> watchStoreConnection(String userId) {
    return _firestore
        .collection('stores')
        .doc(userId)
        .snapshots()
        .map((snap) {
      if (!snap.exists || snap.data() == null) {
        return const StoreConnectionState(isConnected: false);
      }
      final data = snap.data()!;
      final isConnected = data['isConnected'] == true;
      final connectedAt = data['connectedAt'] as Timestamp?;
      final storeId = data['storeId'] as String?;
      final accessTokenLastRefresh =
          data['accessTokenLastRefresh'] as Timestamp?;
      return StoreConnectionState(
        isConnected: isConnected,
        connectedAt: connectedAt,
        storeId: storeId,
        accessTokenLastRefresh: accessTokenLastRefresh,
      );
    });
  }
}

/// Represents the current Tiendanube store connection state from Firestore.
///
/// [isConnected] is required; other fields are optional and set by the
/// Cloud Function for debugging, token rotation, and future multi-store support.
class StoreConnectionState {
  const StoreConnectionState({
    required this.isConnected,
    this.connectedAt,
    this.storeId,
    this.accessTokenLastRefresh,
  });

  final bool isConnected;

  /// When the store was connected (set by Cloud Function).
  final Timestamp? connectedAt;

  /// Tiendanube store ID (set by Cloud Function).
  final String? storeId;

  /// Last time the access token was refreshed (for token rotation UX).
  final Timestamp? accessTokenLastRefresh;
}

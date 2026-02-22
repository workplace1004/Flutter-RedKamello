import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/provider_repository.dart';

/// Provider for ProviderRepository instance
final providerRepositoryProvider = Provider<ProviderRepository>((ref) {
  return ProviderRepository();
});

/// Provider for provider data
final providerDataProvider =
    FutureProvider.family<Map<String, dynamic>?, String>(
  (ref, providerId) {
    final repository = ref.watch(providerRepositoryProvider);
    return repository.getProvider(providerId);
  },
);


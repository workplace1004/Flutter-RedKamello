import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/auth_providers.dart';
import '../../../../core/providers/oauth_providers.dart';

/// Widget that shows Tiendanube store connection status and a Connect button.
///
/// Uses a Firestore stream (via [storeConnectionStreamProvider]) to react to
/// connection state. When the user completes OAuth in the browser, the Cloud
/// Function writes to stores/{userId} and this widget updates to show
/// "Store Connected" with a green check and disabled button.
class StoreConnectionWidget extends ConsumerStatefulWidget {
  const StoreConnectionWidget({super.key});

  @override
  ConsumerState<StoreConnectionWidget> createState() =>
      _StoreConnectionWidgetState();
}

class _StoreConnectionWidgetState extends ConsumerState<StoreConnectionWidget> {
  /// Loading while we are launching the browser or waiting for callback.
  bool _isLaunching = false;

  @override
  Widget build(BuildContext context) {
    final connectionAsync = ref.watch(storeConnectionStreamProvider);

    return connectionAsync.when(
      data: (state) => _buildContent(context, isConnected: state.isConnected),
      loading: () => _buildContent(context, isConnected: false, connectionLoading: true),
      error: (err, _) => _buildContent(
        context,
        isConnected: false,
        errorMessage: err.toString(),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required bool isConnected,
    bool connectionLoading = false,
    String? errorMessage,
  }) {
    final isLoading = _isLaunching || connectionLoading;
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.storefront_rounded,
                  size: 28,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Tiendanube',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isConnected)
                  Icon(
                    Icons.check_circle_rounded,
                    color: Colors.green.shade600,
                    size: 28,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isConnected
                  ? 'Tu tienda Tiendanube está conectada.'
                  : 'Conecta tu tienda Tiendanube para sincronizar productos y pedidos.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            if (errorMessage != null && errorMessage.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: theme.colorScheme.error,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorMessage,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: (isConnected || isLoading)
                    ? null
                    : () => _onConnectPressed(context),
                icon: isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onPrimary,
                        ),
                      )
                    : Icon(
                        isConnected
                            ? Icons.check_circle_rounded
                            : Icons.link_rounded,
                        size: 20,
                      ),
                label: Text(
                  isConnected
                      ? 'Tienda conectada'
                      : 'Connect Tiendanube Store',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onConnectPressed(BuildContext context) async {
    if (_isLaunching) return;

    setState(() {
      _isLaunching = true;
    });

    try {
      final authState = ref.read(authControllerProvider);
      final storeKey =
          authState.user?.uid ?? authState.providerId;
      final oauthService = ref.read(oauthServiceProvider);
      // Pass storeKey as state so the Cloud Function writes to stores/{storeKey}
      final launched = await oauthService.connectStore(state: storeKey);

      if (!mounted) return;

      if (!launched) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudo abrir el navegador. Comprueba que tengas una app que pueda abrir enlaces.',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Completa la autorización en el navegador. La app se actualizará al conectar.',
            ),
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al iniciar conexión: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLaunching = false;
        });
      }
    }
  }
}

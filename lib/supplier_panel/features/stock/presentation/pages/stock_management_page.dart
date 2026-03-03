import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/provider_product_model.dart';
import '../../../../core/providers/auth_providers.dart';
import '../../../../core/providers/stock_providers.dart';

/// Stock management page
class StockManagementPage extends ConsumerWidget {
  const StockManagementPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final providerId = authState.providerId;

    if (providerId == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final productsAsync = ref.watch(productsProvider(providerId));

    Future<void> onRefreshProducts() async {
      ref.invalidate(productsProvider(providerId));
      await ref.read(productsProvider(providerId).future);
    }

    return Scaffold(
      body: productsAsync.when(
        data: (products) {
          final bottomPadding = 16.0 + 80.0 + MediaQuery.of(context).padding.bottom;

          if (products.isEmpty) {
            return RefreshIndicator(
              onRefresh: onRefreshProducts,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height - 200,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'No hay productos',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: onRefreshProducts,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
              itemCount: products.length,
              itemBuilder: (context, index) {
                return _ProductStockCard(product: products[index]);
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text('Error: $error'),
        ),
      ),
    );
  }
}

class _ProductStockCard extends ConsumerWidget {
  final ProviderProduct product;

  const _ProductStockCard({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.read(stockRepositoryProvider);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product name and availability
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    product.name ?? 'Producto ${product.id}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                Switch(
                  value: product.isAvailable,
                  onChanged: (value) async {
                    try {
                      final authState = ref.read(authControllerProvider);
                      final providerId = authState.providerId;
                      if (providerId == null) {
                        throw Exception('Provider ID not found');
                      }
                      await repository.toggleAvailability(product.id, value, providerId);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Stock controls
            Row(
              children: [
                // Decrement button
                IconButton(
                  onPressed: product.stock > 0
                      ? () async {
                          try {
                            final authState = ref.read(authControllerProvider);
                            final providerId = authState.providerId;
                            if (providerId == null) {
                              throw Exception('Provider ID not found');
                            }
                            await repository.decrementStock(product.id, providerId);
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            }
                          }
                        }
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                  color: product.stock > 0 ? Colors.red : Colors.grey,
                ),
                // Stock display
                Expanded(
                  child: Text(
                    'Stock: ${product.stock}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                // Increment button
                IconButton(
                  onPressed: () async {
                    try {
                      final authState = ref.read(authControllerProvider);
                      final providerId = authState.providerId;
                      if (providerId == null) {
                        throw Exception('Provider ID not found');
                      }
                      await repository.incrementStock(product.id, providerId);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.add_circle_outline),
                  color: Colors.green,
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Price
            Text(
              'Precio: \$${product.price.toStringAsFixed(0)}',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

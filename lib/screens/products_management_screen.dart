import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/product_model.dart';
import '../utils/toast_helper.dart';
import '../utils/image_upload_helper.dart';

class ProductsManagementScreen extends StatefulWidget {
  const ProductsManagementScreen({super.key});

  @override
  State<ProductsManagementScreen> createState() => ProductsManagementScreenState();
}

class ProductsManagementScreenState extends State<ProductsManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'Todas';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildRefreshableScroll({required Widget child}) {
    return RefreshIndicator(
      onRefresh: () async => setState(() {}),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar productos...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() => _searchQuery = value.toLowerCase());
                  },
                ),
                const SizedBox(height: 12),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('products')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const SizedBox.shrink();
                    }

                    final categories = <String>{'Todas'};
                    for (var doc in snapshot.data!.docs) {
                      final data = doc.data() as Map<String, dynamic>;
                      final category = data['category'] as String?;
                      if (category != null) {
                        categories.add(category);
                      }
                    }

                    return SizedBox(
                      height: 40,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        itemBuilder: (context, index) {
                          final category = categories.elementAt(index);
                          final isSelected = category == _selectedCategory;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: FilterChip(
                              label: Text(category),
                              selected: isSelected,
                              onSelected: (selected) {
                                setState(() => _selectedCategory = category);
                              },
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('products')
                  .orderBy('name')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildRefreshableScroll(
                    child: const Center(child: CircularProgressIndicator()),
                  );
                }

                if (snapshot.hasError) {
                  return _buildRefreshableScroll(
                    child: Center(
                      child: Text('Error: ${snapshot.error}'),
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return _buildRefreshableScroll(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text(
                            'No hay productos registrados',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final products = snapshot.data!.docs
                    .map((doc) => Producto.desdeFirestore(doc))
                    .where((product) {
                      final matchesSearch = _searchQuery.isEmpty ||
                          product.nombre.toLowerCase().contains(_searchQuery) ||
                          product.sku.toLowerCase().contains(_searchQuery);
                      final matchesCategory = _selectedCategory == 'Todas' ||
                          product.categoria == _selectedCategory;
                      return matchesSearch && matchesCategory;
                    })
                    .toList();

                if (products.isEmpty) {
                  return _buildRefreshableScroll(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.search_off, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text(
                            'No se encontraron productos',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100), // Extra bottom padding for navigation bar
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final currencyFormat = NumberFormat.currency(
                      symbol: '\$',
                      decimalDigits: 2,
                    );

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: product.urlImagen != null &&
                                product.urlImagen!.isNotEmpty &&
                                _isValidUrl(product.urlImagen!)
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl: product.urlImagen!,
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) =>
                                      const CircularProgressIndicator(),
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.image),
                                ),
                              )
                            : const Icon(Icons.image, size: 60),
                        title: Text(
                          product.nombre,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('SKU: ${product.sku}'),
                            Text('Categoría: ${product.categoria}'),
                            Text('Precio: ${currencyFormat.format(product.precio)}'),
                            Text('Stock: ${product.stock}'),
                            Row(
                              children: [
                                Chip(
                                  label: Text(
                                    product.estaActivo ? 'Activo' : 'Inactivo',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  backgroundColor: product.estaActivo
                                      ? Colors.green.shade100
                                      : Colors.red.shade100,
                                ),
                                const SizedBox(width: 8),
                                Chip(
                                  label: Text(
                                    product.estaDisponible
                                        ? 'Disponible'
                                        : 'No Disponible',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  backgroundColor: product.estaDisponible
                                      ? Colors.blue.shade100
                                      : Colors.grey.shade100,
                                ),
                              ],
                            ),
                          ],
                        ),
                        trailing: PopupMenuButton<String>(
                          itemBuilder: (context) => <PopupMenuEntry<String>>[
                            const PopupMenuItem<String>(
                              value: 'view',
                              child: Row(
                                children: [
                                  Icon(Icons.visibility, size: 20),
                                  SizedBox(width: 8),
                                  Text('Ver'),
                                ],
                              ),
                            ),
                            const PopupMenuItem<String>(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit, size: 20),
                                  SizedBox(width: 8),
                                  Text('Editar'),
                                ],
                              ),
                            ),
                            const PopupMenuDivider(),
                            PopupMenuItem<String>(
                              value: 'toggle',
                              child: Row(
                                children: [
                                  Icon(
                                    product.estaActivo
                                        ? Icons.block
                                        : Icons.check_circle,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(product.estaActivo
                                      ? 'Desactivar'
                                      : 'Activar'),
                                ],
                              ),
                            ),
                            const PopupMenuDivider(),
                            const PopupMenuItem<String>(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete, size: 20, color: Colors.red),
                                  SizedBox(width: 8),
                                  Text('Eliminar', style: TextStyle(color: Colors.red)),
                                ],
                              ),
                            ),
                          ],
                          onSelected: (value) {
                            switch (value) {
                              case 'view':
                                _showViewProductDialog(context, product);
                                break;
                              case 'edit':
                                _showEditProductDialog(context, product);
                                break;
                              case 'toggle':
                                _toggleProductStatus(product);
                                break;
                              case 'delete':
                                Future.delayed(
                                  const Duration(milliseconds: 100),
                                  () => _showDeleteProductDialog(context, product),
                                );
                                break;
                            }
                          },
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
                );
              },
            ),
          ),
        ],
      );
  }

  void showAddDialog() {
    _showAddProductDialog(context);
  }

  Future<void> _showAddProductDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final skuController = TextEditingController();
    final descriptionController = TextEditingController();
    final priceController = TextEditingController();
    final stockController = TextEditingController();
    final categoryController = TextEditingController();
    XFile? selectedImage;
    String? selectedProviderId;
    bool isAvailable = true;
    bool isActive = true;
    bool isUploading = false;

    // Get providers list (fetch all and filter/sort in memory to avoid index requirement)
    final providersSnapshot = await FirebaseFirestore.instance
        .collection('providers')
        .get();

    final providers = providersSnapshot.docs
        .where((doc) => doc.data()['isActive'] == true)
        .map((doc) => {
              'id': doc.id,
              'name': doc.data()['name'] ?? '',
            })
        .toList()
      ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Agregar Producto'),
          contentPadding: const EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 24.0),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre *',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'El nombre es requerido';
                        }
                        return null;
                      },
                    ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: skuController,
                    decoration: const InputDecoration(
                      labelText: 'SKU *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'El SKU es requerido';
                      }
                      return null;
                    },
                  ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: categoryController,
                      decoration: const InputDecoration(
                        labelText: 'Categoría *',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'La categoría es requerida';
                      }
                      return null;
                    },
                  ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: priceController,
                      decoration: const InputDecoration(
                        labelText: 'Precio *',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      ),
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'El precio es requerido';
                      }
                      final price = double.tryParse(value);
                      if (price == null || price < 0) {
                        return 'Ingrese un precio válido';
                      }
                      return null;
                    },
                  ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: stockController,
                      decoration: const InputDecoration(
                        labelText: 'Stock *',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'El stock es requerido';
                      }
                      final stock = int.tryParse(value);
                      if (stock == null || stock < 0) {
                        return 'Ingrese un stock válido';
                      }
                      return null;
                    },
                  ),
                    const SizedBox(height: 12),
                    // const Text(
                    //   'Imagen del Producto',
                    //   style: TextStyle(
                    //     fontSize: 16,
                    //     fontWeight: FontWeight.w500,
                    //   ),
                    // ),
                    // const SizedBox(height: 8),
                    // if (selectedImage != null)
                    //   Container(
                    //     height: 150,
                    //     width: double.infinity,
                    //     margin: const EdgeInsets.only(bottom: 12),
                    //     decoration: BoxDecoration(
                    //       borderRadius: BorderRadius.circular(8),
                    //       border: Border.all(color: Colors.grey.shade300),
                    //     ),
                    //     child: ClipRRect(
                    //       borderRadius: BorderRadius.circular(8),
                    //       child: Image.file(
                    //         File(selectedImage!.path),
                    //         fit: BoxFit.cover,
                    //       ),
                    //     ),
                    //   ),
                    // OutlinedButton.icon(
                    //   onPressed: () async {
                    //     final source = await ImageUploadHelper.showImageSourceDialog(context);
                    //     if (source != null) {
                    //       final image = await ImageUploadHelper.pickImage(source: source);
                    //       if (image != null) {
                    //         setDialogState(() {
                    //           selectedImage = image;
                    //         });
                    //       }
                    //     }
                    //   },
                    //   icon: const Icon(Icons.image),
                    //   label: Text(selectedImage == null
                    //       ? 'Seleccionar Imagen'
                    //       : 'Cambiar Imagen'),
                    //   style: OutlinedButton.styleFrom(
                    //     padding: const EdgeInsets.symmetric(vertical: 12),
                    //     minimumSize: const Size(double.infinity, 48),
                    //   ),
                    // ),
                    // if (selectedImage != null)
                    //   TextButton.icon(
                    //     onPressed: () {
                    //       setDialogState(() {
                    //         selectedImage = null;
                    //       });
                    //     },
                    //     icon: const Icon(Icons.delete, color: Colors.red),
                    //     label: const Text(
                    //       'Eliminar Imagen',
                    //       style: TextStyle(color: Colors.red),
                    //     ),
                    //   ),
                    const SizedBox(height: 12),
                    if (providers.isNotEmpty)
                      DropdownButtonFormField<String>(
                        value: selectedProviderId,
                        decoration: const InputDecoration(
                          labelText: 'Proveedor',
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                        ),
                        items: [
                          const DropdownMenuItem<String>(
                            value: null,
                            child: Text('Sin proveedor'),
                          ),
                          ...providers.map((provider) => DropdownMenuItem<String>(
                                value: provider['id'] as String,
                                child: Text(provider['name'] as String),
                              )),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            selectedProviderId = value;
                          });
                        },
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Checkbox(
                          value: isAvailable,
                          onChanged: (value) {
                            setDialogState(() {
                              isAvailable = value ?? true;
                            });
                          },
                        ),
                        const Text('Disponible'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Checkbox(
                          value: isActive,
                          onChanged: (value) {
                            setDialogState(() {
                              isActive = value ?? true;
                            });
                          },
                        ),
                        const Text('Activo'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: isUploading
                  ? null
                  : () async {
                      if (formKey.currentState!.validate()) {
                        setDialogState(() {
                          isUploading = true;
                        });

                        try {
                          String? imageUrl;

                          // Upload image if selected
                          if (selectedImage != null) {
                            final timestamp = DateTime.now().millisecondsSinceEpoch;
                            final fileName = 'products/${timestamp}_${selectedImage!.name}';
                            imageUrl = await ImageUploadHelper.uploadImage(
                              selectedImage!,
                              fileName,
                            );

                            if (imageUrl == null) {
                              if (context.mounted) {
                                setDialogState(() {
                                  isUploading = false;
                                });
                                WidgetsBinding.instance.addPostFrameCallback((_) {
                                  ToastHelper.showError('Error al subir la imagen');
                                });
                              }
                              return;
                            }
                          }

                          // Save product to Firestore
                          await FirebaseFirestore.instance.collection('products').add({
                            'name': nameController.text.trim(),
                            'sku': skuController.text.trim(),
                            'description': descriptionController.text.trim().isEmpty
                                ? null
                                : descriptionController.text.trim(),
                            'category': categoryController.text.trim(),
                            'price': double.parse(priceController.text),
                            'stock': int.parse(stockController.text),
                            'isAvailable': isAvailable,
                            'isActive': isActive,
                            'imageUrl': imageUrl,
                            'providerId': selectedProviderId,
                            'createdAt': FieldValue.serverTimestamp(),
                            'updatedAt': FieldValue.serverTimestamp(),
                          });

                          if (context.mounted) {
                            Navigator.of(context).pop();
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              ToastHelper.showSuccess('Producto agregado exitosamente');
                            });
                          }
                        } catch (e) {
                          if (context.mounted) {
                            setDialogState(() {
                              isUploading = false;
                            });
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              ToastHelper.showError('Error al agregar producto: $e');
                            });
                          }
                        }
                      }
                    },
              child: isUploading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
    
    // Dispose controllers after dialog is fully closed
    Future.delayed(const Duration(milliseconds: 200), () {
      try {
        nameController.dispose();
        skuController.dispose();
        descriptionController.dispose();
        priceController.dispose();
        stockController.dispose();
        categoryController.dispose();
      } catch (e) {
        // Controllers may already be disposed, ignore
      }
    });
  }

  Future<void> _showEditProductDialog(BuildContext context, Producto product) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: product.nombre);
    final skuController = TextEditingController(text: product.sku);
    final descriptionController = TextEditingController(text: product.descripcion ?? '');
    final priceController = TextEditingController(text: product.precio.toString());
    final stockController = TextEditingController(text: product.stock.toString());
    final categoryController = TextEditingController(text: product.categoria);
    String? selectedProviderId = product.idProveedor;
    bool isAvailable = product.estaDisponible;
    bool isActive = product.estaActivo;
    bool isSaving = false;

    final providersSnapshot = await FirebaseFirestore.instance
        .collection('providers')
        .get();
    final providerMap = <String, String>{};
    for (var doc in providersSnapshot.docs) {
      final data = doc.data();
      providerMap[doc.id] = data['name'] ?? doc.id;
    }
    final activeIds = providersSnapshot.docs
        .where((doc) => doc.data()['isActive'] == true)
        .map((doc) => doc.id)
        .toSet();
    final providers = providerMap.entries
        .where((e) => activeIds.contains(e.key) || e.key == product.idProveedor)
        .map((e) => {'id': e.key, 'name': e.value})
        .toList()
      ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

    if (!context.mounted) return;
    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Editar Producto'),
          contentPadding: const EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 24.0),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre *',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'El nombre es requerido';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: skuController,
                      decoration: const InputDecoration(
                        labelText: 'SKU *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'El SKU es requerido';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: categoryController,
                      decoration: const InputDecoration(
                        labelText: 'Categoría *',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'La categoría es requerida';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: priceController,
                      decoration: const InputDecoration(
                        labelText: 'Precio *',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      ),
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'El precio es requerido';
                        final price = double.tryParse(value);
                        if (price == null || price < 0) return 'Ingrese un precio válido';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: stockController,
                      decoration: const InputDecoration(
                        labelText: 'Stock *',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'El stock es requerido';
                        final stock = int.tryParse(value);
                        if (stock == null || stock < 0) return 'Ingrese un stock válido';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    if (providers.isNotEmpty)
                      DropdownButtonFormField<String>(
                        value: selectedProviderId,
                        decoration: const InputDecoration(
                          labelText: 'Proveedor',
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                        ),
                        items: [
                          const DropdownMenuItem<String>(
                            value: null,
                            child: Text('Sin proveedor'),
                          ),
                          ...providers.map((provider) => DropdownMenuItem<String>(
                                value: provider['id'] as String,
                                child: Text(provider['name'] as String),
                              )),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            selectedProviderId = value;
                          });
                        },
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Checkbox(
                          value: isAvailable,
                          onChanged: (value) {
                            setDialogState(() {
                              isAvailable = value ?? true;
                            });
                          },
                        ),
                        const Text('Disponible'),
                      ],
                    ),
                    Row(
                      children: [
                        Checkbox(
                          value: isActive,
                          onChanged: (value) {
                            setDialogState(() {
                              isActive = value ?? true;
                            });
                          },
                        ),
                        const Text('Activo'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() {
                        isSaving = true;
                      });
                      try {
                        await FirebaseFirestore.instance
                            .collection('products')
                            .doc(product.id)
                            .update({
                          'name': nameController.text.trim(),
                          'sku': skuController.text.trim(),
                          'description': descriptionController.text.trim().isEmpty
                              ? null
                              : descriptionController.text.trim(),
                          'category': categoryController.text.trim(),
                          'price': double.parse(priceController.text),
                          'stock': int.parse(stockController.text),
                          'isAvailable': isAvailable,
                          'isActive': isActive,
                          'providerId': selectedProviderId,
                          'updatedAt': FieldValue.serverTimestamp(),
                        });
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            ToastHelper.showSuccess('Producto actualizado');
                          });
                        }
                      } catch (e) {
                        if (context.mounted) {
                          setDialogState(() {
                            isSaving = false;
                          });
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            ToastHelper.showError('Error al actualizar: $e');
                          });
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    Future.delayed(const Duration(milliseconds: 200), () {
      try {
        nameController.dispose();
        skuController.dispose();
        descriptionController.dispose();
        priceController.dispose();
        stockController.dispose();
        categoryController.dispose();
      } catch (_) {}
    });
  }

  bool _isValidUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https') && uri.hasAuthority;
    } catch (e) {
      return false;
    }
  }

  Future<void> _showViewProductDialog(BuildContext context, Producto product) async {
    final currencyFormat = NumberFormat.currency(
      symbol: '\$',
      decimalDigits: 2,
    );

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Detalles del Producto'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (product.urlImagen != null &&
                  product.urlImagen!.isNotEmpty &&
                  _isValidUrl(product.urlImagen!))
                Container(
                  height: 200,
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: product.urlImagen!,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      errorWidget: (context, url, error) => const Icon(Icons.error),
                    ),
                  ),
                ),
              _buildDetailRow('Nombre', product.nombre),
              _buildDetailRow('SKU', product.sku),
              _buildDetailRow('Categoría', product.categoria),
              if (product.descripcion != null && product.descripcion!.isNotEmpty)
                _buildDetailRow('Descripción', product.descripcion!),
              _buildDetailRow('Precio', currencyFormat.format(product.precio)),
              _buildDetailRow('Stock', '${product.stock}'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Chip(
                    label: Text(
                      product.estaActivo ? 'Activo' : 'Inactivo',
                      style: const TextStyle(fontSize: 12),
                    ),
                    backgroundColor: product.estaActivo
                        ? Colors.green.shade100
                        : Colors.red.shade100,
                  ),
                  const SizedBox(width: 8),
                  Chip(
                    label: Text(
                      product.estaDisponible ? 'Disponible' : 'No Disponible',
                      style: const TextStyle(fontSize: 12),
                    ),
                    backgroundColor: product.estaDisponible
                        ? Colors.blue.shade100
                        : Colors.grey.shade100,
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showDeleteProductDialog(BuildContext context, Producto product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Producto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('¿Está seguro de que desea eliminar este producto?'),
            const SizedBox(height: 16),
            Text(
              'Producto: ${product.nombre}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('SKU: ${product.sku}'),
            const SizedBox(height: 16),
            const Text(
              'Esta acción no se puede deshacer.',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteProduct(product);
    }
  }

  Future<void> _deleteProduct(Producto product) async {
    try {
      // Delete the product document
      await FirebaseFirestore.instance
          .collection('products')
          .doc(product.id)
          .delete();

      // Optionally delete the image from Firebase Storage if it exists
      if (product.urlImagen != null && product.urlImagen!.isNotEmpty) {
        try {
          // Extract the file path from the URL
          final uri = Uri.parse(product.urlImagen!);
          final pathSegments = uri.pathSegments;
          // Find the 'products' segment and get everything after it
          final productsIndex = pathSegments.indexOf('products');
          if (productsIndex != -1 && productsIndex < pathSegments.length - 1) {
            final filePath = pathSegments.sublist(productsIndex).join('/');
            await FirebaseStorage.instance.ref().child(filePath).delete();
          }
        } catch (e) {
          // If image deletion fails, continue with product deletion
          debugPrint('Error deleting image: $e');
        }
      }

      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ToastHelper.showSuccess('Producto eliminado exitosamente');
        });
      }
    } catch (e) {
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ToastHelper.showError('Error al eliminar producto: $e');
        });
      }
    }
  }

  Future<void> _toggleProductStatus(Producto product) async {
    try {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(product.id)
          .update({
        'isActive': !product.estaActivo,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ToastHelper.showSuccess(
          product.estaActivo
              ? 'Producto desactivado'
              : 'Producto activado',
        );
      }
    } catch (e) {
      if (mounted) {
        ToastHelper.showError('Error: $e');
      }
    }
  }
}


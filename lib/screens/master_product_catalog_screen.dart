import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../utils/toast_helper.dart';
import '../utils/image_upload_helper.dart';

class MasterProductCatalogScreen extends StatefulWidget {
  const MasterProductCatalogScreen({super.key});

  @override
  State<MasterProductCatalogScreen> createState() =>
      MasterProductCatalogScreenState();
}

class MasterProductCatalogScreenState
    extends State<MasterProductCatalogScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategory;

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
                      .collection('master_products')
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
                                setState(() => _selectedCategory =
                                    selected ? category : null);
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
                  .collection('master_products')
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
                          const Icon(Icons.library_books_outlined, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text(
                            'No hay productos en el catálogo maestro',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final products = snapshot.data!.docs
                    .where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final name = (data['name'] ?? '').toString().toLowerCase();
                      final sku = (data['sku'] ?? '').toString().toLowerCase();
                      final category = data['category'] as String?;
                      
                      final matchesSearch = _searchQuery.isEmpty ||
                          name.contains(_searchQuery) ||
                          sku.contains(_searchQuery);
                      final matchesCategory = _selectedCategory == null ||
                          _selectedCategory == 'Todas' ||
                          category == _selectedCategory;
                      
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
                    final doc = products[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final productId = doc.id;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: data['imageUrl'] != null &&
                                (data['imageUrl'] as String).isNotEmpty &&
                                _isValidUrl(data['imageUrl'] as String)
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl: data['imageUrl'] as String,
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
                          data['name'] ?? '',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('SKU: ${data['sku'] ?? ''}'),
                            Text('Categoría: ${data['category'] ?? ''}'),
                            if (data['description'] != null)
                              Text('${data['description']}'),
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
                            const PopupMenuItem<String>(
                              value: 'assign',
                              child: Row(
                                children: [
                                  Icon(Icons.store, size: 20),
                                  SizedBox(width: 8),
                                  Text('Asignar a Proveedores'),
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
                                _showViewMasterProductDialog(context, productId, data);
                                break;
                              case 'edit':
                                _showEditMasterProductDialog(context, productId, data);
                                break;
                              case 'assign':
                                _showAssignProductDialog(productId, data);
                                break;
                              case 'delete':
                                _showDeleteMasterProductDialog(context, productId, data);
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
    _showAddMasterProductDialog(context);
  }

  bool _isValidUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https') && uri.hasAuthority;
    } catch (e) {
      return false;
    }
  }

  Future<void> _showAddMasterProductDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final skuController = TextEditingController();
    final descriptionController = TextEditingController();
    final categoryController = TextEditingController();
    XFile? selectedImage;
    bool isUploading = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
        title: const Text('Agregar Producto al Catálogo Maestro'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre *',
                    border: OutlineInputBorder(),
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
                  ),
                  maxLines: 3,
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
              ],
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
                          final fileName = 'master_products/${timestamp}_${selectedImage!.name}';
                          imageUrl = await ImageUploadHelper.uploadImage(
                            selectedImage!,
                            fileName,
                          );

                          if (imageUrl == null) {
                            if (context.mounted) {
                              setDialogState(() {
                                isUploading = false;
                              });
                              ToastHelper.showError('Error al subir la imagen');
                            }
                            return;
                          }
                        }

                        // Save product to Firestore
                        await FirebaseFirestore.instance
                            .collection('master_products')
                            .add({
                          'name': nameController.text.trim(),
                          'sku': skuController.text.trim(),
                          'category': categoryController.text.trim(),
                          'description': descriptionController.text.trim().isEmpty
                              ? null
                              : descriptionController.text.trim(),
                          'imageUrl': imageUrl,
                          'createdAt': FieldValue.serverTimestamp(),
                          'updatedAt': FieldValue.serverTimestamp(),
                        });

                        if (context.mounted) {
                          Navigator.of(context).pop();
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            ToastHelper.showSuccess('Producto agregado al catálogo maestro');
                          });
                        }
                      } catch (e) {
                        if (context.mounted) {
                          setDialogState(() {
                            isUploading = false;
                          });
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            ToastHelper.showError('Error: $e');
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
        categoryController.dispose();
      } catch (e) {
        // Controllers may already be disposed, ignore
      }
    });
  }

  Future<void> _showAssignProductDialog(
      String masterProductId, Map<String, dynamic> productData) async {
    // Get all active providers (fetch all and filter/sort in memory to avoid index requirement)
    final providersSnapshot = await FirebaseFirestore.instance
        .collection('providers')
        .get();

    final providers = providersSnapshot.docs
        .where((doc) => doc.data()['isActive'] == true)
        .map((doc) => {
              'id': doc.id,
              'name': doc.data()['name'] ?? '',
              'zone': doc.data()['deliveryZone'] ?? '',
            })
        .toList()
      ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

    if (providers.isEmpty) {
      if (context.mounted) {
        ToastHelper.showInfo('No hay proveedores activos disponibles');
      }
      return;
    }

    final selectedProviders = <String>{};
    String? selectedZone;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Asignar Producto a Proveedores'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Producto: ${productData['name']}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                const Text('Asignación por Zona:'),
                const SizedBox(height: 8),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('providers')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const SizedBox.shrink();
                    }

                    final zones = <String>{};
                    final data = snapshot.data;
                    if (data != null) {
                      for (var doc in data.docs) {
                        final docData = doc.data() as Map<String, dynamic>?;
                        if (docData != null && docData['isActive'] == true) {
                          final zone = docData['deliveryZone'] as String?;
                          if (zone != null && zone.isNotEmpty) {
                            zones.add(zone);
                          }
                        }
                      }
                    }

                    return DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Seleccionar Zona',
                        border: OutlineInputBorder(),
                      ),
                      value: selectedZone,
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('Seleccionar zona'),
                        ),
                        ...zones.map((zone) => DropdownMenuItem<String>(
                              value: zone,
                              child: Text(zone),
                            )),
                      ],
                      onChanged: (value) {
                        setDialogState(() {
                          selectedZone = value;
                          if (value != null) {
                            // Auto-select all providers in this zone
                            selectedProviders.clear();
                            for (var provider in providers) {
                              if (provider['zone'] == value) {
                                selectedProviders.add(provider['id'] as String);
                              }
                            }
                          }
                        });
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),
                const Text('Asignación Individual:'),
                const SizedBox(height: 8),
                ...providers.map((provider) => CheckboxListTile(
                      title: Text(provider['name'] as String),
                      subtitle: provider['zone'] != null && provider['zone'].isNotEmpty
                          ? Text('Zona: ${provider['zone']}')
                          : null,
                      value: selectedProviders.contains(provider['id']),
                      onChanged: (value) {
                        setDialogState(() {
                          if (value == true) {
                            selectedProviders.add(provider['id'] as String);
                          } else {
                            selectedProviders.remove(provider['id'] as String);
                          }
                        });
                      },
                    )),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedProviders.isEmpty) {
                  if (context.mounted) {
                    ToastHelper.showInfo('Seleccione al menos un proveedor');
                  }
                  return;
                }

                try {
                  final batch = FirebaseFirestore.instance.batch();

                  for (var providerId in selectedProviders) {
                    // Create provider_product entry
                    final providerProductRef = FirebaseFirestore.instance
                        .collection('provider_products')
                        .doc();

                    batch.set(providerProductRef, {
                      'masterProductId': masterProductId,
                      'providerId': providerId,
                      'name': productData['name'],
                      'sku': productData['sku'],
                      'category': productData['category'],
                      'description': productData['description'],
                      'imageUrl': productData['imageUrl'],
                      'price': 0.0, // Provider will set their own price
                      'stock': 0,
                      'isAvailable': true,
                      'isActive': true,
                      'createdAt': FieldValue.serverTimestamp(),
                      'updatedAt': FieldValue.serverTimestamp(),
                    });
                  }

                  await batch.commit();

                  if (context.mounted) {
                    Navigator.of(context).pop();
                    ToastHelper.showSuccess(
                        'Producto asignado a ${selectedProviders.length} proveedor(es)');
                  }
                } catch (e) {
                  if (context.mounted) {
                    ToastHelper.showError('Error: $e');
                  }
                }
              },
              child: const Text('Asignar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showViewMasterProductDialog(
      BuildContext context, String productId, Map<String, dynamic> productData) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Detalles del Producto'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (productData['imageUrl'] != null &&
                  (productData['imageUrl'] as String).isNotEmpty &&
                  _isValidUrl(productData['imageUrl'] as String))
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
                      imageUrl: productData['imageUrl'] as String,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      errorWidget: (context, url, error) => const Icon(Icons.error),
                    ),
                  ),
                ),
              _buildDetailRow('Nombre', productData['name'] ?? ''),
              _buildDetailRow('SKU', productData['sku'] ?? ''),
              _buildDetailRow('Categoría', productData['category'] ?? ''),
              if (productData['description'] != null &&
                  (productData['description'] as String).isNotEmpty)
                _buildDetailRow('Descripción', productData['description'] as String),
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

  Future<void> _showEditMasterProductDialog(
      BuildContext context, String productId, Map<String, dynamic> productData) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: productData['name'] ?? '');
    final skuController = TextEditingController(text: productData['sku'] ?? '');
    final categoryController = TextEditingController(text: productData['category'] ?? '');
    final descriptionController =
        TextEditingController(text: productData['description'] ?? '');
    XFile? selectedImage;
    bool isUploading = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Editar Producto del Catálogo Maestro'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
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
                      if (value == null || value.trim().isEmpty) {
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
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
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
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Imagen del Producto',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (productData['imageUrl'] != null &&
                      (productData['imageUrl'] as String).isNotEmpty &&
                      _isValidUrl(productData['imageUrl'] as String) &&
                      selectedImage == null)
                    Container(
                      height: 150,
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: productData['imageUrl'] as String,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          errorWidget: (context, url, error) => const Icon(Icons.error),
                        ),
                      ),
                    ),
                  if (selectedImage != null)
                    Container(
                      height: 150,
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(selectedImage!.path),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final source = await ImageUploadHelper.showImageSourceDialog(context);
                      if (source != null) {
                        final image = await ImageUploadHelper.pickImage(source: source);
                        if (image != null) {
                          setDialogState(() {
                            selectedImage = image;
                          });
                        }
                      }
                    },
                    icon: const Icon(Icons.image),
                    label: Text(selectedImage == null
                        ? 'Seleccionar Imagen'
                        : 'Cambiar Imagen'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                  if (selectedImage != null)
                    TextButton.icon(
                      onPressed: () {
                        setDialogState(() {
                          selectedImage = null;
                        });
                      },
                      icon: const Icon(Icons.delete, color: Colors.red),
                      label: const Text(
                        'Eliminar Imagen',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                ],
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
                          String? imageUrl = productData['imageUrl'] as String?;

                          // Upload new image if selected
                          if (selectedImage != null) {
                            final timestamp = DateTime.now().millisecondsSinceEpoch;
                            final fileName =
                                'master_products/${timestamp}_${selectedImage!.name}';
                            imageUrl = await ImageUploadHelper.uploadImage(
                              selectedImage!,
                              fileName,
                            );

                            if (imageUrl == null) {
                              if (context.mounted) {
                                setDialogState(() {
                                  isUploading = false;
                                });
                                ToastHelper.showError('Error al subir la imagen');
                              }
                              return;
                            }

                            // Delete old image if it exists
                            if (productData['imageUrl'] != null &&
                                (productData['imageUrl'] as String).isNotEmpty) {
                              try {
                                final uri = Uri.parse(productData['imageUrl'] as String);
                                final pathSegments = uri.pathSegments;
                                final productsIndex = pathSegments.indexOf('master_products');
                                if (productsIndex != -1 &&
                                    productsIndex < pathSegments.length - 1) {
                                  final filePath =
                                      pathSegments.sublist(productsIndex).join('/');
                                  await FirebaseStorage.instance
                                      .ref()
                                      .child(filePath)
                                      .delete();
                                }
                              } catch (e) {
                                debugPrint('Error deleting old image: $e');
                              }
                            }
                          }

                          // Update product in Firestore
                          await FirebaseFirestore.instance
                              .collection('master_products')
                              .doc(productId)
                              .update({
                            'name': nameController.text.trim(),
                            'sku': skuController.text.trim(),
                            'category': categoryController.text.trim(),
                            'description': descriptionController.text.trim().isEmpty
                                ? null
                                : descriptionController.text.trim(),
                            'imageUrl': imageUrl,
                            'updatedAt': FieldValue.serverTimestamp(),
                          });

                          if (context.mounted) {
                            Navigator.of(context).pop();
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              ToastHelper.showSuccess(
                                  'Producto actualizado exitosamente');
                            });
                          }
                        } catch (e) {
                          if (context.mounted) {
                            setDialogState(() {
                              isUploading = false;
                            });
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              ToastHelper.showError('Error: $e');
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
                  : const Text('Guardar'),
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
        categoryController.dispose();
      } catch (e) {
        // Controllers may already be disposed, ignore
      }
    });
  }

  Future<void> _showDeleteMasterProductDialog(
      BuildContext context, String productId, Map<String, dynamic> productData) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Producto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('¿Está seguro de que desea eliminar este producto del catálogo maestro?'),
            const SizedBox(height: 16),
            Text(
              'Producto: ${productData['name'] ?? ''}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('SKU: ${productData['sku'] ?? ''}'),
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
      await _deleteMasterProduct(productId, productData);
    }
  }

  Future<void> _deleteMasterProduct(
      String productId, Map<String, dynamic> productData) async {
    try {
      // Delete the product document
      await FirebaseFirestore.instance
          .collection('master_products')
          .doc(productId)
          .delete();

      // Optionally delete the image from Firebase Storage if it exists
      if (productData['imageUrl'] != null &&
          (productData['imageUrl'] as String).isNotEmpty) {
        try {
          // Extract the file path from the URL
          final uri = Uri.parse(productData['imageUrl'] as String);
          final pathSegments = uri.pathSegments;
          // Find the 'master_products' segment and get everything after it
          final productsIndex = pathSegments.indexOf('master_products');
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
}


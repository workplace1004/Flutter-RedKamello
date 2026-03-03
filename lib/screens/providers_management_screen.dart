import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/provider_model.dart';
import '../utils/toast_helper.dart';
import '../utils/image_upload_helper.dart';

class ProvidersManagementScreen extends StatefulWidget {
  const ProvidersManagementScreen({super.key});

  @override
  State<ProvidersManagementScreen> createState() => ProvidersManagementScreenState();
}

class ProvidersManagementScreenState extends State<ProvidersManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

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
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar proveedores...',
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
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('providers')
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
                          const Icon(Icons.store_outlined, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text(
                            'No hay proveedores registrados',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final providers = snapshot.data!.docs
                    .map((doc) => ModeloProveedor.desdeFirestore(doc))
                    .where((provider) =>
                        _searchQuery.isEmpty ||
                        provider.nombre.toLowerCase().contains(_searchQuery) ||
                        provider.email.toLowerCase().contains(_searchQuery))
                    .toList();

                if (providers.isEmpty) {
                  return _buildRefreshableScroll(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.search_off, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text(
                            'No se encontraron proveedores',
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
                  itemCount: providers.length,
                  itemBuilder: (context, index) {
                    final provider = providers[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage: provider.urlImagen != null &&
                                  provider.urlImagen!.isNotEmpty &&
                                  _isValidUrl(provider.urlImagen!)
                              ? CachedNetworkImageProvider(provider.urlImagen!)
                              : null,
                          child: provider.urlImagen == null ||
                                  provider.urlImagen!.isEmpty ||
                                  !_isValidUrl(provider.urlImagen!)
                              ? Text(provider.nombre[0].toUpperCase())
                              : null,
                        ),
                        title: Text(
                          provider.nombre,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(provider.email),
                            if (provider.telefono != null)
                              Text('Tel: ${provider.telefono}'),
                            if (provider.ciudad != null)
                              Text('Ciudad: ${provider.ciudad}'),
                            Row(
                              children: [
                                Chip(
                                  label: Text(
                                    provider.estaActivo ? 'Activo' : 'Inactivo',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  backgroundColor: provider.estaActivo
                                      ? Colors.green.shade100
                                      : Colors.red.shade100,
                                ),
                                const SizedBox(width: 8),
                                Chip(
                                  label: Text(
                                    provider.estaAbierto ? 'Abierto' : 'Cerrado',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  backgroundColor: provider.estaAbierto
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
                              value: 'store',
                              child: Row(
                                children: [
                                  Icon(
                                    provider.estaAbierto
                                        ? Icons.store_mall_directory
                                        : Icons.store_mall_directory_outlined,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(provider.estaAbierto
                                      ? 'Forzar Cierre'
                                      : 'Abrir Tienda'),
                                ],
                              ),
                            ),
                            PopupMenuItem<String>(
                              value: 'toggle',
                              child: Row(
                                children: [
                                  Icon(
                                    provider.estaActivo
                                        ? Icons.block
                                        : Icons.check_circle,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(provider.estaActivo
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
                                _showViewProviderDialog(context, provider);
                                break;
                              case 'edit':
                                Future.delayed(
                                  const Duration(milliseconds: 100),
                                  () => _showEditProviderDialog(context, provider),
                                );
                                break;
                              case 'store':
                                _toggleStoreOpenStatus(provider);
                                break;
                              case 'toggle':
                                _toggleProviderStatus(provider);
                                break;
                              case 'delete':
                                _showDeleteProviderDialog(context, provider);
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
    _showAddProviderDialog(context);
  }

  Future<void> _showAddProviderDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    final cityController = TextEditingController();
    final zoneController = TextEditingController();
    final commissionRateController = TextEditingController();
    XFile? selectedImage;
    bool isOpen = false;
    bool isActive = true;
    bool isUploading = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Agregar Proveedor'),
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
                    controller: emailController,
                    decoration: const InputDecoration(
                      labelText: 'Email *',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'El email es requerido';
                      }
                      if (!value.contains('@')) {
                        return 'Ingrese un email válido';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressController,
                    decoration: const InputDecoration(
                      labelText: 'Dirección',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: cityController,
                    decoration: const InputDecoration(
                      labelText: 'Ciudad',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: zoneController,
                    decoration: const InputDecoration(
                      labelText: 'Zona de Entrega',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: commissionRateController,
                    decoration: const InputDecoration(
                      labelText: 'Tasa de Comisión (%)',
                      border: OutlineInputBorder(),
                      helperText: 'Ejemplo: 15 para 15%',
                    ),
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        final rate = double.tryParse(value);
                        if (rate == null || rate < 0 || rate > 100) {
                          return 'Ingrese un porcentaje válido (0-100)';
                        }
                      }
                      return null;
                    },
                  ),
                  // const SizedBox(height: 12),
                  // const Text(
                  //   'Imagen del Proveedor',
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
                  Row(
                    children: [
                      Checkbox(
                        value: isOpen,
                        onChanged: (value) {
                          setDialogState(() {
                            isOpen = value ?? false;
                          });
                        },
                      ),
                      const Text('Tienda Abierta'),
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
                            final fileName = 'providers/${timestamp}_${selectedImage!.name}';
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

                          final providerData = {
                            'name': nameController.text.trim(),
                            'email': emailController.text.trim(),
                            'phone': phoneController.text.trim().isEmpty
                                ? null
                                : phoneController.text.trim(),
                            'address': addressController.text.trim().isEmpty
                                ? null
                                : addressController.text.trim(),
                            'city': cityController.text.trim().isEmpty
                                ? null
                                : cityController.text.trim(),
                            'deliveryZone': zoneController.text.trim().isEmpty
                                ? null
                                : zoneController.text.trim(),
                            'imageUrl': imageUrl,
                            'isOpen': isOpen,
                            'isActive': isActive,
                            'commissionRate': commissionRateController.text.trim().isEmpty
                                ? null
                                : double.parse(commissionRateController.text.trim()),
                            'createdAt': FieldValue.serverTimestamp(),
                            'updatedAt': FieldValue.serverTimestamp(),
                          };

                          // Remove null values
                          providerData.removeWhere((key, value) => value == null);

                          final providerEmail = emailController.text.trim();
                          const defaultPassword = '123123';

                          final callable = FirebaseFunctions.instance.httpsCallable('createProviderUser');
                          await callable.call({'email': providerEmail});
                          // Si el usuario ya existía, el callable devuelve created: false y seguimos igual

                          await FirebaseFirestore.instance
                              .collection('providers')
                              .add(providerData);

                          if (context.mounted) {
                            Navigator.of(context).pop();
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              ToastHelper.showSuccess('Proveedor agregado. Contraseña inicial: $defaultPassword');
                            });
                          }
                        } catch (e) {
                          if (context.mounted) {
                            setDialogState(() {
                              isUploading = false;
                            });
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              ToastHelper.showError('Error al agregar proveedor: $e');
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
    ).then((_) {
      // Dispose controllers after dialog is fully closed
      Future.delayed(const Duration(milliseconds: 200), () {
        try {
          nameController.dispose();
          emailController.dispose();
          phoneController.dispose();
          addressController.dispose();
          cityController.dispose();
          zoneController.dispose();
          commissionRateController.dispose();
        } catch (e) {
          // Controllers may already be disposed, ignore
        }
      });
    });
  }

  Future<void> _showEditProviderDialog(
      BuildContext context, ModeloProveedor provider) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: provider.nombre);
    final emailController = TextEditingController(text: provider.email);
    final phoneController = TextEditingController(text: provider.telefono ?? '');
    final addressController = TextEditingController(text: provider.direccion ?? '');
    final cityController = TextEditingController(text: provider.ciudad ?? '');
    final zoneController = TextEditingController(text: provider.zonaEntrega ?? '');
    final commissionRateController = TextEditingController(
        text: provider.tasaComision?.toString() ?? '');
    XFile? selectedImage;
    bool isOpen = provider.estaAbierto;
    bool isActive = provider.estaActivo;
    bool isUploading = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Editar Proveedor'),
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
                    controller: emailController,
                    decoration: const InputDecoration(
                      labelText: 'Email *',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'El email es requerido';
                      }
                      if (!value.contains('@')) {
                        return 'Ingrese un email válido';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressController,
                    decoration: const InputDecoration(
                      labelText: 'Dirección',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: cityController,
                    decoration: const InputDecoration(
                      labelText: 'Ciudad',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: zoneController,
                    decoration: const InputDecoration(
                      labelText: 'Zona de Entrega',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: commissionRateController,
                    decoration: const InputDecoration(
                      labelText: 'Tasa de Comisión (%)',
                      border: OutlineInputBorder(),
                      helperText: 'Ejemplo: 15 para 15%',
                    ),
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        final rate = double.tryParse(value);
                        if (rate == null || rate < 0 || rate > 100) {
                          return 'Ingrese un porcentaje válido (0-100)';
                        }
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  // const Text(
                  //   'Imagen del Proveedor',
                  //   style: TextStyle(
                  //     fontSize: 16,
                  //     fontWeight: FontWeight.w500,
                  //   ),
                  // ),
                  // const SizedBox(height: 8),
                  // if (provider.urlImagen != null &&
                  //     provider.urlImagen!.isNotEmpty &&
                  //     _isValidUrl(provider.urlImagen!) &&
                  //     selectedImage == null)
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
                  //       child: CachedNetworkImage(
                  //         imageUrl: provider.urlImagen!,
                  //         fit: BoxFit.cover,
                  //         placeholder: (context, url) => const Center(
                  //           child: CircularProgressIndicator(),
                  //         ),
                  //         errorWidget: (context, url, error) => const Icon(Icons.error),
                  //       ),
                  //     ),
                  //   ),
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
                  Row(
                    children: [
                      Checkbox(
                        value: isOpen,
                        onChanged: (value) {
                          setDialogState(() {
                            isOpen = value ?? false;
                          });
                        },
                      ),
                      const Text('Tienda Abierta'),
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
                          String? imageUrl = provider.urlImagen;

                          // Upload new image if selected
                          if (selectedImage != null) {
                            final timestamp = DateTime.now().millisecondsSinceEpoch;
                            final fileName = 'providers/${timestamp}_${selectedImage!.name}';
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

                            // Delete old image if it exists
                            if (provider.urlImagen != null &&
                                provider.urlImagen!.isNotEmpty) {
                              try {
                                final uri = Uri.parse(provider.urlImagen!);
                                final pathSegments = uri.pathSegments;
                                final providersIndex = pathSegments.indexOf('providers');
                                if (providersIndex != -1 &&
                                    providersIndex < pathSegments.length - 1) {
                                  final filePath =
                                      pathSegments.sublist(providersIndex).join('/');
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

                          final updateData = {
                            'name': nameController.text.trim(),
                            'email': emailController.text.trim(),
                            'phone': phoneController.text.trim().isEmpty
                                ? null
                                : phoneController.text.trim(),
                            'address': addressController.text.trim().isEmpty
                                ? null
                                : addressController.text.trim(),
                            'city': cityController.text.trim().isEmpty
                                ? null
                                : cityController.text.trim(),
                            'deliveryZone': zoneController.text.trim().isEmpty
                                ? null
                                : zoneController.text.trim(),
                            'imageUrl': imageUrl,
                            'isOpen': isOpen,
                            'isActive': isActive,
                            'commissionRate': commissionRateController.text.trim().isEmpty
                                ? null
                                : double.parse(commissionRateController.text.trim()),
                            'updatedAt': FieldValue.serverTimestamp(),
                          };

                          // Remove null values
                          updateData.removeWhere((key, value) => value == null);

                          await FirebaseFirestore.instance
                              .collection('providers')
                              .doc(provider.id)
                              .update(updateData);

                          if (context.mounted) {
                            Navigator.of(context).pop();
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              ToastHelper.showSuccess('Proveedor actualizado exitosamente');
                            });
                          }
                        } catch (e) {
                          if (context.mounted) {
                            setDialogState(() {
                              isUploading = false;
                            });
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              ToastHelper.showError('Error al actualizar proveedor: $e');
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
    ).then((_) {
      // Dispose controllers after dialog is fully closed
      Future.delayed(const Duration(milliseconds: 200), () {
        try {
          nameController.dispose();
          emailController.dispose();
          phoneController.dispose();
          addressController.dispose();
          cityController.dispose();
          zoneController.dispose();
          commissionRateController.dispose();
        } catch (e) {
          // Controllers may already be disposed, ignore
        }
      });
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

  Future<void> _toggleStoreOpenStatus(ModeloProveedor provider) async {
    try {
      await FirebaseFirestore.instance
          .collection('providers')
          .doc(provider.id)
          .update({
        'isOpen': !provider.estaAbierto,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ToastHelper.showSuccess(
          provider.estaAbierto
              ? 'Tienda cerrada forzosamente'
              : 'Tienda abierta',
        );
      }
    } catch (e) {
      if (mounted) {
        ToastHelper.showError('Error: $e');
      }
    }
  }

  Future<void> _toggleProviderStatus(ModeloProveedor provider) async {
    try {
      await FirebaseFirestore.instance
          .collection('providers')
          .doc(provider.id)
          .update({
        'isActive': !provider.estaActivo,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ToastHelper.showSuccess(
          provider.estaActivo
              ? 'Proveedor desactivado'
              : 'Proveedor activado',
        );
      }
    } catch (e) {
      if (mounted) {
        ToastHelper.showError('Error: $e');
      }
    }
  }

  Future<void> _showViewProviderDialog(
      BuildContext context, ModeloProveedor provider) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Detalles del Proveedor'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (provider.urlImagen != null &&
                  provider.urlImagen!.isNotEmpty &&
                  _isValidUrl(provider.urlImagen!))
                Container(
                  height: 150,
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: provider.urlImagen!,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      errorWidget: (context, url, error) => const Icon(Icons.error),
                    ),
                  ),
                ),
              _buildDetailRow('Nombre', provider.nombre),
              _buildDetailRow('Email', provider.email),
              if (provider.telefono != null && provider.telefono!.isNotEmpty)
                _buildDetailRow('Teléfono', provider.telefono!),
              if (provider.direccion != null && provider.direccion!.isNotEmpty)
                _buildDetailRow('Dirección', provider.direccion!),
              if (provider.ciudad != null && provider.ciudad!.isNotEmpty)
                _buildDetailRow('Ciudad', provider.ciudad!),
              if (provider.zonaEntrega != null && provider.zonaEntrega!.isNotEmpty)
                _buildDetailRow('Zona de Entrega', provider.zonaEntrega!),
              if (provider.tasaComision != null)
                _buildDetailRow('Tasa de Comisión', '${provider.tasaComision}%'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Chip(
                    label: Text(
                      provider.estaActivo ? 'Activo' : 'Inactivo',
                      style: const TextStyle(fontSize: 12),
                    ),
                    backgroundColor: provider.estaActivo
                        ? Colors.green.shade100
                        : Colors.red.shade100,
                  ),
                  const SizedBox(width: 8),
                  Chip(
                    label: Text(
                      provider.estaAbierto ? 'Abierto' : 'Cerrado',
                      style: const TextStyle(fontSize: 12),
                    ),
                    backgroundColor: provider.estaAbierto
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

  Future<void> _showDeleteProviderDialog(
      BuildContext context, ModeloProveedor provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Proveedor'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('¿Está seguro de que desea eliminar este proveedor?'),
            const SizedBox(height: 16),
            Text(
              'Proveedor: ${provider.nombre}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('Email: ${provider.email}'),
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
      await _deleteProvider(provider);
    }
  }

  Future<void> _deleteProvider(ModeloProveedor provider) async {
    try {
      // Delete the provider document
      await FirebaseFirestore.instance
          .collection('providers')
          .doc(provider.id)
          .delete();

      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ToastHelper.showSuccess('Proveedor eliminado exitosamente');
        });
      }
    } catch (e) {
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ToastHelper.showError('Error al eliminar proveedor: $e');
        });
      }
    }
  }
}


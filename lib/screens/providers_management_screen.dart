import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/provider_model.dart';
import '../utils/toast_helper.dart';

class ProvidersManagementScreen extends StatefulWidget {
  const ProvidersManagementScreen({super.key});

  @override
  State<ProvidersManagementScreen> createState() => _ProvidersManagementScreenState();
}

class _ProvidersManagementScreenState extends State<ProvidersManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de Proveedores'),
        elevation: 0,
      ),
      body: Column(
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
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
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
                  return Center(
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
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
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
                        trailing: PopupMenuButton(
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              child: const Row(
                                children: [
                                  Icon(Icons.edit, size: 20),
                                  SizedBox(width: 8),
                                  Text('Editar'),
                                ],
                              ),
                              onTap: () {
                                Future.delayed(
                                  const Duration(milliseconds: 100),
                                  () => _showEditProviderDialog(context, provider),
                                );
                              },
                            ),
                            PopupMenuItem(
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
                              onTap: () {
                                _toggleStoreOpenStatus(provider);
                              },
                            ),
                            PopupMenuItem(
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
                              onTap: () {
                                _toggleProviderStatus(provider);
                              },
                            ),
                          ],
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddProviderDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _showAddProviderDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    final cityController = TextEditingController();
    final zoneController = TextEditingController();
    final imageUrlController = TextEditingController();
    final commissionRateController = TextEditingController();
    bool isOpen = false;
    bool isActive = true;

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
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: imageUrlController,
                    decoration: const InputDecoration(
                      labelText: 'URL de Imagen',
                      border: OutlineInputBorder(),
                      helperText: 'Ejemplo: https://example.com/image.jpg',
                    ),
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        if (!_isValidUrl(value)) {
                          return 'Ingrese una URL válida (debe comenzar con http:// o https://)';
                        }
                      }
                      return null;
                    },
                  ),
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
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  try {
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
                      'imageUrl': imageUrlController.text.trim().isEmpty
                          ? null
                          : imageUrlController.text.trim(),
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

                    await FirebaseFirestore.instance
                        .collection('providers')
                        .add(providerData);

                    if (context.mounted) {
                      Navigator.of(context).pop();
                      ToastHelper.showSuccess('Proveedor agregado exitosamente');
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ToastHelper.showError('Error al agregar proveedor: $e');
                    }
                  }
                }
              },
              child: const Text('Agregar'),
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
          imageUrlController.dispose();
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
    final imageUrlController = TextEditingController(text: provider.urlImagen ?? '');
    final commissionRateController = TextEditingController(
        text: provider.tasaComision?.toString() ?? '');
    bool isOpen = provider.estaAbierto;
    bool isActive = provider.estaActivo;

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
                  TextFormField(
                    controller: imageUrlController,
                    decoration: const InputDecoration(
                      labelText: 'URL de Imagen',
                      border: OutlineInputBorder(),
                      helperText: 'Ejemplo: https://example.com/image.jpg',
                    ),
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        if (!_isValidUrl(value)) {
                          return 'Ingrese una URL válida (debe comenzar con http:// o https://)';
                        }
                      }
                      return null;
                    },
                  ),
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
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  try {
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
                      'imageUrl': imageUrlController.text.trim().isEmpty
                          ? null
                          : imageUrlController.text.trim(),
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
                      ToastHelper.showSuccess('Proveedor actualizado exitosamente');
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ToastHelper.showError('Error al actualizar proveedor: $e');
                    }
                  }
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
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
}


import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/toast_helper.dart';

class BusinessConfigurationScreen extends StatefulWidget {
  const BusinessConfigurationScreen({super.key});

  @override
  State<BusinessConfigurationScreen> createState() =>
      _BusinessConfigurationScreenState();
}

class _BusinessConfigurationScreenState
    extends State<BusinessConfigurationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _defaultCommissionController = TextEditingController();
  final _deliveryFeeController = TextEditingController();
  final _taxRateController = TextEditingController();
  final _minOrderValueController = TextEditingController();

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _defaultCommissionController.dispose();
    _deliveryFeeController.dispose();
    _taxRateController.dispose();
    _minOrderValueController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('platform_settings')
          .doc('global')
          .get();

      if (doc.exists) {
        setState(() {
          _defaultCommissionController.text =
              (doc.data()?['defaultCommissionRate'] ?? 0.0).toString();
          _deliveryFeeController.text =
              (doc.data()?['deliveryFee'] ?? 0.0).toString();
          _taxRateController.text =
              (doc.data()?['taxRate'] ?? 0.0).toString();
          _minOrderValueController.text =
              (doc.data()?['minOrderValue'] ?? 0.0).toString();
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ToastHelper.showError('Error cargando configuración: $e');
      }
    }
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('platform_settings')
          .doc('global')
          .set({
        'defaultCommissionRate':
            double.parse(_defaultCommissionController.text),
        'deliveryFee': double.parse(_deliveryFeeController.text),
        'taxRate': double.parse(_taxRateController.text),
        'minOrderValue': double.parse(_minOrderValueController.text),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        // Use post-frame callback to ensure overlay is ready
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ToastHelper.showSuccess('Configuración guardada exitosamente');
        });
        _loadSettings();
      }
    } catch (e) {
      if (mounted) {
        // Use post-frame callback to ensure overlay is ready
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ToastHelper.showError('Error guardando configuración: $e');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadSettings,
        child: _isLoading
            ? SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.8,
                  child: const Center(child: CircularProgressIndicator()),
                ),
              )
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Configuración Global',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _defaultCommissionController,
                              decoration: const InputDecoration(
                                labelText: 'Comisión por Defecto (%)',
                                border: OutlineInputBorder(),
                                helperText:
                                    'Comisión aplicada a proveedores sin tasa específica',
                              ),
                              keyboardType:
                                  TextInputType.numberWithOptions(decimal: true),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Este campo es requerido';
                                }
                                final rate = double.tryParse(value);
                                if (rate == null || rate < 0 || rate > 100) {
                                  return 'Ingrese un porcentaje válido (0-100)';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _deliveryFeeController,
                              decoration: const InputDecoration(
                                labelText: 'Tarifa de Entrega',
                                border: OutlineInputBorder(),
                                prefixText: '\$ ',
                              ),
                              keyboardType:
                                  TextInputType.numberWithOptions(decimal: true),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Este campo es requerido';
                                }
                                final fee = double.tryParse(value);
                                if (fee == null || fee < 0) {
                                  return 'Ingrese un valor válido';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _taxRateController,
                              decoration: const InputDecoration(
                                labelText: 'Tasa de Impuesto (%)',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType:
                                  TextInputType.numberWithOptions(decimal: true),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Este campo es requerido';
                                }
                                final rate = double.tryParse(value);
                                if (rate == null || rate < 0 || rate > 100) {
                                  return 'Ingrese un porcentaje válido (0-100)';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _minOrderValueController,
                              decoration: const InputDecoration(
                                labelText: 'Valor Mínimo de Pedido',
                                border: OutlineInputBorder(),
                                prefixText: '\$ ',
                                helperText:
                                    'Valor mínimo requerido para realizar un pedido',
                              ),
                              keyboardType:
                                  TextInputType.numberWithOptions(decimal: true),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Este campo es requerido';
                                }
                                final min = double.tryParse(value);
                                if (min == null || min < 0) {
                                  return 'Ingrese un valor válido';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton.icon(
                              onPressed: _saveSettings,
                              icon: const Icon(Icons.save),
                              label: const Text('Guardar Configuración'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 16,
                                ),
                                minimumSize: const Size(double.infinity, 50),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Gestión de Comisiones por Proveedor',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            StreamBuilder<QuerySnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('providers')
                                  .orderBy('name')
                                  .snapshots(),
                              builder: (context, snapshot) {
                                if (!snapshot.hasData) {
                                  return const Center(
                                      child: CircularProgressIndicator());
                                }

                                if (snapshot.data!.docs.isEmpty) {
                                  return const Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.store_outlined, size: 48, color: Colors.grey),
                                        SizedBox(height: 12),
                                        Text(
                                          'No hay proveedores registrados',
                                          style: TextStyle(fontSize: 14, color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                  );
                                }

                                return ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: snapshot.data!.docs.length,
                                  itemBuilder: (context, index) {
                                    final doc = snapshot.data!.docs[index];
                                    final data = doc.data() as Map<String, dynamic>;
                                    final providerId = doc.id;
                                    final providerName = data['name'] ?? '';
                                    final currentRate =
                                        (data['commissionRate'] ?? 0.0) as num;

                                    return ListTile(
                                      title: Text(providerName),
                                      subtitle: Text(
                                          'Comisión actual: ${currentRate.toStringAsFixed(2)}%'),
                                      trailing: IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => _showEditCommissionDialog(
                                            providerId, providerName, currentRate),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
  }

  Future<void> _showEditCommissionDialog(
      String providerId, String providerName, num currentRate) async {
    final formKey = GlobalKey<FormState>();
    final commissionController =
        TextEditingController(text: currentRate.toString());

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Editar Comisión - $providerName'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: commissionController,
            decoration: const InputDecoration(
              labelText: 'Tasa de Comisión (%)',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Este campo es requerido';
              }
              final rate = double.tryParse(value);
              if (rate == null || rate < 0 || rate > 100) {
                return 'Ingrese un porcentaje válido (0-100)';
              }
              return null;
            },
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
                  await FirebaseFirestore.instance
                      .collection('providers')
                      .doc(providerId)
                      .update({
                    'commissionRate':
                        double.parse(commissionController.text),
                    'updatedAt': FieldValue.serverTimestamp(),
                  });

                  if (context.mounted) {
                    Navigator.of(context).pop();
                    ToastHelper.showSuccess('Comisión actualizada exitosamente');
                  }
                } catch (e) {
                  if (context.mounted) {
                    ToastHelper.showError('Error: $e');
                  }
                }
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    ).then((_) {
      // Dispose controller after dialog is fully closed
      Future.delayed(const Duration(milliseconds: 200), () {
        try {
          commissionController.dispose();
        } catch (e) {
          // Controller may already be disposed, ignore
        }
      });
    });
  }
}


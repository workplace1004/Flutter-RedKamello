import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../auth/general_auth_service.dart';
import '../utils/toast_helper.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _displayName;
  bool _loadingProfile = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final auth = context.read<GeneralAuthService>();
    if (!auth.isSuperAdmin) return;
    setState(() => _loadingProfile = true);
    try {
      final name = await auth.getSuperAdminDisplayName();
      if (mounted) setState(() {
        _displayName = name;
        _loadingProfile = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  Future<void> _showEditProfileDialog() async {
    final auth = context.read<GeneralAuthService>();
    if (!auth.isSuperAdmin) return;
    final controller = TextEditingController(text: _displayName ?? '');
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar perfil'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Nombre para mostrar',
            border: OutlineInputBorder(),
            hintText: 'Ej: Super Admin',
          ),
          autofocus: true,
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (result == true && mounted) {
      try {
        await auth.updateSuperAdminProfile(displayName: controller.text.trim().isEmpty ? null : controller.text.trim());
        await _loadProfile();
        if (mounted) ToastHelper.showSuccess('Perfil actualizado');
      } catch (e) {
        if (mounted) ToastHelper.showError('Error: $e');
      }
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final auth = context.read<GeneralAuthService>();
    if (!auth.isSuperAdmin) return;
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cambiar contraseña'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentController,
                decoration: const InputDecoration(
                  labelText: 'Contraseña actual',
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
                autocorrect: false,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newController,
                decoration: const InputDecoration(
                  labelText: 'Nueva contraseña',
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
                autocorrect: false,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmController,
                decoration: const InputDecoration(
                  labelText: 'Confirmar nueva contraseña',
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
                autocorrect: false,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              final newPwd = newController.text;
              final confirm = confirmController.text;
              if (newPwd.length < 6) {
                ToastHelper.showError('La contraseña debe tener al menos 6 caracteres');
                return;
              }
              if (newPwd != confirm) {
                ToastHelper.showError('Las contraseñas no coinciden');
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: const Text('Cambiar contraseña'),
          ),
        ],
      ),
    );
    if (result == true && mounted) {
      try {
        await auth.changeSuperAdminPassword(
          currentController.text,
          newController.text,
        );
        if (mounted) ToastHelper.showSuccess('Contraseña actualizada');
      } on FirebaseAuthException catch (e) {
        if (mounted) {
          if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
            ToastHelper.showError('Contraseña actual incorrecta');
          } else {
            ToastHelper.showError('Error: ${e.message ?? e.code}');
          }
        }
      } catch (e) {
        if (mounted) ToastHelper.showError('Error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<GeneralAuthService>();
    if (!auth.isSuperAdmin) {
      return const Center(child: Text('Acceso no autorizado'));
    }

    final email = FirebaseAuth.instance.currentUser?.email ?? '—';

    return RefreshIndicator(
      onRefresh: _loadProfile,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person, size: 28, color: Colors.blue),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Usuario Super Admin',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              if (_loadingProfile)
                                const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              else
                                Text(
                                  _displayName?.isNotEmpty == true ? _displayName! : email,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[700],
                                  ),
                                ),
                              if (_displayName?.isNotEmpty == true)
                                Text(
                                  email,
                                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: _showEditProfileDialog,
                          tooltip: 'Editar perfil',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: const Text('Cambiar contraseña'),
                    subtitle: const Text('Actualizar tu contraseña de acceso'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _showChangePasswordDialog,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

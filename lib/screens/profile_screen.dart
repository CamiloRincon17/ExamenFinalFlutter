import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:segundoparcialflutter/providers/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider).value;
    final user = authState?.user;

    final userName = user?.name ?? 'Invitado';
    final userEmail = user?.email ?? 'invitado@ejemplo.com';
    final isAdmin = user?.isAdmin ?? false;
    final roleLabel = user?.role.label ?? 'Usuario';
    final roleColor = isAdmin ? Colors.amber.shade800 : Colors.blue;

    return Scaffold(
      appBar: AppBar(title: const Text('Mi Perfil')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.primaryContainer,
                  child: Text(
                    userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  userName,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  userEmail,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    Chip(
                      avatar: const Icon(
                        Icons.verified,
                        size: 18,
                        color: Colors.green,
                      ),
                      label: const Text('Sesión Activa'),
                      backgroundColor: Colors.green.withValues(alpha: 0.15),
                      side: BorderSide.none,
                    ),
                    Chip(
                      avatar: Icon(
                        isAdmin
                            ? Icons.admin_panel_settings_rounded
                            : Icons.person_outline_rounded,
                        size: 18,
                        color: roleColor,
                      ),
                      label: Text('Rol: $roleLabel'),
                      backgroundColor: roleColor.withValues(alpha: 0.14),
                      side: BorderSide.none,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Tarjeta: Datos de la Cuenta
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Información de la Cuenta',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(height: 24),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            child: Icon(Icons.person),
                          ),
                          title: const Text('Nombre Completo'),
                          subtitle: Text(userName),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            child: Icon(Icons.alternate_email),
                          ),
                          title: const Text('Correo electrónico'),
                          subtitle: Text(userEmail),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: roleColor.withValues(alpha: 0.15),
                            child: Icon(
                              isAdmin
                                  ? Icons.admin_panel_settings
                                  : Icons.badge_outlined,
                              color: roleColor,
                            ),
                          ),
                          title: const Text('Rol asignado'),
                          subtitle: Text(
                            isAdmin
                                ? 'Administrador (Acceso total CRUD)'
                                : 'Usuario (Solo consulta de catálogo)',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Tarjeta: Permisos del rol
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Permisos del Rol',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(height: 24),
                        const _PermissionRow(
                          label: 'Consultar inventario y ver detalle',
                          allowed: true,
                        ),
                        const SizedBox(height: 8),
                        _PermissionRow(
                          label: 'Registrar nuevos repuestos (Insert)',
                          allowed: isAdmin,
                        ),
                        const SizedBox(height: 8),
                        _PermissionRow(
                          label: 'Editar repuestos y existencias (Update)',
                          allowed: isAdmin,
                        ),
                        const SizedBox(height: 8),
                        _PermissionRow(
                          label: 'Eliminar repuestos (Delete)',
                          allowed: isAdmin,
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
}

class _PermissionRow extends StatelessWidget {
  final String label;
  final bool allowed;

  const _PermissionRow({required this.label, required this.allowed});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          allowed ? Icons.check_circle_rounded : Icons.cancel_rounded,
          size: 20,
          color: allowed ? Colors.green : Colors.grey,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: allowed
                  ? Theme.of(context).colorScheme.onSurface
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

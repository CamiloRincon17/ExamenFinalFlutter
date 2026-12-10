import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:segundoparcialflutter/providers/auth_provider.dart';
import 'package:segundoparcialflutter/providers/theme_provider.dart';
import 'package:segundoparcialflutter/router/app_router.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider).value;
    final user = authState?.user;
    final isDarkMode = ref.watch(themeProvider);

    final userName = user?.name ?? 'Invitado';
    final userEmail = user?.email ?? 'invitado@ejemplo.com';
    final isAdmin = user?.isAdmin ?? false;
    final roleLabel = user?.role.label ?? 'Usuario';

    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            accountName: Row(
              children: [
                Flexible(
                  child: Text(
                    userName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isAdmin
                        ? Colors.amber.shade600
                        : Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    roleLabel.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: isAdmin ? Colors.black87 : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            accountEmail: Text(userEmail),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),

          ListTile(
            leading: const Icon(Icons.home),
            title: const Text('Inventario'),
            onTap: () {
              Navigator.of(context).pop();
              context.go(AppRoutes.home);
            },
          ),

          if (isAdmin)
            ListTile(
              leading: const Icon(Icons.add_box_outlined),
              title: const Text('Registrar repuesto'),
              onTap: () {
                Navigator.of(context).pop();
                context.push(AppRoutes.createProduct);
              },
            ),

          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('Perfil'),
            subtitle: const Text('Ver datos de la cuenta'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 14),
            onTap: () {
              Navigator.of(context).pop();
              context.push(AppRoutes.profile);
            },
          ),

          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Acerca de la App'),
            subtitle: const Text('Información del sistema'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 14),
            onTap: () {
              Navigator.of(context).pop();
              context.push(AppRoutes.about);
            },
          ),

          const Divider(),

          SwitchListTile(
            secondary: Icon(
              isDarkMode ? Icons.dark_mode : Icons.light_mode,
              color: isDarkMode ? Colors.amber : Colors.blue,
            ),
            title: const Text('Tema'),
            subtitle: Text(isDarkMode ? 'Modo Oscuro' : 'Modo Claro'),
            value: isDarkMode,
            onChanged: (_) => ref.read(themeProvider.notifier).toggleTheme(),
          ),

          const Spacer(),
          const Divider(),

          ListTile(
            leading: const Icon(Icons.exit_to_app, color: Colors.red),
            title: const Text(
              'Cerrar Sesión',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
            ),
            onTap: () async {
              Navigator.of(context).pop();
              await ref.read(authProvider.notifier).logout();
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

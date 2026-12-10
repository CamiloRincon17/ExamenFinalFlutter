import 'package:flutter_test/flutter_test.dart';
import 'package:segundoparcialflutter/providers/auth_provider.dart';

void main() {
  test('UserRole parses admin and defaults to usuario', () {
    expect(UserRole.fromString('admin'), UserRole.admin);
    expect(UserRole.fromString('ADMIN'), UserRole.admin);
    expect(UserRole.fromString('Administrador'), UserRole.admin);
    expect(UserRole.fromString('usuario'), UserRole.usuario);
    expect(UserRole.fromString(null), UserRole.usuario);
    expect(UserRole.fromString('desconocido'), UserRole.usuario);
  });

  test('User exposes isAdmin correctly by role', () {
    const admin = User(
      name: 'Ana',
      email: 'ana@empresa.com',
      role: UserRole.admin,
    );
    const regular = User(
      name: 'Luis',
      email: 'luis@empresa.com',
      role: UserRole.usuario,
    );

    expect(admin.isAdmin, isTrue);
    expect(regular.isAdmin, isFalse);
  });

  test('resolveRoleForEmail assigns admin to admin1@gmail.com when no rawRole', () {
    expect(
      AuthNotifier.resolveRoleForEmail(email: 'admin1@gmail.com'),
      UserRole.admin,
    );
    expect(
      AuthNotifier.resolveRoleForEmail(email: 'ADMIN1@GMAIL.COM'),
      UserRole.admin,
    );
    expect(
      AuthNotifier.resolveRoleForEmail(email: 'cliente@gmail.com'),
      UserRole.usuario,
    );
    expect(
      AuthNotifier.resolveRoleForEmail(
        email: 'otro@gmail.com',
        rawRole: 'admin',
      ),
      UserRole.admin,
    );
  });
}

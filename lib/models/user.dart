enum UserRole {
  admin('admin', 'Administrador'),
  usuario('usuario', 'Usuario');

  final String dbValue;
  final String label;

  const UserRole(this.dbValue, this.label);

  bool get isAdmin => this == UserRole.admin;

  static UserRole fromString(String? value) {
    final normalized = value?.trim().toLowerCase();
    if (normalized == 'admin' || normalized == 'administrador') {
      return UserRole.admin;
    }
    return UserRole.usuario;
  }
}

class User {
  final String name;
  final String email;
  final String avatarUrl;
  final UserRole role;

  const User({
    required this.name,
    required this.email,
    this.avatarUrl = 'https://i.pravatar.cc/150?img=12',
    this.role = UserRole.usuario,
  });

  bool get isAdmin => role.isAdmin;
}

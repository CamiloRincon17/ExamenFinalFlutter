import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:segundoparcialflutter/models/user.dart';

export 'package:segundoparcialflutter/models/user.dart';

// Estado de sesión
class AuthState {
  final User? user;
  final bool isLoading;

  const AuthState({this.user, this.isLoading = false});

  bool get isAuthenticated => user != null;
  bool get isAdmin => user?.isAdmin ?? false;

  AuthState copyWith({User? user, bool? isLoading, bool clearUser = false}) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class AuthNotifier extends AsyncNotifier<AuthState> {
  static const Set<String> _defaultAdminEmails = {'admin1@gmail.com'};

  supabase.SupabaseClient get _client => supabase.Supabase.instance.client;

  @override
  Future<AuthState> build() async {
    return _checkInitialAuth();
  }

  Future<AuthState> _checkInitialAuth() async {
    final session = _client.auth.currentSession;
    final supabaseUser = _client.auth.currentUser;
    if (session == null || supabaseUser == null) return const AuthState();
    final user = await _resolveUserFromSupabase(supabaseUser);
    return AuthState(user: user);
  }

  Future<User> _resolveUserFromSupabase(supabase.User supabaseUser) async {
    final metadata = supabaseUser.userMetadata ?? const {};
    final appMeta = supabaseUser.appMetadata;

    String? profileName;
    String? profileRole;

    try {
      final profile = await _client
          .from('profiles')
          .select('full_name, role')
          .eq('id', supabaseUser.id)
          .maybeSingle();
      if (profile != null) {
        profileName = profile['full_name']?.toString().trim();
        profileRole = profile['role']?.toString().trim();
      }
    } catch (_) {
      // Si la tabla profiles aún no existe en Supabase, se usa metadata
    }

    final metaName = metadata['full_name']?.toString().trim();
    final resolvedName = (profileName != null && profileName.isNotEmpty)
        ? profileName
        : (metaName != null && metaName.isNotEmpty)
        ? metaName
        : (supabaseUser.email?.split('@').first ?? 'Usuario');

    final email = (supabaseUser.email ?? '').trim();
    final rawRole =
        profileRole ??
        appMeta['role']?.toString() ??
        metadata['role']?.toString();
    final resolvedRole = resolveRoleForEmail(email: email, rawRole: rawRole);

    final avatar = metadata['avatar_url']?.toString();
    return User(
      name: resolvedName,
      email: email,
      avatarUrl: avatar?.isNotEmpty == true
          ? avatar!
          : 'https://i.pravatar.cc/150?img=12',
      role: resolvedRole,
    );
  }

  static UserRole resolveRoleForEmail({
    required String email,
    String? rawRole,
  }) {
    if (rawRole != null && rawRole.trim().isNotEmpty) {
      return UserRole.fromString(rawRole);
    }
    if (_defaultAdminEmails.contains(email.trim().toLowerCase())) {
      return UserRole.admin;
    }
    return UserRole.usuario;
  }

  String _translateAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Correo o contraseña incorrectos.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Debes confirmar tu correo electrónico antes de ingresar.';
    }
    if (lower.contains('user already registered')) {
      return 'Este correo electrónico ya se encuentra registrado.';
    }
    if (lower.contains('password should be at least')) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }
    if (lower.contains('unable to validate email address')) {
      return 'El formato del correo electrónico no es válido.';
    }
    return message;
  }

  Future<String?> login(String email, String password) async {
    final prev = state.value ?? const AuthState();
    state = AsyncData(prev.copyWith(isLoading: true));

    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final supabaseUser = response.user;
      if (supabaseUser == null) {
        state = AsyncData(prev.copyWith(isLoading: false));
        return 'No se pudo iniciar sesión.';
      }
      final user = await _resolveUserFromSupabase(supabaseUser);
      state = AsyncData(AuthState(user: user));
      return null;
    } on supabase.AuthException catch (error) {
      state = AsyncData(prev.copyWith(isLoading: false));
      return _translateAuthError(error.message);
    } catch (_) {
      state = AsyncData(prev.copyWith(isLoading: false));
      return 'No hay conexión a internet o el servidor no responde.';
    }
  }

  Future<String?> register(
    String name,
    String email,
    String password, {
    UserRole role = UserRole.usuario,
  }) async {
    final prev = state.value ?? const AuthState();
    state = AsyncData(prev.copyWith(isLoading: true));

    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': name, 'role': role.dbValue},
      );
      final supabaseUser = response.user;

      if (supabaseUser != null) {
        try {
          await _client.from('profiles').upsert({
            'id': supabaseUser.id,
            'email': email,
            'full_name': name,
            'role': role.dbValue,
          });
        } catch (_) {
          // Si la tabla profiles no existe todavía, el rol persiste en userMetadata
        }
      }

      if (response.session != null && supabaseUser != null) {
        final user = await _resolveUserFromSupabase(supabaseUser);
        state = AsyncData(AuthState(user: user));
        return null;
      }
      state = AsyncData(prev.copyWith(isLoading: false));
      return 'Revisa tu correo electrónico para confirmar la cuenta.';
    } on supabase.AuthException catch (error) {
      state = AsyncData(prev.copyWith(isLoading: false));
      return _translateAuthError(error.message);
    } catch (_) {
      state = AsyncData(prev.copyWith(isLoading: false));
      return 'No hay conexión a internet o el servidor no responde.';
    }
  }

  Future<void> logout() async {
    state = const AsyncData(AuthState());
    await _client.auth.signOut();
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:segundoparcialflutter/models/user.dart';
import 'package:segundoparcialflutter/providers/products_provider.dart';

export 'package:segundoparcialflutter/models/user.dart';

// Estado de sesión
class AuthState {
  final User? user;
  final bool isLoading;

  const AuthState({this.user, this.isLoading = false});

  bool get isAuthenticated => user != null;

  AuthState copyWith({User? user, bool? isLoading, bool clearUser = false}) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class AuthNotifier extends AsyncNotifier<AuthState> {
  supabase.SupabaseClient get _client => supabase.Supabase.instance.client;

  @override
  Future<AuthState> build() async {
    return _checkInitialAuth();
  }

  Future<AuthState> _checkInitialAuth() async {
    final supabaseUser = _client.auth.currentUser;
    if (supabaseUser == null) return const AuthState();
    return AuthState(user: _userFromSupabase(supabaseUser));
  }

  User _userFromSupabase(supabase.User supabaseUser) {
    final metadata = supabaseUser.userMetadata ?? const {};
    final name = metadata['full_name']?.toString().trim();
    final avatar = metadata['avatar_url']?.toString();
    return User(
      name: name?.isNotEmpty == true
          ? name!
          : supabaseUser.email?.split('@').first ?? 'Usuario',
      email: supabaseUser.email ?? '',
      avatarUrl: avatar?.isNotEmpty == true
          ? avatar!
          : 'https://i.pravatar.cc/150?img=12',
    );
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
      state = AsyncData(AuthState(user: _userFromSupabase(supabaseUser)));
      return null;
    } on supabase.AuthException catch (error) {
      state = AsyncData(prev.copyWith(isLoading: false));
      return error.message;
    } catch (_) {
      state = AsyncData(prev.copyWith(isLoading: false));
      return 'No hay conexión a internet o el servidor no responde.';
    }
  }

  Future<String?> register(String name, String email, String password) async {
    final prev = state.value ?? const AuthState();
    state = AsyncData(prev.copyWith(isLoading: true));

    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': name},
      );
      final supabaseUser = response.user;
      if (response.session != null && supabaseUser != null) {
        state = AsyncData(AuthState(user: _userFromSupabase(supabaseUser)));
        return null;
      }
      state = AsyncData(prev.copyWith(isLoading: false));
      return 'Revisa tu correo electrónico para confirmar la cuenta.';
    } on supabase.AuthException catch (error) {
      state = AsyncData(prev.copyWith(isLoading: false));
      return error.message;
    } catch (_) {
      state = AsyncData(prev.copyWith(isLoading: false));
      return 'No hay conexión a internet o el servidor no responde.';
    }
  }

  Future<void> logout() async {
    await _client.auth.signOut();
    ref.invalidate(productsProvider);
    state = const AsyncData(AuthState());
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

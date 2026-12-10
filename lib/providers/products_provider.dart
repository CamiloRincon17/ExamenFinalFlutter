import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:segundoparcialflutter/models/product.dart';
import 'package:segundoparcialflutter/providers/auth_provider.dart';
import 'package:segundoparcialflutter/services/supabase_products_service.dart';

class ProductsState {
  final List<Product> products;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final bool hasLoadMoreError;
  final String? errorMessage;

  const ProductsState({
    this.products = const [],
    this.isLoading = true,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.hasLoadMoreError = false,
    this.errorMessage,
  });

  ProductsState copyWith({
    List<Product>? products,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    bool? hasLoadMoreError,
    String? errorMessage,
    bool clearError = false,
    bool clearLoadMoreError = false,
  }) {
    return ProductsState(
      products: products ?? this.products,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      hasLoadMoreError: clearLoadMoreError
          ? false
          : (hasLoadMoreError ?? this.hasLoadMoreError),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ProductsNotifier extends Notifier<ProductsState> {
  static const int _pageSize = 10;
  SupabaseProductsService get _service =>
      ref.read(supabaseProductsServiceProvider);

  int _offset = 0;

  @override
  ProductsState build() {
    _offset = 0;
    final isAuthenticated = ref.watch(
      authProvider.select((async) => async.value?.isAuthenticated ?? false),
    );
    if (!isAuthenticated) {
      return const ProductsState(isLoading: false, hasMore: false);
    }
    Future.microtask(fetchInitial);
    return const ProductsState(isLoading: true);
  }

  Future<void> fetchInitial() async {
    if (Supabase.instance.client.auth.currentSession == null) {
      state = const ProductsState(isLoading: false, hasMore: false);
      return;
    }

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearLoadMoreError: true,
    );
    try {
      final items = await _service.getProducts(limit: _pageSize, skip: 0);
      _offset = items.length;
      state = ProductsState(
        products: items,
        isLoading: false,
        hasMore: items.length >= _pageSize,
      );
    } catch (e) {
      _offset = 0;
      state = ProductsState(
        isLoading: false,
        errorMessage: _errorMessage(e),
        hasMore: false,
      );
    }
  }

  Future<void> fetchMore() async {
    if (state.isLoadingMore ||
        !state.hasMore ||
        state.isLoading ||
        Supabase.instance.client.auth.currentSession == null) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, clearLoadMoreError: true);
    try {
      final items = await _service.getProducts(limit: _pageSize, skip: _offset);
      _offset += items.length;
      state = state.copyWith(
        products: [...state.products, ...items],
        isLoadingMore: false,
        hasMore: items.length >= _pageSize,
      );
    } catch (_) {
      state = state.copyWith(isLoadingMore: false, hasLoadMoreError: true);
    }
  }

  Future<String?> createProduct(Product product) async {
    try {
      final created = await _service.createProduct(product);
      _offset++;
      state = state.copyWith(
        products: [created, ...state.products],
        clearError: true,
      );
      return null;
    } catch (error) {
      return 'No se pudo registrar el repuesto: ${_errorMessage(error)}';
    }
  }

  Future<String?> updateProduct(Product product) async {
    if (product.id == null) return 'El repuesto no tiene un ID válido.';
    try {
      final updated = await _service.updateProduct(product);
      state = state.copyWith(
        products: [
          for (final item in state.products)
            item.id == updated.id ? updated : item,
        ],
        clearError: true,
      );
      return null;
    } catch (error) {
      return 'No se pudo actualizar el repuesto: ${_errorMessage(error)}';
    }
  }

  Future<String?> deleteProduct(int id) async {
    try {
      await _service.deleteProduct(id);
      if (state.products.any((item) => item.id == id) && _offset > 0) {
        _offset--;
      }
      state = state.copyWith(
        products: state.products.where((item) => item.id != id).toList(),
        clearError: true,
      );
      return null;
    } catch (error) {
      return 'No se pudo eliminar el repuesto: ${_errorMessage(error)}';
    }
  }

  String _errorMessage(Object error) {
    if (error is PostgrestException) {
      if (error.code == '42501') {
        return 'Permiso denegado en Supabase para la tabla products (código 42501). Ejecuta los permisos GRANT y políticas RLS en el SQL Editor.';
      }
      return error.message;
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}

final productsProvider = NotifierProvider<ProductsNotifier, ProductsState>(
  ProductsNotifier.new,
);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:segundoparcialflutter/models/product.dart';

final supabaseProductsServiceProvider = Provider<SupabaseProductsService>(
  (ref) => SupabaseProductsService(Supabase.instance.client),
);

class SupabaseProductsService {
  final SupabaseClient _client;

  SupabaseProductsService(this._client);

  Future<List<Product>> getProducts({int limit = 10, int skip = 0}) async {
    final to = skip + limit - 1;
    final data = await _client
        .from('products')
        .select()
        .order('created_at', ascending: false)
        .range(skip, to);

    return (data as List)
        .map((row) => Product.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<Product> createProduct(Product product) async {
    final data = await _client
        .from('products')
        .insert(product.toJson())
        .select()
        .single();
    return Product.fromJson(data);
  }

  Future<Product> updateProduct(Product product) async {
    final data = await _client
        .from('products')
        .update(product.toJson())
        .eq('id', product.id!)
        .select()
        .single();
    return Product.fromJson(data);
  }

  Future<void> deleteProduct(int id) async {
    await _client.from('products').delete().eq('id', id);
  }
}

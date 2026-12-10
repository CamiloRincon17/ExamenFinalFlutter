import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:segundoparcialflutter/models/product.dart';
import 'package:segundoparcialflutter/providers/products_provider.dart';
import 'package:segundoparcialflutter/providers/theme_provider.dart';
import 'package:segundoparcialflutter/router/app_router.dart';
import 'package:segundoparcialflutter/widgets/app_drawer.dart';
import 'package:segundoparcialflutter/widgets/produc_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 250) {
      ref.read(productsProvider.notifier).fetchMore();
    }
  }

  // Verifica si la pantalla es muy alta o corta y la primera carga no llena la pantalla
  void _checkIfNeedsMoreContent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = ref.read(productsProvider);
      if (_scrollController.hasClients &&
          _scrollController.position.maxScrollExtent <= 50 &&
          state.hasMore &&
          !state.isLoading &&
          !state.isLoadingMore &&
          !state.hasLoadMoreError &&
          state.products.isNotEmpty) {
        ref.read(productsProvider.notifier).fetchMore();
      }
    });
  }

  void _showProductDetails(BuildContext context, Product product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (_, scrollCtrl) => SingleChildScrollView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Center(
                child: Container(
                  height: 180,
                  color: Colors.white,
                  child: product.image.isEmpty
                      ? const Icon(
                          Icons.build_outlined,
                          size: 60,
                          color: Colors.grey,
                        )
                      : Image.network(
                          product.image,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                                Icons.image_not_supported,
                                size: 60,
                                color: Colors.grey,
                              ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                product.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Chip(
                    label: Text(product.category),
                    backgroundColor: Theme.of(ctx).colorScheme.primaryContainer,
                  ),
                  Text(
                    '\$${product.price.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(ctx).colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.inventory_2_outlined, size: 18),
                  const SizedBox(width: 8),
                  Text('Existencias: ${product.quantity}'),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Descripción:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(product.description, style: const TextStyle(height: 1.4)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar repuesto'),
        content: Text('¿Eliminar el repuesto "${product.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || product.id == null) return;

    final error = await ref
        .read(productsProvider.notifier)
        .deleteProduct(product.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Repuesto eliminado'),
        backgroundColor: error == null ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = ref.watch(themeProvider);
    final productsState = ref.watch(productsProvider);

    _checkIfNeedsMoreContent();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventario de Repuestos'),
        actions: [
          IconButton(
            icon: Icon(isDarkMode ? Icons.light_mode : Icons.dark_mode),
            tooltip: isDarkMode ? 'Modo Claro' : 'Modo Oscuro',
            onPressed: () => ref.read(themeProvider.notifier).toggleTheme(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Recargar',
            onPressed: () => ref.read(productsProvider.notifier).fetchInitial(),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        onRefresh: () => ref.read(productsProvider.notifier).fetchInitial(),
        child: _buildBody(context, productsState),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.createProduct),
        icon: const Icon(Icons.add),
        label: const Text('Registrar'),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ProductsState state) {
    // 1. Skeleton inicial
    if (state.isLoading) {
      final mockList = List.generate(
        6,
        (i) => Product(
          id: i,
          title: 'Cargando nombre del producto...',
          price: 89.99,
          description: 'Descripción provisional mientras descarga...',
          category: 'CATEGORÍA',
          image: '',
        ),
      );
      return Skeletonizer(
        enabled: true,
        child: ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: mockList.length,
          itemBuilder: (_, i) => ProductCard(product: mockList[i]),
        ),
      );
    }

    // 2. Error de carga inicial con pull-to-refresh
    if (state.errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.7,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_off, size: 60, color: Colors.red),
                const SizedBox(height: 12),
                const Text(
                  'No se pudo cargar el inventario',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    state.errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () =>
                      ref.read(productsProvider.notifier).fetchInitial(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    // 3. Lista vacía con pull-to-refresh
    if (state.products.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 200),
          Center(child: Text('Aún no hay repuestos registrados.')),
        ],
      );
    }

    // 4. Lista con scroll infinito
    return ListView.builder(
      controller: _scrollController,
      itemCount: state.products.length + (state.hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.products.length) {
          // Si falló cargar más, mostrar botón Reintentar en vez de skeleton infinito
          if (state.hasLoadMoreError) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Column(
                  children: [
                    const Text(
                      'No se pudieron cargar más productos',
                      style: TextStyle(fontSize: 13, color: Colors.red),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () =>
                          ref.read(productsProvider.notifier).fetchMore(),
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          }

          // Skeleton card mientras se descargan los siguientes 10
          final skeleton = Product(
            id: 9999,
            title: 'Cargando más productos...',
            price: 50.00,
            description: 'Obteniendo los siguientes 10 productos...',
            category: 'CARGANDO',
            image: '',
          );
          return Skeletonizer(
            enabled: true,
            child: ProductCard(product: skeleton),
          );
        }

        final product = state.products[index];
        return ProductCard(
          product: product,
          onTap: () => _showProductDetails(context, product),
          onEdit: () => context.push(AppRoutes.editProduct, extra: product),
          onDelete: () => _confirmDelete(product),
        );
      },
    );
  }
}

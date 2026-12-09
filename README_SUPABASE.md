# Plan de Migración a Supabase (Login, Registro y CRUD Completo)

Este documento describe paso a paso cómo migrar este proyecto (`segundoParcialFlutter`) desde **DummyJSON + Dio** hacia **Supabase** (Auth + Base de datos PostgreSQL propia), implementando:

- **Autenticación real**: Inicio de sesión (**Login**), registro de usuarios (**Sign Up**), cierre de sesión y persistencia automática de sesión.
- **CRUD completo en PostgreSQL**:
  - **SELECT** (lectura paginada compatible con el scroll infinito actual).
  - **INSERT** (creación de productos).
  - **UPDATE** (edición de productos existentes).
  - **DELETE** (eliminación con confirmación).

> [!NOTE]
> Este archivo es únicamente una guía/plan de implementación. Ningún archivo `.dart` del proyecto ha sido modificado todavía.

---

## 1. Mapa de arquitectura: qué cambia y qué se conserva

| Componente | Estado actual (DummyJSON) | Estado objetivo (Supabase) |
| :--- | :--- | :--- |
| **Autenticación** | `TokenService.loginWithApi` + `FlutterSecureStorage` | `Supabase.instance.client.auth` (Login, Registro, Logout y persistencia automática de JWT) |
| **Base de datos** | `ApiService` con `Dio` y `AuthInterceptor` (`GET /products`, `POST /products/add`) | `SupabaseProductService` usando PostgREST (`select`, `insert`, `update`, `delete`) |
| **Gestión de estado** | `AuthNotifier` y `ProductsNotifier` (Riverpod) | Se conservan ambos notifiers, cambiando las llamadas de red por Supabase |
| **Navegación y UI** | `GoRouter`, `RouterNotifier`, `SplashScreen`, `Skeletonizer`, `PromoCarousel` | Se conservan intactos; solo se agregan modo **Registro** en `LoginScreen`, modo **Editar** en `CreateProductScreen` y botones **Editar/Eliminar** en las tarjetas |

```text
UI (LoginScreen, HomeScreen, Create/EditProductScreen)
        │
        ▼
Riverpod (authProvider, productsProvider)
        │
        ▼
Servicios Supabase (SupabaseProductService + supabase.auth)
        │
        ▼
Supabase Cloud (Auth + PostgreSQL + Row Level Security)
```

---

## 2. Configurar el proyecto y la base de datos en Supabase

### 2.1 Crear proyecto y obtener credenciales
1. Entra a [supabase.com](https://supabase.com) y crea un nuevo proyecto.
2. En el menú lateral ve a **Project Settings → API** (o **Connect**).
3. Copia estos dos valores:
   - **Project URL** (ej. `https://tuproyecto.supabase.co`)
   - **anon / public key** (clave pública para el cliente Flutter)

### 2.2 Crear la tabla `products` y políticas de seguridad (RLS)
Ve a **SQL Editor → New query** en tu panel de Supabase y ejecuta el siguiente script SQL:

```sql
-- 1. Crear tabla de productos vinculada al usuario autenticado
create table if not exists public.products (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  title text not null,
  price double precision not null check (price >= 0),
  description text not null,
  category text not null,
  image_url text not null default '',
  created_at timestamptz not null default now()
);

-- 2. Activar Row Level Security (obligatorio para proteger los datos)
alter table public.products enable row level security;

-- 3. Políticas CRUD (cada usuario gestiona sus propios productos)
create policy "Los usuarios pueden ver sus propios productos"
  on public.products for select
  to authenticated
  using (auth.uid() = user_id);

create policy "Los usuarios pueden insertar sus propios productos"
  on public.products for insert
  to authenticated
  with check (auth.uid() = user_id);

create policy "Los usuarios pueden actualizar sus propios productos"
  on public.products for update
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "Los usuarios pueden eliminar sus propios productos"
  on public.products for delete
  to authenticated
  using (auth.uid() = user_id);
```

> [!TIP]
> Si prefieres que **todos** los usuarios logueados vean todos los productos del catálogo (catálogo compartido), pero solo el creador pueda editar o borrar los suyos, cambia `using (auth.uid() = user_id)` en la política `for select` por `using (true)`.

### 2.3 Configurar Auth para pruebas rápidas (opcional)
Por defecto, Supabase pide confirmar el correo electrónico después de registrarse. Para probar el registro e ingreso inmediato en el parcial:
- Ve a **Authentication → Providers → Email** y desactiva **Confirm email** (recuerda guardar cambios).

---

## 3. Dependencias en `pubspec.yaml`

Instala el SDK oficial de Supabase para Flutter:

```bash
flutter pub add supabase_flutter
```

> [!IMPORTANT]
> `supabase_flutter` ya gestiona internamente el almacenamiento seguro de la sesión, el JWT, la renovación del token (`refreshToken`) y las cabeceras `Authorization: Bearer` en cada consulta. Una vez migrado todo, `dio`, `auth_interceptor.dart` y `token_service.dart` dejarán de ser necesarios (puedes eliminarlos en una limpieza final).

---

## 4. Archivo de configuración e inicialización

### 4.1 Crear `lib/config/supabase_config.dart`
Crea un archivo dedicado con placeholders para no regar las llaves por todo el código:

```dart
class SupabaseConfig {
  static const String url = 'https://TU-PROYECTO.supabase.co';
  static const String anonKey = 'TU-ANON-PUBLIC-KEY';
}
```

### 4.2 Inicializar Supabase en `lib/main.dart`
Convierte `main()` en `async` para inicializar Supabase antes de arrancar `ProviderScope`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  runApp(const ProviderScope(child: MainApp()));
}
```

---

## 5. Adaptar el modelo `Product` (`lib/models/product.dart`)

En PostgreSQL la columna de imagen será `image_url` y el `id` lo genera la base de datos automáticamente al hacer `INSERT`:

- **`fromJson`**: leer `json['image_url']` (manteniendo fallback a `image`/`thumbnail` si hace falta) y `json['id'] as int?`.
- **`toInsertJson()`** (o `toJson()` sin `id`): enviar `title`, `price`, `description`, `category`, `image_url`. No enviar `id` al insertar para que PostgreSQL asigne el autoincremental (`identity`). No hace falta enviar `user_id` porque la columna tiene `default auth.uid()`.
- **`copyWith(...)`**: útil para actualizar un producto en memoria o prellenar el formulario al editar.

---

## 6. Autenticación con Supabase Auth (Login + Registro)

### 6.1 Cambios en `lib/providers/auth_provider.dart`
El cliente `Supabase.instance.client.auth` reemplaza a `TokenService` y a `Dio`:

1. **Al iniciar la app (`_checkInitialAuth`)**:
   - Leer `final session = supabase.auth.currentSession;` y `final supaUser = supabase.auth.currentUser;`.
   - Si existe sesión, construir el modelo local `User` usando `supaUser.email` y `supaUser.userMetadata?['full_name']`.
   - Suscribirse opcionalmente a `supabase.auth.onAuthStateChange` para reaccionar si la sesión expira o se cierra.
2. **Iniciar sesión (`login(email, password)`)**:
   - Llamar `await supabase.auth.signInWithPassword(email: email, password: password);`.
   - Capturar `AuthException` (credenciales inválidas, email no confirmado) y errores de red (`SocketException` / `ClientException` -> *"No hay conexión a internet o el servidor no responde."*).
3. **Registrar usuario (`register(name, email, password)`)**:
   - Llamar:
     ```dart
     await supabase.auth.signUp(
       email: email,
       password: password,
       data: {'full_name': name},
     );
     ```
   - Si `res.session != null`, el usuario queda autenticado inmediatamente. Si está activada la confirmación por correo, mostrar mensaje indicando revisar el correo.
4. **Cerrar sesión (`logout()`)**:
   - Llamar `await supabase.auth.signOut();`.
   - Invalidar `ref.invalidate(productsProvider)` y limpiar `AuthState`.

### 6.2 Cambios en `lib/screens/login_screen.dart`
- Agregar un estado `bool _isRegisterMode = false;` con un botón para alternar entre **"Iniciar Sesión"** y **"Crear Cuenta"**.
- Cuando `_isRegisterMode == true`:
  - Mostrar un campo adicional para **Nombre completo**.
  - Validar que el campo de correo tenga formato de email (`@` y `.`), ya que Supabase Auth usa correo electrónico por defecto.
  - Subir la validación mínima de contraseña de **4** a **6 caracteres** (requisito mínimo por defecto de Supabase Auth).

### 6.3 Qué pasa con `lib/router/app_router.dart`
No requiere cambios estructurales: `RouterNotifier` ya escucha a `authProvider` y redirige automáticamente entre `/splash`, `/login` y `/home` cuando cambia `isAuthenticated`.

---

## 7. Servicio CRUD con Supabase (`lib/services/supabase_products_service.dart`)

Crear un nuevo servicio conectado a `Supabase.instance.client` con las 4 operaciones SQL:

### 7.1 SELECT (con paginación para scroll infinito)
```dart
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
```

### 7.2 INSERT
```dart
Future<Product> createProduct(Product product) async {
  final data = await _client
      .from('products')
      .insert(product.toJson()) // sin enviar 'id'
      .select()
      .single();

  return Product.fromJson(data);
}
```

### 7.3 UPDATE
```dart
Future<Product> updateProduct(Product product) async {
  final data = await _client
      .from('products')
      .update(product.toJson())
      .eq('id', product.id!)
      .select()
      .single();

  return Product.fromJson(data);
}
```

### 7.4 DELETE
```dart
Future<void> deleteProduct(int id) async {
  await _client
      .from('products')
      .delete()
      .eq('id', id);
}
```

> [!NOTE]
> Usar `.select().single()` después de `insert` y `update` hace que Supabase devuelva el registro recién guardado con su `id` y `created_at` reales generados por PostgreSQL.

---

## 8. Gestión de estado CRUD en `lib/providers/products_provider.dart`

Mantener `fetchInitial()` y `fetchMore()` (el scroll infinito sigue funcionando con `.range(skip, to)`), y añadir los métodos de mutación en `ProductsNotifier`:

- **`createProduct(Product product)`**: llama `INSERT` en el servicio y agrega el `Product` retornado (ya con `id` real de PostgreSQL) al inicio de `state.products`.
- **`updateProduct(Product product)`**: llama `UPDATE` en el servicio y reemplaza el ítem correspondiente en `state.products` usando su `id`.
- **`deleteProduct(int id)`**: llama `DELETE` en el servicio y remueve el producto de `state.products` (`where((p) => p.id != id)`).

---

## 9. Cambios en la interfaz (UI) para soportar Update y Delete

1. **Reutilizar `lib/screens/create_product_screen.dart` para Crear y Editar**:
   - Agregar parámetro opcional `final Product? productToEdit;`.
   - En `initState`, si `productToEdit != null`, prellenar `_titleController`, `_priceController`, `_descController`, `_imageController` y `_selectedCategory`.
   - Cambiar el título de la `AppBar` (`'Nuevo Producto'` vs `'Editar Producto'`) y el texto del botón (`'Crear Producto'` vs `'Guardar Cambios'`).
   - Al guardar, invocar `createProduct` o `updateProduct` según corresponda.

2. **Ruta de edición en `lib/router/app_router.dart`**:
   - Añadir `static const String editProduct = '/edit-product';` (o pasar `state.extra as Product?` a `CreateProductScreen(productToEdit: ...)`).

3. **Acciones en `lib/widgets/produc_card.dart` y `lib/screens/home_screen.dart`**:
   - Agregar un `PopupMenuButton` (o botones de lápiz / papelera) en cada `ProductCard`, o dentro del modal de detalles `_showProductDetails`:
     - **Editar**: navega a la pantalla de edición enviando el `Product`.
     - **Eliminar**: muestra un `AlertDialog` de confirmación (*"¿Eliminar este producto?"*) y, si el usuario confirma, llama a `ref.read(productsProvider.notifier).deleteProduct(product.id!)` mostrando un `SnackBar` de confirmación.

4. **Perfil y Drawer (`lib/screens/profile_screen.dart` y `lib/widgets/app_drawer.dart`)**:
   - Mostrar el nombre (`full_name` de `userMetadata`) y correo real de la cuenta creada en Supabase.

---

## 10. Orden recomendado de implementación y pruebas

1. **Supabase Dashboard**: crear proyecto, ejecutar SQL de tabla `products` + RLS y copiar `url` y `anonKey`.
2. **Dependencia e init**: instalar `supabase_flutter`, crear `supabase_config.dart` e inicializar en `main.dart`.
3. **Auth**: actualizar `auth_provider.dart` y `login_screen.dart` (Login + Registro). Probar crear un usuario y verificar que aparezca en **Authentication → Users**.
4. **CRUD Backend**: actualizar `product.dart`, crear `supabase_products_service.dart` y actualizar `products_provider.dart`.
5. **CRUD UI**: habilitar edición en `create_product_screen.dart` y botones Editar/Eliminar en `produc_card.dart` / `home_screen.dart`.
6. **Pruebas manuales finales**:
   - Registrar un usuario nuevo y verificar sesión persistente al reiniciar la app.
   - **INSERT**: crear 2 productos y comprobar que aparecen en **Table Editor → products** en Supabase.
   - **SELECT**: cerrar y abrir la app (o hacer pull-to-refresh) y confirmar que los productos se leen desde la base de datos.
   - **UPDATE**: editar título y precio de un producto y verificar el cambio en Supabase.
   - **DELETE**: eliminar un producto, confirmar el diálogo y verificar que desaparece tanto en la app como en Supabase.
   - **RLS**: iniciar sesión con un segundo usuario y confirmar que no ve/edita los productos del primer usuario.
   - **Sin internet**: apagar WiFi/datos y verificar que tanto Login como CRUD muestran un mensaje claro sin cerrar la app con error.

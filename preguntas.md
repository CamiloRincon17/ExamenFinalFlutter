# 🎓 Guía de Preguntas y Respuestas para la Sustentación del Proyecto
### Aplicación Flutter - Segundo Parcial

Este documento contiene las preguntas más probables que el profesor puede hacerte durante la sustentación, organizadas por temas clave, junto con las respuestas técnicas y conceptuales ideales.

---

## 📑 Índice
1. [Arquitectura y Estructura del Código](#1-arquitectura-y-estructura-del-código)
2. [Gestión de Estado con Riverpod](#2-gestión-de-estado-con-riverpod)
3. [Autenticación y Seguridad (JWT + FlutterSecureStorage)](#3-autenticación-y-seguridad-jwt--fluttersecurestorage)
4. [Navegación Reactiva con GoRouter](#4-navegación-reactiva-con-gorouter)
5. [Consumo de API con Dio y AuthInterceptor](#5-consumo-de-api-con-dio-y-authinterceptor)
6. [Paginación, Scroll Infinito y Creación de Productos](#6-paginación-scroll-infinito-y-creación-de-productos)
7. [Experiencia de Usuario (Skeletonizer, Manejo de Red y Temas)](#7-experiencia-de-usuario-skeletonizer-manejo-de-red-y-temas)

---

## 1. Arquitectura y Estructura del Código

### P1: ¿Qué patrón de arquitectura utilizaste en la aplicación?
> **Respuesta:**
> Se utilizó una **arquitectura en capas unidireccional y desacoplada**:
> 1. **Capa de Presentación (UI):** Pantallas en `lib/screens/` y componentes reutilizables en `lib/widgets/`. Son widgets declarativos que observan el estado.
> 2. **Capa de Estado (Providers / Notifiers):** En `lib/providers/`. Contiene la lógica de negocio (`AuthNotifier`, `ProductsNotifier`, `ThemeNotifier`) usando Riverpod.
> 3. **Capa de Servicios (Infraestructura / Red):** En `lib/services/`. `ApiService` y `TokenService` se encargan de comunicarse con la API externa y con el almacenamiento seguro.
> 4. **Capa de Dominio/Modelos:** En `lib/models/`. Modelos inmutables (`Product`, `User`) con serialización `fromJson` y `toJson`.
> 
> *Flujo de datos:* `UI ➔ Notifiers (Riverpod) ➔ Services (Dio / Storage) ➔ API / DB`.

### P2: ¿Por qué cada pantalla está en un archivo separado dentro de `lib/screens/`?
> **Respuesta:**
> Por el principio de **Responsabilidad Única (SRP)** y mantenibilidad. Separar pantallas como `ProfileScreen`, `AboutScreen` y `CreateProductScreen` evita tener archivos monolíticos ("God Classes"), facilita la reutilización mediante rutas nombradas en `GoRouter`, y permite que el árbol de widgets se reconstruya únicamente en la pantalla que sufre cambios.

---

## 2. Gestión de Estado con Riverpod

### P3: ¿Por qué usas Riverpod en lugar del paquete tradicional `Provider` o `setState`?
> **Respuesta:**
> 1. **Seguridad en tiempo de compilación:** Riverpod no depende del `BuildContext` para leer providers, eliminando errores clásicos en tiempo de ejecución como `ProviderNotFoundException`.
> 2. **Ciclo de vida automático:** Permite invalidar y refrescar el estado limpiamente (por ejemplo, con `ref.invalidate(productsProvider)` al cerrar sesión).
> 3. **Manejo nativo de asincronía:** `AsyncNotifierProvider` maneja estados asíncronos (`AsyncLoading`, `AsyncData`, `AsyncError`) sin necesidad de variables booleanas redundantes.
> 4. **No requiere `hide Consumer`:** Evita colisiones de nombres entre paquetes y unifica todo el manejo reactivo bajo la misma biblioteca.

### P4: ¿Cómo está estructurado el estado de los productos en `productsProvider`?
> **Respuesta:**
> Se utiliza un `Notifier<ProductsState>`. La clase `ProductsState` es inmutable y almacena:
> - `products`: Lista de productos actuales.
> - `isLoading`: Booleano para la carga inicial (activa los skeletons).
> - `isLoadingMore`: Booleano para la paginación al final del scroll.
> - `hasMore`: Indica si quedan más elementos en la API.
> - `hasLoadMoreError`: Booleano para mostrar el botón "Reintentar" al final si falla una página adicional.
> - `errorMessage`: Mensaje de error para la vista principal si no hay conexión.

---

## 3. Autenticación y Seguridad (JWT + FlutterSecureStorage)

### P5: ¿Cómo funciona el inicio de sesión y qué tipo de token se genera?
> **Respuesta:**
> El login se conecta mediante una petición `POST` a la API de **DummyJSON** (`https://dummyjson.com/auth/login`). Si las credenciales son válidas (ej. usuario `emilys` / contraseña `emilyspass`), la API devuelve un token **JWT (JSON Web Token)** real firmado, junto con los datos del perfil (nombre, correo y avatar).

### P6: ¿Dónde se almacena el token y por qué usamos `FlutterSecureStorage`?
> **Respuesta:**
> Se almacena exclusivamente bajo la clave `'token'` usando `FlutterSecureStorage`.
> - En plataformas móviles (Android/iOS), cifra los datos usando el **Android KeyStore** o el **iOS Keychain**.
> - En Web, guarda los datos en el LocalStorage bajo el namespace encriptado `FlutterSecureStorage.token`.
> - Se garantiza que no queden datos sensibles en texto plano ni claves redundantes.

### P7: ¿Qué pasa cuando el usuario recarga la página (F5)? ¿Por qué no lo expulsa?
> **Respuesta:**
> Al iniciar la app, `AuthNotifier` ejecuta su método `build()` que llama a `_checkInitialAuth()`. Este lee el token guardado en `FlutterSecureStorage`:
> - Si existe un token y no ha expirado, reconstruye el objeto `User` directamente desde el payload del JWT (incluyendo nombre completo, correo y avatar) y el router mantiene al usuario en `/home`.
> - Si el usuario eliminó el token manualmente en las DevTools de Chrome o el token expiró, la sesión queda nula y el router lo redirige a `/login`.

### P8: ¿Cómo se maneja la expiración del token?
> **Respuesta:**
> En `TokenService.getUserFromToken`, se decodifica el payload en base64 del JWT y se revisa el campo numérico **`exp`** (timestamp de expiración Unix). Si `DateTime.now()` supera esa fecha:
> 1. El método detecta que está vencido y retorna `null`.
> 2. `_checkInitialAuth()` borra el token viejo de `FlutterSecureStorage`.
> 3. El usuario es enviado al login para renovar sus credenciales.

---

## 4. Navegación Reactiva con GoRouter

### P9: ¿Cómo funciona la protección de rutas (Route Guards)?
> **Respuesta:**
> En `lib/router/app_router.dart`, el método `redirect` inspecciona en cada navegación el estado de autenticación:
> - Si el usuario **no está autenticado** y la ruta no es `/login`, retorna `/login`.
> - Si el usuario **ya está autenticado** e intenta entrar a `/login` o `/splash`, lo redirige automáticamente a `/home`.
> - En cualquier otro caso, retorna `null`, permitiendo la navegación normal.

### P10: ¿Por qué se creó un `RouterNotifier` en lugar de hacer `ref.watch(authProvider)` dentro de `routerProvider`?
> **Respuesta:**
> **Es una de las decisiones de diseño más importantes:**
> Si hiciéramos `ref.watch(authProvider)` dentro de `Provider<GoRouter>`, cada cambio en el estado de autenticación (por ejemplo, cuando se pulsa el botón y pasa a `isLoading: true`) destruiría y volvería a instanciar todo el `GoRouter`. Eso resetearía los controladores de texto, reiniciaría la pantalla y causaría parpadeos.
> Con `RouterNotifier` (un `ChangeNotifier` conectado a `refreshListenable`), el `GoRouter` **se crea una sola vez** y solo se le avisa que vuelva a evaluar la función de redirección cuando el estado cambie.

### P11: ¿Para qué sirve la pantalla `/splash` como `initialLocation`?
> **Respuesta:**
> Evita el "flash" visual de la pantalla principal. Mientras `authProvider` lee de forma asíncrona el almacenamiento seguro en el arranque, la app permanece en `/splash` mostrando un indicador limpio. Una vez resuelto el token, redirige de forma fluida a `/home` o `/login`.

---

## 5. Consumo de API con Dio y AuthInterceptor

### P12: ¿Por qué se migró de `http` a `Dio`?
> **Respuesta:**
> 1. **Interceptores:** Permite centralizar la inyección de headers (`Authorization: Bearer <token>`) y la captura de errores en un solo lugar.
> 2. **Decodificación automática:** Dio parsea automáticamente el JSON de entrada y salida sin llamar manualmente a `jsonEncode` o `jsonDecode`.
> 3. **Manejo tipado de errores:** Lanza excepciones `DioException` estructuradas con códigos de estado, timeouts y tipos de error de red.
> 4. **Configuración global:** `baseUrl` y tiempos de espera (`connectTimeout`, `receiveTimeout`) se definen una única vez en `BaseOptions`.

### P13: ¿Cómo funciona el `AuthInterceptor`? Explica `onRequest` y `onError`.
> **Respuesta:**
> - **`onRequest`:** Se ejecuta antes de que cualquier petición salga a la red. Lee el token de `FlutterSecureStorage` y, si existe, añade la cabecera `options.headers['Authorization'] = 'Bearer $token'`. De esta forma, ningún servicio tiene que añadir el token a mano.
> - **`onError`:** Intercepta cualquier respuesta errónea:
>   - Si el código HTTP es **401 (Unauthorized)**, invoca el callback `onUnauthorized`, el cual ejecuta `authProvider.notifier.logout()`, cerrando la sesión reactivamente.
>   - Traduce los errores técnicos de red (timeouts, sin internet, 404, 500) a mensajes claros en español amigables para el usuario.

### P14: ¿Por qué el login usa un cliente de Dio separado sin interceptor?
> **Respuesta:**
> Porque al momento de hacer login el usuario aún no tiene un token guardado; inyectar el header de autorización en el endpoint de autenticación sería redundante o podría causar conflictos con la API. Además, evita dependencias circulares en la inyección de dependencias.

---

## 6. Paginación, Scroll Infinito y Creación de Productos

### P15: ¿Cómo funciona la paginación de 10 en 10?
> **Respuesta:**
> DummyJSON soporta los query parameters `limit` y `skip`.
> 1. En la carga inicial se pide `limit=10&skip=0`.
> 2. En `HomeScreen`, un `ScrollController` monitorea la posición del scroll (`_scrollController.position.pixels >= maxScrollExtent - 250`).
> 3. Al acercarse al final, llama a `fetchMore()`.
> 4. La siguiente petición se hace con el nuevo `skip`, concatenando los nuevos productos a la lista existente.

### P16: ¿Por qué se usa una variable `_apiSkip` separada en lugar de `products.length`?
> **Respuesta:**
> Porque la API de DummyJSON (`/products/add`) **simula** la creación del producto pero no lo persiste en su base de datos remota. Para que el usuario vea el producto que acaba de crear, lo insertamos localmente al inicio de la lista con `addProductLocally`.
> Si usáramos `skip = products.length`, al tener 1 producto local añadido la lista tendría 11 elementos, por lo que la siguiente petición pediría `skip=11`, **saltándose el producto #10 real de la API**.
> Al tener `_apiSkip` como contador independiente, la paginación remota nunca se desfasa.

### P17: ¿Qué pasa si la pantalla es muy grande o la lista inicial no llena la pantalla?
> **Respuesta:**
> Se implementó el método `_checkIfNeedsMoreContent()` en `HomeScreen`, que mediante `addPostFrameCallback` revisa si `maxScrollExtent <= 50`. Si el contenido no llena la pantalla para habilitar el scroll, dispara automáticamente la carga de los siguientes productos.

---

## 7. Experiencia de Usuario (Skeletonizer, Manejo de Red y Temas)

### P18: ¿Qué es `Skeletonizer` y cómo se implementó?
> **Respuesta:**
> Es una librería que convierte la estructura real de los widgets en placeholders tipo "hueso" con efecto de brillo (shimmer) mientras los datos se descargan:
> - **Carga inicial:** Muestra 6 tarjetas esqueleto mientras la primera página descarga.
> - **Scroll infinito:** Cuando se están cargando los siguientes 10 productos, coloca un widget esqueleto al final de la lista.

### P19: ¿Cómo responde la app si el usuario apaga el internet al intentar iniciar sesión?
> **Respuesta:**
> `TokenService.loginWithApi` lanza un `DioException` de tipo `connectionError` o `connectionTimeout`. `AuthNotifier.login` detecta que no fue un error de credenciales (`badResponse`), y retorna:
> > *"No hay conexión a internet o el servidor no responde."*
> 
> En la pantalla de login, la interfaz detecta este mensaje y muestra un SnackBar con el icono de **WiFi apagado** (`Icons.wifi_off_rounded`).

### P20: ¿Cómo funciona el cambio de tema (Claro / Oscuro)?
> **Respuesta:**
> Está manejado por `ThemeNotifier` (`Notifier<bool>`) en `lib/providers/theme_provider.dart`:
> - El estado es un booleano (`false` = Claro, `true` = Oscuro).
> - La raíz de la app (`MainApp`) escucha `themeProvider` con `ref.watch` y actualiza la propiedad `themeMode` de `MaterialApp.router`.
> - Se puede cambiar tanto desde el botón del `AppBar` en `HomeScreen` como desde el `SwitchListTile` en el `AppDrawer`.

### P21: ¿Cómo se garantiza que el `RefreshIndicator` (Pull-to-refresh) funcione si la pantalla tiene un error de red?
> **Respuesta:**
> Envolver una columna fija en un `RefreshIndicator` no funciona porque necesita un widget con scroll. Por eso, en el estado de error y en el estado de lista vacía, el contenido está dentro de un `ListView` con `physics: AlwaysScrollableScrollPhysics()`, permitiendo al usuario deslizar hacia abajo para reintentar la conexión en cualquier momento.

---

### 💡 Consejo final para la sustentación:
Demuestra siempre la relación **UI ➔ Provider ➔ Servicio ➔ API**. Si te piden modificar o explicar un flujo, usa la consola de DevTools de Chrome (pestaña *Network* y *Application > Local Storage*) para mostrar cómo viajan las cabeceras `Authorization: Bearer` y cómo se persiste la sesión.


# Inventario de Repuestos para Motocicletas

Aplicación Flutter para administrar repuestos de motocicletas con autenticación y base de datos en Supabase.

## Funcionalidades

- Registro, inicio y cierre de sesión con Supabase Auth.
- Persistencia automática de sesión.
- Inventario por usuario protegido con Row Level Security (RLS).
- Crear, consultar, editar y eliminar repuestos.
- Registro de precio, categoría, descripción, imagen opcional y cantidad en existencia.
- Paginación y scroll infinito.
- Temas claro y oscuro.

## Configuración

1. Reemplaza la URL y la clave pública de Supabase en `lib/config/supabase_config.dart`.
2. Ejecuta el contenido de `supabase_setup.sql` desde **SQL Editor** en tu proyecto Supabase. Se puede ejecutar de nuevo para aplicar cambios de esquema y políticas.
3. Desde la app, crea una cuenta o inicia sesión.
4. Ejecuta `supabase_setup.sql` una segunda vez después de crear la cuenta para cargar los 10 repuestos de ejemplo con imágenes. Los datos se agregan solo una vez por usuario.
5. Ejecuta `flutter pub get` y luego `flutter run`.

La tabla de base de datos se llama `public.products` por compatibilidad con la migración existente; sus registros representan repuestos de motocicleta.

# Supabase: Inventario de repuestos para motocicletas

La app usa Supabase Auth para las cuentas y PostgreSQL para guardar el inventario. Cada repuesto tiene nombre, categoría, descripción, precio, cantidad disponible e imagen opcional.

## Configuración de Supabase

1. Crea un proyecto en [supabase.com](https://supabase.com).
2. Copia el **Project URL** y la clave pública (**publishable** o `anon`) en `lib/config/supabase_config.dart`.
3. En el mismo proyecto, abre **SQL Editor → New query**.
4. Copia y ejecuta todo el archivo [`supabase_setup.sql`](supabase_setup.sql). El script crea `public.products`, añade la columna `quantity` si la tabla ya existía, configura RLS y concede a `authenticated` los permisos SQL necesarios. Es seguro volverlo a ejecutar.
5. Comprueba en **Table Editor** que existe `public.products`.
6. Si quieres cargar productos de ejemplo, ejecuta otra vez [`supabase_setup.sql`](supabase_setup.sql) después de crear al menos una cuenta. El bloque final agrega 10 repuestos con precio, descripción, categoría, cantidad e imagen a cada usuario existente. No duplica productos con el mismo nombre.

Si acabas de aplicar cambios de esquema y PostgREST sigue sin reconocer una columna o tabla, ejecuta:

```sql
NOTIFY pgrst, 'reload schema';
```

### Seguridad (RLS)

RLS está habilitado. Los permisos `GRANT` habilitan las operaciones SQL para el rol autenticado y las políticas RLS limitan cada operación a los repuestos propios. La columna `user_id` se asigna desde `auth.uid()`; la app no debe enviarla manualmente.

### Autenticación

La app permite registrar e iniciar sesión con correo y contraseña. Supabase puede requerir confirmación de correo. Si desactivas esa opción después de crear un usuario que quedó sin confirmar, elimina ese usuario pendiente en **Authentication → Users** y regístralo de nuevo.

## Modelo de inventario

La tabla conserva el nombre `products` para mantener compatibilidad con el CRUD existente:

| Columna | Tipo | Uso |
| --- | --- | --- |
| `id` | `bigint` | Identificador generado por PostgreSQL |
| `user_id` | `uuid` | Usuario propietario; protegido por RLS |
| `title` | `text` | Nombre del repuesto |
| `category` | `text` | Motor, frenos, transmisión, etc. |
| `description` | `text` | Detalles del repuesto |
| `price` | `double precision` | Precio, debe ser mayor o igual a cero |
| `quantity` | `integer` | Existencias, debe ser mayor o igual a cero |
| `image_url` | `text` | URL opcional de imagen |
| `created_at` | `timestamptz` | Fecha de registro |

## Funcionalidades

- Registro, inicio y cierre de sesión con persistencia automática.
- Consulta paginada y scroll infinito.
- Registrar repuestos.
- Editar datos y existencias.
- Eliminar repuestos con confirmación.
- Aislamiento de inventarios por usuario mediante RLS.

## Pruebas recomendadas

1. Registra o inicia sesión.
2. Crea un repuesto con precio y cantidad inicial.
3. Confirma que aparece en la app y en **Table Editor → products**.
4. Edita su cantidad y confirma el cambio.
5. Elimínalo y verifica que ya no aparece.
6. Inicia sesión con otro usuario y comprueba que no puede ver el inventario del primero.

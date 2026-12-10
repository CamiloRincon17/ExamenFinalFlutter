create table if not exists public.products (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  title text not null,
  price double precision not null check (price >= 0),
  description text not null,
  category text not null,
  image_url text not null default '',
  quantity integer not null default 0 check (quantity >= 0),
  created_at timestamptz not null default now()
);

alter table public.products
  add column if not exists quantity integer not null default 0 check (quantity >= 0);

alter table public.products enable row level security;

drop policy if exists "Los usuarios pueden ver sus propios productos"
  on public.products;
create policy "Los usuarios pueden ver sus propios productos"
  on public.products for select
  to authenticated
  using (auth.uid() = user_id);

drop policy if exists "Los usuarios pueden insertar sus propios productos"
  on public.products;
create policy "Los usuarios pueden insertar sus propios productos"
  on public.products for insert
  to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "Los usuarios pueden actualizar sus propios productos"
  on public.products;
create policy "Los usuarios pueden actualizar sus propios productos"
  on public.products for update
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Los usuarios pueden eliminar sus propios productos"
  on public.products;
create policy "Los usuarios pueden eliminar sus propios productos"
  on public.products for delete
  to authenticated
  using (auth.uid() = user_id);

grant select, insert, update, delete
  on table public.products
  to authenticated;

grant usage, select
  on sequence public.products_id_seq
  to authenticated;

-- Datos de ejemplo: se agregan una sola vez a cada usuario que ya exista.
-- Ejecuta este bloque despues de crear al menos una cuenta en Authentication.
do $$
declare
  v_user record;
  v_seed record;
begin
  for v_user in
    select id from auth.users
  loop
    for v_seed in
      select *
      from (
        values
          ('Aceite 20W-50 para motor', 28900.00::double precision, 'Aceite mineral para motor de motocicleta, presentacion de 1 litro.', 'Lubricantes y filtros', 'https://images.unsplash.com/photo-1486262715619-67b85e0b08d3?auto=format&fit=crop&w=900&q=80', 18),
          ('Kit de frenos delantero', 185000.00::double precision, 'Pastillas de freno delanteras compatibles con motocicletas de uso urbano.', 'Frenos', 'https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=900&q=80', 12),
          ('Bateria 12V libre de mantenimiento', 145000.00::double precision, 'Bateria sellada de 12 voltios para arranque y luces, lista para instalar.', 'Sistema eléctrico', 'https://images.unsplash.com/photo-1591637333184-19aa84b3e01f?auto=format&fit=crop&w=900&q=80', 8),
          ('Llanta trasera 130/70-17', 320000.00::double precision, 'Neumatico trasero 130/70-17 con buen agarre para carretera y ciudad.', 'Llantas y neumáticos', 'https://images.unsplash.com/photo-1568772585407-9361f9bf3a87?auto=format&fit=crop&w=900&q=80', 6),
          ('Filtro de aire deportivo', 42000.00::double precision, 'Filtro lavable de alto flujo que ayuda a mantener limpia la admision de aire.', 'Lubricantes y filtros', 'https://images.unsplash.com/photo-1558981852-426c6c22a060?auto=format&fit=crop&w=900&q=80', 15),
          ('Cadena de transmision 428', 68000.00::double precision, 'Cadena 428 reforzada con eslabones resistentes para transmision diaria.', 'Transmisión', 'https://images.unsplash.com/photo-1558980664-10ea361bef5c?auto=format&fit=crop&w=900&q=80', 10),
          ('Amortiguador trasero ajustable', 210000.00::double precision, 'Amortiguador trasero con precarga ajustable para mejorar estabilidad y comodidad.', 'Suspensión', 'https://images.unsplash.com/photo-1558981359-219d6364c9c8?auto=format&fit=crop&w=900&q=80', 5),
          ('Bobina de encendido', 95000.00::double precision, 'Bobina que produce la chispa necesaria para el encendido de la mezcla.', 'Sistema eléctrico', 'https://images.unsplash.com/photo-1580274455191-1c62238fa333?auto=format&fit=crop&w=900&q=80', 9),
          ('Casco integral homologado', 275000.00::double precision, 'Casco integral con ventilacion, visor resistente y terminacion interior acolchada.', 'Accesorios', 'https://images.unsplash.com/photo-1492144534655-ae79c964c9d7?auto=format&fit=crop&w=900&q=80', 7),
          ('Guantes resistentes para moto', 59000.00::double precision, 'Guantes con refuerzos en nudillos y palma para una conduccion mas segura.', 'Accesorios', 'https://images.unsplash.com/photo-1503736334956-4c8f8e92946d?auto=format&fit=crop&w=900&q=80', 20)
      ) as seed(title, price, description, category, image_url, quantity)
    loop
      insert into public.products (
        user_id,
        title,
        price,
        description,
        category,
        image_url,
        quantity
      )
      select
        v_user.id,
        v_seed.title,
        v_seed.price,
        v_seed.description,
        v_seed.category,
        v_seed.image_url,
        v_seed.quantity
      where not exists (
        select 1
        from public.products
        where user_id = v_user.id
          and title = v_seed.title
      );
    end loop;
  end loop;
end $$;

notify pgrst, 'reload schema';

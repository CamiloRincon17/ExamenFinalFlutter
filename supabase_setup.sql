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

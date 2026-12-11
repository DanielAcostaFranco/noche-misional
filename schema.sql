-- Mapa Misional: tabla, permisos y carpeta de selfies
create table if not exists public.mapa_misional (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  nombre text not null check (char_length(nombre) between 1 and 80),
  mision text not null check (char_length(mision) between 1 and 120),
  lugar text check (char_length(lugar) <= 160),
  lat double precision not null check (lat between -90 and 90),
  lng double precision not null check (lng between -180 and 180),
  frase text check (char_length(frase) <= 280),
  foto_path text check (char_length(foto_path) <= 200),
  visible boolean not null default true
);

alter table public.mapa_misional enable row level security;

create policy "todos ven las entradas visibles" on public.mapa_misional
  for select to anon, authenticated using (visible);

create policy "cualquiera puede registrarse" on public.mapa_misional
  for insert to anon, authenticated with check (visible);

alter publication supabase_realtime add table public.mapa_misional;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('selfies', 'selfies', true, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

create policy "cualquiera sube su selfie" on storage.objects
  for insert to anon, authenticated with check (bucket_id = 'selfies');

-- Admin: quitar o restaurar registros del mapa con una clave.
-- Solo se guarda el hash sha256 de la clave, en un esquema que la API no expone.
create schema if not exists privado;
revoke all on schema privado from public, anon, authenticated;
create table if not exists privado.admin (clave_hash text not null);
-- insert into privado.admin values ('<sha256 de la clave>');

-- Con registro null solo comprueba la clave.
create or replace function public.admin_mapa(clave text, registro uuid default null, mostrar boolean default false)
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from privado.admin
                 where clave_hash = encode(sha256(convert_to(clave, 'UTF8')), 'hex')) then
    perform pg_sleep(0.5);
    return false;
  end if;
  if registro is null then return true; end if;
  update public.mapa_misional set visible = mostrar where id = registro;
  return found;
end $$;
revoke all on function public.admin_mapa(text, uuid, boolean) from public;
grant execute on function public.admin_mapa(text, uuid, boolean) to anon, authenticated;

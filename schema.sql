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

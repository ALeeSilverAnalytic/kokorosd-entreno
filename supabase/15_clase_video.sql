-- Kokorosd Entreno · Vídeos explicados de clase (se ven solo dentro de la app; los archivos están en Drive)
create table if not exists public.clase_video (
  id text primary key,                       -- id del archivo en Drive
  nombre text not null,
  fecha date not null,                       -- fecha de la clase
  activo boolean not null default true,
  creado timestamptz not null default now()
);
alter table public.clase_video enable row level security;
drop policy if exists "leen socios activos" on public.clase_video;
drop policy if exists "maestro escribe" on public.clase_video;
create policy "leen socios activos" on public.clase_video for select to authenticated using (public.es_activo());
create policy "maestro escribe" on public.clase_video for all to authenticated using (public.es_maestro()) with check (public.es_maestro());
grant select, insert, update, delete on public.clase_video to authenticated;

-- Ajustes solo visibles para el maestro (guarda aquí la dirección del script de Drive, así no va al repositorio público)
create table if not exists public.ajuste_maestro (
  clave text primary key,
  valor text not null
);
alter table public.ajuste_maestro enable row level security;
drop policy if exists "solo maestro" on public.ajuste_maestro;
create policy "solo maestro" on public.ajuste_maestro for all to authenticated using (public.es_maestro()) with check (public.es_maestro());
grant select, insert, update, delete on public.ajuste_maestro to authenticated;

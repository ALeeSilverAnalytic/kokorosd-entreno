-- Kokorosd Entreno · Foro de la escuela e hilo directo alumno ↔ maestro
-- FORO: todos los socios activos leen y escriben (se ve solo el alias). El maestro oculta mensajes y silencia.
create table if not exists public.foro_mensaje (
  id uuid primary key default gen_random_uuid(),
  autor_id uuid not null references public.perfil(id) on delete cascade,
  alias text not null default '',
  rol text not null default 'alumno',
  texto text not null check (char_length(btrim(texto)) between 1 and 1000),
  oculto boolean not null default false,
  creado timestamptz not null default now()
);
create index if not exists foro_mensaje_creado on public.foro_mensaje (creado desc);

create table if not exists public.foro_silencio (
  alumno_id uuid primary key references public.perfil(id) on delete cascade,
  creado timestamptz not null default now()
);

-- Rellena alias y rol desde el perfil y limita el ritmo (máx. 6 mensajes por minuto y autor)
create or replace function public.foro_antes_insert() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  select alias, rol into new.alias, new.rol from public.perfil where id = new.autor_id;
  if (select count(*) from public.foro_mensaje where autor_id = new.autor_id and creado > now() - interval '1 minute') >= 6 then
    raise exception 'Demasiado rápido: espera un momento.';
  end if;
  return new;
end $$;
drop trigger if exists foro_antes_insert on public.foro_mensaje;
create trigger foro_antes_insert before insert on public.foro_mensaje for each row execute function public.foro_antes_insert();

alter table public.foro_mensaje enable row level security;
alter table public.foro_silencio enable row level security;
drop policy if exists "foro lee" on public.foro_mensaje;
drop policy if exists "foro escribe" on public.foro_mensaje;
drop policy if exists "foro modera" on public.foro_mensaje;
create policy "foro lee" on public.foro_mensaje for select to authenticated
  using (public.es_activo() and (not oculto or public.es_maestro()));
create policy "foro escribe" on public.foro_mensaje for insert to authenticated
  with check (public.es_activo() and autor_id = auth.uid() and not oculto
              and not exists (select 1 from public.foro_silencio s where s.alumno_id = auth.uid()));
create policy "foro modera" on public.foro_mensaje for all to authenticated
  using (public.es_maestro()) with check (public.es_maestro());
drop policy if exists "silencio ve el suyo" on public.foro_silencio;
drop policy if exists "silencio maestro" on public.foro_silencio;
create policy "silencio ve el suyo" on public.foro_silencio for select to authenticated using (alumno_id = auth.uid() or public.es_maestro());
create policy "silencio maestro" on public.foro_silencio for all to authenticated using (public.es_maestro()) with check (public.es_maestro());
grant select, insert, update, delete on public.foro_mensaje, public.foro_silencio to authenticated;

-- HILO DIRECTO: cada alumno tiene un hilo con el maestro (alumno_id = dueño del hilo)
create table if not exists public.mensaje_directo (
  id uuid primary key default gen_random_uuid(),
  alumno_id uuid not null references public.perfil(id) on delete cascade,
  autor_id uuid not null references public.perfil(id) on delete cascade,
  texto text not null check (char_length(btrim(texto)) between 1 and 1000),
  leido boolean not null default false,
  creado timestamptz not null default now()
);
create index if not exists mensaje_directo_hilo on public.mensaje_directo (alumno_id, creado);
alter table public.mensaje_directo enable row level security;
drop policy if exists "hilo lee" on public.mensaje_directo;
drop policy if exists "hilo escribe" on public.mensaje_directo;
create policy "hilo lee" on public.mensaje_directo for select to authenticated
  using (public.es_activo() and (alumno_id = auth.uid() or public.es_maestro()));
create policy "hilo escribe" on public.mensaje_directo for insert to authenticated
  with check (public.es_activo() and autor_id = auth.uid() and (alumno_id = auth.uid() or public.es_maestro()));
grant select, insert on public.mensaje_directo to authenticated;

-- Marca como leídos los mensajes que recibe quien llama (alumno: los del maestro; maestro: los del alumno indicado)
create or replace function public.marcar_hilo_leido(p_alumno uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if public.es_maestro() then
    update public.mensaje_directo set leido = true where alumno_id = p_alumno and autor_id = alumno_id and not leido;
  elsif p_alumno = auth.uid() then
    update public.mensaje_directo set leido = true where alumno_id = auth.uid() and autor_id <> alumno_id and not leido;
  end if;
end $$;
revoke execute on function public.marcar_hilo_leido(uuid) from public, anon;
grant execute on function public.marcar_hilo_leido(uuid) to authenticated;

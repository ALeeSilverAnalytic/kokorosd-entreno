-- Kokorosd Entreno · Quién ha leído cada mensaje del foro (solo lo ve el maestro)
create table if not exists public.foro_lectura (
  mensaje_id uuid not null references public.foro_mensaje(id) on delete cascade,
  usuario_id uuid not null references public.perfil(id) on delete cascade,
  leido_en timestamptz not null default now(),
  primary key (mensaje_id, usuario_id)
);
alter table public.foro_lectura enable row level security;
drop policy if exists "lectura maestro" on public.foro_lectura;
create policy "lectura maestro" on public.foro_lectura for select to authenticated using (public.es_maestro());
grant select on public.foro_lectura to authenticated;

-- Cada socio registra la primera vez que ve un mensaje ajeno (los alumnos no pueden leer esta tabla)
create or replace function public.foro_marcar_leidos(p_ids uuid[]) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.es_activo() then return; end if;
  insert into public.foro_lectura (mensaje_id, usuario_id)
  select m.id, auth.uid() from public.foro_mensaje m
  where m.id = any(p_ids) and m.autor_id <> auth.uid() and not m.oculto
  on conflict do nothing;
end $$;
revoke execute on function public.foro_marcar_leidos(uuid[]) from public, anon;
grant execute on function public.foro_marcar_leidos(uuid[]) to authenticated;

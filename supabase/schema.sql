-- ============================================================
-- Ori Nails · Esquema de Supabase (Turnos + Privacidad RLS)
-- Pegá y ejecutá todo este archivo una sola vez en:
-- Supabase Dashboard → SQL Editor → New query → Run
-- ============================================================

-- 1. Tabla privada de turnos (solo accesible por la dueña autenticada)
create table if not exists public.turnos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  fecha date not null,
  hora_inicio time not null,
  duracion_min integer not null check (duracion_min >= 15 and duracion_min <= 720),
  clienta text not null check (char_length(trim(clienta)) > 0),
  servicio text not null check (char_length(trim(servicio)) > 0),
  notas text default '',
  created_at timestamptz not null default now()
);

create index if not exists idx_turnos_fecha_hora
  on public.turnos (fecha, hora_inicio);

-- 2. Permisos y seguridad por fila (RLS): nadie público puede leer ni escribir la tabla
grant usage on schema public to authenticated;
revoke all on table public.turnos from public, anon;
grant select, insert, update, delete on table public.turnos to authenticated;

alter table public.turnos enable row level security;

drop policy if exists "turnos_owner_all" on public.turnos;
create policy "turnos_owner_all"
  on public.turnos
  for all
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- 3. Función pública que SOLO devuelve rangos ocupados (sin nombres ni servicios)
create or replace function public.obtener_horarios_ocupados(
  p_desde date,
  p_hasta date
)
returns table (
  fecha date,
  hora_inicio time,
  duracion_min integer
)
language sql
security definer
set search_path = public
as $$
  select t.fecha, t.hora_inicio, t.duracion_min
  from public.turnos t
  where t.fecha between p_desde and p_hasta
  order by t.fecha, t.hora_inicio;
$$;

revoke all on function public.obtener_horarios_ocupados(date, date) from public;
grant execute on function public.obtener_horarios_ocupados(date, date) to anon, authenticated;

-- ============================================================
-- Ori Nails · Esquema completo de Supabase
-- (Turnos privados + Disponibilidad por rango + Privacidad RLS)
-- Es seguro volver a ejecutarlo completo en:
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

-- Permisos + RLS para turnos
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

-- 2. Tabla de disponibilidad publicada (horarios abiertos que la dueña genera en bloque)
create table if not exists public.disponibilidad (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  fecha date not null,
  hora_inicio time not null,
  duracion_slot_min integer not null default 120 check (duracion_slot_min >= 15 and duracion_slot_min <= 480),
  created_at timestamptz not null default now(),
  unique (user_id, fecha, hora_inicio)
);

create index if not exists idx_disponibilidad_fecha_hora
  on public.disponibilidad (fecha, hora_inicio);

revoke all on table public.disponibilidad from public, anon;
grant select, insert, update, delete on table public.disponibilidad to authenticated;

alter table public.disponibilidad enable row level security;

drop policy if exists "disponibilidad_owner_all" on public.disponibilidad;
create policy "disponibilidad_owner_all"
  on public.disponibilidad
  for all
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- 3. Función pública anterior (se mantiene por compatibilidad)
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

-- 4. Función pública completa: devuelve horarios publicados + rangos ocupados
-- (NUNCA devuelve nombres de clientas, servicios ni notas)
create or replace function public.obtener_agenda_publica(
  p_desde date,
  p_hasta date
)
returns jsonb
language sql
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'disponibles', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'fecha', d.fecha,
          'hora_inicio', d.hora_inicio,
          'duracion_slot_min', d.duracion_slot_min
        )
        order by d.fecha, d.hora_inicio
      )
      from public.disponibilidad d
      where d.fecha between p_desde and p_hasta
    ), '[]'::jsonb),
    'ocupados', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'fecha', t.fecha,
          'hora_inicio', t.hora_inicio,
          'duracion_min', t.duracion_min
        )
        order by t.fecha, t.hora_inicio
      )
      from public.turnos t
      where t.fecha between p_desde and p_hasta
    ), '[]'::jsonb)
  );
$$;

revoke all on function public.obtener_agenda_publica(date, date) from public;
grant execute on function public.obtener_agenda_publica(date, date) to anon, authenticated;

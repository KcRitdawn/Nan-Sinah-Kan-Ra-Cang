-- Coming To You: Supabase Free-plan starter schema
-- Create exactly two driver users in Supabase Auth. There is intentionally no sign-up UI.

create extension if not exists pgcrypto;

create table if not exists public.trips (
  id uuid primary key default gen_random_uuid(),
  driver_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'not_started' check (status in ('not_started','active','paused','completed')),
  current_lat double precision,
  current_lng double precision,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table if not exists public.stops (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  owner_name text not null,
  address text not null,
  latitude double precision,
  longitude double precision,
  stop_order integer not null,
  status text not null default 'waiting' check (status in ('waiting','next','active','completed')),
  eta_minutes integer,
  distance_miles numeric(8,2),
  note text,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

alter table public.trips enable row level security;
alter table public.stops enable row level security;

create policy "drivers read their trips" on public.trips for select to authenticated using (driver_id = auth.uid());
create policy "drivers insert their trips" on public.trips for insert to authenticated with check (driver_id = auth.uid());
create policy "drivers update their trips" on public.trips for update to authenticated using (driver_id = auth.uid()) with check (driver_id = auth.uid());
create policy "drivers delete their trips" on public.trips for delete to authenticated using (driver_id = auth.uid());

create policy "drivers read their stops" on public.stops for select to authenticated using (exists(select 1 from public.trips t where t.id = trip_id and t.driver_id = auth.uid()));
create policy "drivers insert their stops" on public.stops for insert to authenticated with check (exists(select 1 from public.trips t where t.id = trip_id and t.driver_id = auth.uid()));
create policy "drivers update their stops" on public.stops for update to authenticated using (exists(select 1 from public.trips t where t.id = trip_id and t.driver_id = auth.uid())) with check (exists(select 1 from public.trips t where t.id = trip_id and t.driver_id = auth.uid()));
create policy "drivers delete their stops" on public.stops for delete to authenticated using (exists(select 1 from public.trips t where t.id = trip_id and t.driver_id = auth.uid()));

-- Public viewer exposes only the single active trip's current customer-facing stop.
-- It does not expose driver email, auth data, or every customer's private details.
create or replace function public.get_public_trip_view()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  t public.trips;
  s public.stops;
begin
  select * into t from public.trips
  where status in ('active','paused')
  order by updated_at desc
  limit 1;

  if t.id is null then
    return jsonb_build_object('trip', null, 'stop', null);
  end if;

  select * into s from public.stops
  where trip_id = t.id and status in ('next','active')
  order by stop_order
  limit 1;

  return jsonb_build_object(
    'trip', jsonb_build_object(
      'id', t.id,
      'status', t.status,
      'current_lat', t.current_lat,
      'current_lng', t.current_lng,
      'updated_at', t.updated_at
    ),
    'stop', case when s.id is null then null else jsonb_build_object(
      'id', s.id,
      'owner_name', s.owner_name,
      'address', s.address,
      'status', s.status,
      'eta_minutes', s.eta_minutes,
      'distance_miles', s.distance_miles,
      'note', s.note,
      'stop_order', s.stop_order,
      'updated_at', s.updated_at
    ) end
  );
end;
$$;

grant execute on function public.get_public_trip_view() to anon, authenticated;

-- Realtime publication for live driver/viewer updates.
alter publication supabase_realtime add table public.trips;
alter publication supabase_realtime add table public.stops;

-- GYM MASTER Build 6: gym-owner cloud data support
-- Run in Supabase SQL Editor after the platform subscription migration.
-- This migration adds the fields/tables used by the existing application UI.

alter table public.members
  add column if not exists joining_date date,
  add column if not exists expiry_date date,
  add column if not exists address text,
  add column if not exists notes text;

alter table public.payments
  add column if not exists method text not null default 'Cash';

create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null references public.gyms(id) on delete cascade,
  description text not null,
  amount numeric(12,2) not null check (amount > 0),
  expense_date date not null default current_date,
  created_at timestamptz not null default now()
);

create table if not exists public.staff (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null references public.gyms(id) on delete cascade,
  full_name text not null,
  phone text,
  role text not null default 'Staff',
  created_at timestamptz not null default now()
);

alter table public.expenses enable row level security;
alter table public.staff enable row level security;

drop policy if exists "Gym owners manage own expenses" on public.expenses;
create policy "Gym owners manage own expenses"
on public.expenses for all to authenticated
using (
  exists (
    select 1 from public.gyms g
    where g.id = expenses.gym_id and g.owner_id = auth.uid()
  )
)
with check (
  exists (
    select 1 from public.gyms g
    where g.id = expenses.gym_id and g.owner_id = auth.uid()
  )
);

drop policy if exists "Gym owners manage own staff records" on public.staff;
create policy "Gym owners manage own staff records"
on public.staff for all to authenticated
using (
  exists (
    select 1 from public.gyms g
    where g.id = staff.gym_id and g.owner_id = auth.uid()
  )
)
with check (
  exists (
    select 1 from public.gyms g
    where g.id = staff.gym_id and g.owner_id = auth.uid()
  )
);

grant select, insert, update, delete on public.expenses to authenticated;
grant select, insert, update, delete on public.staff to authenticated;

-- A unique index makes one attendance record per member per gym per day
-- and protects against simultaneous check-ins from different devices.
create unique index if not exists attendance_one_checkin_per_member_per_day
on public.attendance (gym_id, member_id, attendance_date);

-- GYM MASTER Cloud Edition: platform subscription foundation
-- Run this migration in Supabase SQL Editor as project owner.

create table if not exists public.gym_subscriptions (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null unique references public.gyms(id) on delete cascade,
  amount numeric(12,2) not null default 0 check (amount >= 0),
  starts_on date not null,
  expires_on date not null,
  status text not null default 'active'
    check (status in ('active','suspended','expired')),
  notes text,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint gym_subscription_dates_valid check (expires_on >= starts_on)
);

create table if not exists public.gym_subscription_payments (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null references public.gyms(id) on delete cascade,
  amount numeric(12,2) not null check (amount > 0),
  paid_on date not null default current_date,
  method text not null default 'Cash',
  reference text,
  notes text,
  recorded_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

alter table public.gym_subscriptions enable row level security;
alter table public.gym_subscription_payments enable row level security;

drop policy if exists "Super admins manage gyms" on public.gyms;
create policy "Super admins manage gyms"
on public.gyms for all to authenticated
using (
  exists (
    select 1 from public.user_roles ur
    where ur.user_id = auth.uid() and ur.role = 'super_admin'
  )
)
with check (
  exists (
    select 1 from public.user_roles ur
    where ur.user_id = auth.uid() and ur.role = 'super_admin'
  )
);

drop policy if exists "Super admins manage gym subscriptions" on public.gym_subscriptions;
create policy "Super admins manage gym subscriptions"
on public.gym_subscriptions for all to authenticated
using (
  exists (
    select 1 from public.user_roles ur
    where ur.user_id = auth.uid() and ur.role = 'super_admin'
  )
)
with check (
  exists (
    select 1 from public.user_roles ur
    where ur.user_id = auth.uid() and ur.role = 'super_admin'
  )
);

drop policy if exists "Gym owners read own subscription" on public.gym_subscriptions;
create policy "Gym owners read own subscription"
on public.gym_subscriptions for select to authenticated
using (
  exists (
    select 1 from public.gyms g
    where g.id = gym_subscriptions.gym_id and g.owner_id = auth.uid()
  )
);

drop policy if exists "Super admins manage subscription payments" on public.gym_subscription_payments;
create policy "Super admins manage subscription payments"
on public.gym_subscription_payments for all to authenticated
using (
  exists (
    select 1 from public.user_roles ur
    where ur.user_id = auth.uid() and ur.role = 'super_admin'
  )
)
with check (
  exists (
    select 1 from public.user_roles ur
    where ur.user_id = auth.uid() and ur.role = 'super_admin'
  )
);

grant select, insert, update, delete on public.gym_subscriptions to authenticated;
grant select, insert, update, delete on public.gym_subscription_payments to authenticated;

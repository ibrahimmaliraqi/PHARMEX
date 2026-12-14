-- ============================================================================
-- PHARMEX Migration 006: Server-Controlled App Update Management
-- ============================================================================

create table if not exists public.app_update_configs (
  id uuid primary key default gen_random_uuid(),
  platform text not null unique check (
    platform in ('all', 'android', 'ios', 'web', 'windows')
  ),
  latest_version text not null default '1.0.0',
  minimum_supported_version text not null default '1.0.0',
  force_update boolean not null default false,
  update_url text not null default '',
  release_notes_ar text not null default '',
  release_notes_en text not null default '',
  optional_prompt_interval_hours integer not null default 24 check (
    optional_prompt_interval_hours >= 0
  ),
  enabled boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists trg_app_update_configs_updated_at on public.app_update_configs;
create trigger trg_app_update_configs_updated_at
  before update on public.app_update_configs
  for each row execute function public.set_updated_at();

alter table public.app_update_configs enable row level security;

drop policy if exists "app_update_configs_public_read" on public.app_update_configs;
create policy "app_update_configs_public_read"
  on public.app_update_configs for select
  to anon, authenticated
  using (true);

drop policy if exists "app_update_configs_admin_write" on public.app_update_configs;
create policy "app_update_configs_admin_write"
  on public.app_update_configs for all
  to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

insert into public.app_update_configs (
  platform,
  latest_version,
  minimum_supported_version,
  force_update,
  update_url,
  release_notes_ar,
  release_notes_en,
  optional_prompt_interval_hours,
  enabled
)
values (
  'all',
  '1.0.0',
  '1.0.0',
  false,
  '',
  'تحسينات في الأداء والاستقرار.',
  'Performance and stability improvements.',
  24,
  false
)
on conflict (platform) do nothing;

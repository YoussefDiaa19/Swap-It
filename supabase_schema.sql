-- =============================================================================
-- SwapIt - Complete Supabase PostgreSQL Schema, RLS, Triggers, Realtime & Storage
-- Paste this entire script into the Supabase SQL Editor and click "Run".
-- =============================================================================

-- Enable UUID generation
create extension if not exists "pgcrypto";

-- -----------------------------------------------------------------------------
-- 1. PROFILES (extends auth.users)
-- -----------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  full_name text not null default '',
  username text not null unique,
  avatar_url text,
  location text not null default '',
  bio text not null default '',
  role text not null default 'user' check (role in ('user', 'admin')),
  account_status text not null default 'active' check (account_status in ('active', 'suspended', 'pending')),
  is_verified boolean not null default false,
  trust_level integer not null default 1,
  swaps_completed integer not null default 0,
  rating numeric(3, 2) not null default 5.00,
  reviews_count integer not null default 0,
  fcm_token text, -- Stores Firebase Cloud Messaging token for push notifications
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Helper function to check if the currently authenticated user is an admin
create or replace function public.is_admin()
returns boolean
language sql
security definer
stable
as $$
  select exists (
    select 1
    from public.profiles
    where id = auth.uid()
      and role = 'admin'
  );
$$;

-- Automatically create a profile & default settings row when a user signs up
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
as $$
declare
  base_username text;
  final_username text;
begin
  base_username := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'username'), ''),
    split_part(coalesce(new.email, 'user'), '@', 1)
  );
  base_username := regexp_replace(lower(base_username), '[^a-z0-9_]', '_', 'g');
  final_username := left(base_username, 16) || '_' || substr(replace(new.id::text, '-', ''), 1, 4);

  insert into public.profiles (
    id,
    email,
    full_name,
    username,
    role
  ) values (
    new.id,
    coalesce(new.email, ''),
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''), split_part(coalesce(new.email, 'Trader'), '@', 1)),
    final_username,
    case when lower(coalesce(new.email, '')) = 'admin@gmail.com' then 'admin' else 'user' end
  )
  on conflict (id) do nothing;

  insert into public.user_settings (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- -----------------------------------------------------------------------------
-- 2. USER SETTINGS (mirrors SettingsPage toggles)
-- -----------------------------------------------------------------------------
create table if not exists public.user_settings (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  offer_alerts boolean not null default true,
  message_alerts boolean not null default true,
  wishlist_matches boolean not null default true,
  email_digest boolean not null default false,
  accept_cash_offset boolean not null default true,
  wildcard_proposals boolean not null default false,
  trade_radius text not null default '25 km',
  show_location boolean not null default true,
  show_online_status boolean not null default true,
  updated_at timestamptz not null default now()
);

-- -----------------------------------------------------------------------------
-- 3. LISTINGS (mirrors SwapItem + MyListing + Admin ListingsManagement)
-- -----------------------------------------------------------------------------
create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  short_title text not null,
  category text not null,
  condition text not null,
  condition_detail text not null,
  brand text not null default '-',
  estimated_value text not null default '-',
  year_or_model text not null default '-',
  description text not null default '',
  location text not null default '',
  image_url text not null default '',
  additional_images jsonb not null default '[]'::jsonb,
  is_verified_gear boolean not null default false,
  feature_badge text,
  wishlist_summary text not null default '',
  priorities jsonb not null default '[]'::jsonb, -- Array of {rank, title, subtitle}
  cash_offset_allowed boolean not null default true,
  listing_status text not null default 'active' check (listing_status in ('active', 'in_trade', 'swapped')),
  moderation_status text not null default 'pending' check (moderation_status in ('pending', 'approved', 'rejected')),
  offers_count integer not null default 0,
  trade_partner text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_listings_owner on public.listings(owner_id);
create index if not exists idx_listings_category on public.listings(category);
create index if not exists idx_listings_moderation on public.listings(moderation_status);

-- -----------------------------------------------------------------------------
-- 4. FAVORITES
-- -----------------------------------------------------------------------------
create table if not exists public.favorites (
  user_id uuid not null references public.profiles(id) on delete cascade,
  listing_id uuid not null references public.listings(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

-- -----------------------------------------------------------------------------
-- 5. BLOCKED USERS (mirrors BlockedUsersStore + BlockedAccountsPage)
-- -----------------------------------------------------------------------------
create table if not exists public.blocked_users (
  blocker_id uuid not null references public.profiles(id) on delete cascade,
  blocked_id uuid references public.profiles(id) on delete cascade,
  blocked_handle text not null,
  blocked_display_name text not null default '',
  blocked_avatar_url text,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_handle)
);

-- -----------------------------------------------------------------------------
-- 6. CHATS & CHAT MESSAGES (mirrors ChatConversation, SwapOffer, ChatMessage)
-- -----------------------------------------------------------------------------
create table if not exists public.chats (
  id uuid primary key default gen_random_uuid(),
  user_one_id uuid not null references public.profiles(id) on delete cascade,
  user_two_id uuid not null references public.profiles(id) on delete cascade,
  listing_id uuid references public.listings(id) on delete set null,
  status_badge text not null default 'Offer Pending',
  swap_pair_label text not null default '',
  item_tag text not null default 'SWAP',
  active_offer jsonb not null default '{}'::jsonb,
  last_message text not null default '',
  last_message_at timestamptz not null default now(),
  is_pending_offer boolean not null default true,
  is_completed boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_chats_users on public.chats(user_one_id, user_two_id);

create table if not exists public.chat_messages (
  id uuid primary key default gen_random_uuid(),
  chat_id uuid not null references public.chats(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  text text not null,
  message_type text not null default 'text' check (message_type in ('text', 'swap_proposal', 'escrow_notice')),
  offer jsonb,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_chat_messages_chat on public.chat_messages(chat_id, created_at);

-- Enable Supabase Realtime on chat & notification tables
alter publication supabase_realtime add table public.chats;
alter publication supabase_realtime add table public.chat_messages;
alter publication supabase_realtime add table public.user_notifications;
alter publication supabase_realtime add table public.broadcast_notifications;

-- -----------------------------------------------------------------------------
-- 7. REPORTS (mirrors ReportSheet & Admin ReportsPage)
-- -----------------------------------------------------------------------------
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  report_type text not null check (report_type in ('listing', 'message')),
  listing_id uuid references public.listings(id) on delete set null,
  chat_id uuid references public.chats(id) on delete set null,
  reported_user_id uuid references public.profiles(id) on delete set null,
  reported_handle text not null default '',
  reporter_id uuid references public.profiles(id) on delete set null,
  reason text not null,
  subject text not null default '',
  details text not null default '',
  is_severe boolean not null default false,
  reported_messages jsonb not null default '[]'::jsonb,
  status text not null default 'pending' check (status in ('pending', 'resolved', 'dismissed')),
  admin_notes text,
  created_at timestamptz not null default now()
);

create index if not exists idx_reports_status on public.reports(status);

-- -----------------------------------------------------------------------------
-- 8. BROADCAST NOTIFICATIONS & USER INBOX (Admin Broadcasts + FCM Push History)
-- -----------------------------------------------------------------------------
create table if not exists public.broadcast_notifications (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid references public.profiles(id) on delete set null,
  title text not null,
  message text not null,
  broadcast_type text not null default 'announcement' check (broadcast_type in ('announcement', 'maintenance', 'safety', 'promotion')),
  audience text not null default 'all_users',
  channels jsonb not null default '["push", "in_app"]'::jsonb,
  scheduled_for timestamptz,
  is_scheduled boolean not null default false,
  is_cancelled boolean not null default false,
  open_rate numeric(5, 2),
  created_at timestamptz not null default now()
);

create table if not exists public.user_notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  broadcast_id uuid references public.broadcast_notifications(id) on delete set null,
  title text not null,
  body text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

-- -----------------------------------------------------------------------------
-- 9. ROW LEVEL SECURITY (RLS) POLICIES
-- -----------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.user_settings enable row level security;
alter table public.listings enable row level security;
alter table public.favorites enable row level security;
alter table public.blocked_users enable row level security;
alter table public.chats enable row level security;
alter table public.chat_messages enable row level security;
alter table public.reports enable row level security;
alter table public.broadcast_notifications enable row level security;
alter table public.user_notifications enable row level security;

-- Profiles
create policy "Public profiles are viewable by everyone"
  on public.profiles for select using (true);
create policy "Users can insert own profile"
  on public.profiles for insert with check (auth.uid() = id);
create policy "Users can update own profile or admin can update any"
  on public.profiles for update using (auth.uid() = id or public.is_admin());
create policy "Admins can delete profiles"
  on public.profiles for delete using (public.is_admin());

-- User settings
create policy "Users can manage own settings"
  on public.user_settings for all using (auth.uid() = user_id);

-- Listings
create policy "Approved listings or own listings or admin can view"
  on public.listings for select
  using (moderation_status = 'approved' or auth.uid() = owner_id or public.is_admin());
create policy "Authenticated users can insert listings"
  on public.listings for insert
  with check (auth.uid() = owner_id);
create policy "Owners or admins can update listings"
  on public.listings for update
  using (auth.uid() = owner_id or public.is_admin());
create policy "Owners or admins can delete listings"
  on public.listings for delete
  using (auth.uid() = owner_id or public.is_admin());

-- Favorites
create policy "Users can manage own favorites"
  on public.favorites for all using (auth.uid() = user_id);

-- Blocked users
create policy "Users can manage own blocked list"
  on public.blocked_users for all using (auth.uid() = blocker_id);

-- Chats & messages
create policy "Chat participants or admin can view chats"
  on public.chats for select
  using (auth.uid() = user_one_id or auth.uid() = user_two_id or public.is_admin());
create policy "Authenticated users can create chats"
  on public.chats for insert
  with check (auth.uid() = user_one_id or auth.uid() = user_two_id);
create policy "Participants can update chats"
  on public.chats for update
  using (auth.uid() = user_one_id or auth.uid() = user_two_id);

create policy "Chat participants or admin can view messages"
  on public.chat_messages for select
  using (
    exists (
      select 1 from public.chats c
      where c.id = chat_id
        and (c.user_one_id = auth.uid() or c.user_two_id = auth.uid())
    ) or public.is_admin()
  );
create policy "Chat participants can send messages"
  on public.chat_messages for insert
  with check (
    auth.uid() = sender_id and
    exists (
      select 1 from public.chats c
      where c.id = chat_id
        and (c.user_one_id = auth.uid() or c.user_two_id = auth.uid())
    )
  );
create policy "Chat participants can mark messages read"
  on public.chat_messages for update
  using (
    exists (
      select 1 from public.chats c
      where c.id = chat_id
        and (c.user_one_id = auth.uid() or c.user_two_id = auth.uid())
    )
  );

-- Reports
create policy "Users can submit reports"
  on public.reports for insert with check (auth.uid() = reporter_id);
create policy "Reporters and admins can view reports"
  on public.reports for select using (auth.uid() = reporter_id or public.is_admin());
create policy "Admins can update reports"
  on public.reports for update using (public.is_admin());

-- Broadcasts & user notifications
create policy "Broadcasts readable by authenticated users"
  on public.broadcast_notifications for select using (auth.role() = 'authenticated' or public.is_admin());
create policy "Admins can manage broadcasts"
  on public.broadcast_notifications for all using (public.is_admin());

create policy "Users can view and mark own notifications"
  on public.user_notifications for select using (auth.uid() = user_id or public.is_admin());
create policy "Users can update own notifications"
  on public.user_notifications for update using (auth.uid() = user_id);
create policy "Admins and authenticated users can create notifications"
  on public.user_notifications for insert with check (public.is_admin() or auth.role() = 'authenticated');

-- -----------------------------------------------------------------------------
-- 10. STORAGE BUCKETS (avatars & listing-photos)
-- -----------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true), ('listing-photos', 'listing-photos', true)
on conflict (id) do nothing;

create policy "Public read access for avatars and listing photos"
  on storage.objects for select
  using (bucket_id in ('avatars', 'listing-photos'));

create policy "Authenticated users can upload avatars and listing photos"
  on storage.objects for insert
  with check (bucket_id in ('avatars', 'listing-photos') and auth.role() = 'authenticated');

-- -----------------------------------------------------------------------------
-- 11. SCHEMA & TABLE PERMISSIONS (Required for Supabase anon / authenticated)
-- -----------------------------------------------------------------------------
grant usage on schema public to anon, authenticated;
grant execute on function public.is_admin() to anon, authenticated;

grant select on public.profiles, public.listings to anon;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant usage, select on all sequences in schema public to authenticated;

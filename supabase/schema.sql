-- YapChat initial schema. Run in Supabase SQL Editor.
-- Browser clients use only the publishable key; all exposed tables use RLS.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null unique check (username ~ '^[a-z0-9_]{3,20}$'),
  display_name text not null default 'YapChat member' check (char_length(display_name) between 1 and 40),
  avatar_url text,
  created_at timestamptz not null default now()
);
create table if not exists public.friend_requests (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references public.profiles(id) on delete cascade,
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','declined')),
  created_at timestamptz not null default now(),
  constraint friend_request_not_self check (requester_id <> recipient_id),
  constraint friend_request_unique unique (requester_id, recipient_id)
);
create table if not exists public.friendships (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  friend_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'accepted' check (status = 'accepted'),
  created_at timestamptz not null default now(),
  constraint friendship_not_self check (user_id <> friend_id),
  constraint friendship_unique unique (user_id, friend_id)
);
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles(id) on delete cascade,
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now(),
  constraint message_not_self check (sender_id <> recipient_id)
);
create table if not exists public.stories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  caption text not null default '' check (char_length(caption) <= 300),
  media_path text,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '24 hours')
);

create index if not exists friend_requests_recipient_status_idx on public.friend_requests(recipient_id,status);
create index if not exists friendships_user_status_idx on public.friendships(user_id,status);
create index if not exists messages_pair_created_idx on public.messages(sender_id,recipient_id,created_at);
create index if not exists stories_expiry_idx on public.stories(expires_at);

alter table public.profiles enable row level security;
alter table public.friend_requests enable row level security;
alter table public.friendships enable row level security;
alter table public.messages enable row level security;
alter table public.stories enable row level security;

create policy "Signed-in users can view profiles" on public.profiles
for select to authenticated using (true);
create policy "Users can create their own profile" on public.profiles
for insert to authenticated with check ((select auth.uid()) = id);
create policy "Users can update their own profile" on public.profiles
for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

create policy "Participants can view friend requests" on public.friend_requests
for select to authenticated using ((select auth.uid()) in (requester_id,recipient_id));
create policy "Users can send friend requests" on public.friend_requests
for insert to authenticated with check ((select auth.uid()) = requester_id);
create policy "Recipients can respond to requests" on public.friend_requests
for update to authenticated using ((select auth.uid()) = recipient_id and status = 'pending')
with check ((select auth.uid()) = recipient_id and status in ('accepted','declined'));

create policy "Users can view their friendships" on public.friendships
for select to authenticated using ((select auth.uid()) = user_id or (select auth.uid()) = friend_id);
create policy "Users can create friendship rows after accepting a request" on public.friendships
for insert to authenticated with check (
  (select auth.uid()) = user_id
  or (
    (select auth.uid()) = friend_id
    and exists (
      select 1 from public.friend_requests r
      where r.requester_id = user_id
        and r.recipient_id = (select auth.uid())
        and r.status = 'accepted'
    )
  )
);

create policy "Chat participants can read messages" on public.messages
for select to authenticated using ((select auth.uid()) in (sender_id,recipient_id));
create policy "Senders can send messages to accepted friends" on public.messages
for insert to authenticated with check (
  (select auth.uid()) = sender_id
  and exists (
    select 1 from public.friendships f
    where f.user_id = (select auth.uid())
      and f.friend_id = recipient_id
      and f.status = 'accepted'
  )
);

create policy "Friends can view unexpired stories" on public.stories
for select to authenticated using (
  expires_at > now()
  and (
    user_id = (select auth.uid())
    or exists (
      select 1 from public.friendships f
      where f.user_id = (select auth.uid())
        and f.friend_id = stories.user_id
        and f.status = 'accepted'
    )
  )
);
create policy "Users can post their own stories" on public.stories
for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "Users can delete their own stories" on public.stories
for delete to authenticated using ((select auth.uid()) = user_id);

do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'messages') then
    alter publication supabase_realtime add table public.messages;
  end if;
exception when undefined_object then
  raise notice 'supabase_realtime publication not found; enable Realtime for public.messages in the dashboard.';
end $$;

-- YapChat tables are namespaced so the existing YapGuard, DeviceIndicator and Vidora tables stay untouched.
create table if not exists public.yapchat_profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 username text not null unique check (username ~ '^[a-z0-9_]{3,20}$'),
 display_name text not null default 'YapChat member' check (char_length(display_name) between 1 and 40),
 avatar_url text,
 created_at timestamptz not null default now()
);
create table if not exists public.yapchat_friend_requests (
 id uuid primary key default gen_random_uuid(),
 requester_id uuid not null references public.yapchat_profiles(id) on delete cascade,
 recipient_id uuid not null references public.yapchat_profiles(id) on delete cascade,
 status text not null default 'pending' check (status in ('pending','accepted','declined')),
 created_at timestamptz not null default now(),
 constraint yapchat_request_not_self check (requester_id <> recipient_id),
 constraint yapchat_request_unique unique (requester_id,recipient_id)
);
create table if not exists public.yapchat_friendships (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.yapchat_profiles(id) on delete cascade,
 friend_id uuid not null references public.yapchat_profiles(id) on delete cascade,
 status text not null default 'accepted' check (status = 'accepted'),
 created_at timestamptz not null default now(),
 constraint yapchat_friendship_not_self check (user_id <> friend_id),
 constraint yapchat_friendship_unique unique (user_id,friend_id)
);
create table if not exists public.yapchat_messages (
 id uuid primary key default gen_random_uuid(),
 sender_id uuid not null references public.yapchat_profiles(id) on delete cascade,
 recipient_id uuid not null references public.yapchat_profiles(id) on delete cascade,
 body text not null check (char_length(body) between 1 and 2000),
 created_at timestamptz not null default now(),
 constraint yapchat_message_not_self check (sender_id <> recipient_id)
);
create table if not exists public.yapchat_stories (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.yapchat_profiles(id) on delete cascade,
 caption text not null default '' check (char_length(caption) <= 300),
 media_path text,
 created_at timestamptz not null default now(),
 expires_at timestamptz not null default (now() + interval '24 hours')
);
create index if not exists yapchat_requests_recipient_idx on public.yapchat_friend_requests(recipient_id,status);
create index if not exists yapchat_friendships_user_idx on public.yapchat_friendships(user_id,status);
create index if not exists yapchat_messages_pair_idx on public.yapchat_messages(sender_id,recipient_id,created_at);
create index if not exists yapchat_stories_expiry_idx on public.yapchat_stories(expires_at);
create index if not exists yapchat_friendships_friend_idx on public.yapchat_friendships(friend_id);
create index if not exists yapchat_messages_recipient_idx on public.yapchat_messages(recipient_id);
create index if not exists yapchat_stories_user_idx on public.yapchat_stories(user_id);
alter table public.yapchat_profiles enable row level security;
alter table public.yapchat_friend_requests enable row level security;
alter table public.yapchat_friendships enable row level security;
alter table public.yapchat_messages enable row level security;
alter table public.yapchat_stories enable row level security;

drop policy if exists "YapChat profiles readable by signed-in users" on public.yapchat_profiles;
create policy "YapChat profiles readable by signed-in users" on public.yapchat_profiles for select to authenticated using (true);
drop policy if exists "YapChat users create own profile" on public.yapchat_profiles;
create policy "YapChat users create own profile" on public.yapchat_profiles for insert to authenticated with check ((select auth.uid()) = id);
drop policy if exists "YapChat users update own profile" on public.yapchat_profiles;
create policy "YapChat users update own profile" on public.yapchat_profiles for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

drop policy if exists "YapChat request participants can read" on public.yapchat_friend_requests;
create policy "YapChat request participants can read" on public.yapchat_friend_requests for select to authenticated using ((select auth.uid()) in (requester_id,recipient_id));
drop policy if exists "YapChat users can send requests" on public.yapchat_friend_requests;
create policy "YapChat users can send requests" on public.yapchat_friend_requests for insert to authenticated with check ((select auth.uid()) = requester_id and requester_id <> recipient_id);
drop policy if exists "YapChat recipients can respond" on public.yapchat_friend_requests;
create policy "YapChat recipients can respond" on public.yapchat_friend_requests for update to authenticated using ((select auth.uid()) = recipient_id and status = 'pending') with check ((select auth.uid()) = recipient_id and status in ('accepted','declined'));

drop policy if exists "YapChat friendship participants can read" on public.yapchat_friendships;
create policy "YapChat friendship participants can read" on public.yapchat_friendships for select to authenticated using ((select auth.uid()) = user_id or (select auth.uid()) = friend_id);
drop policy if exists "YapChat create friendship rows after accepted request" on public.yapchat_friendships;
create policy "YapChat create friendship rows after accepted request" on public.yapchat_friendships
for insert to authenticated
with check (
  exists (
    select 1 from public.yapchat_friend_requests r
    where r.status = 'accepted'
      and (
        (r.requester_id = friend_id and r.recipient_id = user_id and (select auth.uid()) = user_id)
        or
        (r.requester_id = user_id and r.recipient_id = friend_id and (select auth.uid()) = friend_id)
      )
  )
);

drop policy if exists "YapChat chat participants can read messages" on public.yapchat_messages;
create policy "YapChat chat participants can read messages" on public.yapchat_messages for select to authenticated using ((select auth.uid()) in (sender_id,recipient_id));
drop policy if exists "YapChat senders can message accepted friends" on public.yapchat_messages;
create policy "YapChat senders can message accepted friends" on public.yapchat_messages for insert to authenticated with check (
 (select auth.uid()) = sender_id and exists (
  select 1 from public.yapchat_friendships f
  where f.user_id = (select auth.uid()) and f.friend_id = recipient_id and f.status = 'accepted'
 )
);

drop policy if exists "YapChat friends can view unexpired stories" on public.yapchat_stories;
create policy "YapChat friends can view unexpired stories" on public.yapchat_stories for select to authenticated using (
 expires_at > now() and (
  user_id = (select auth.uid()) or exists (
   select 1 from public.yapchat_friendships f
   where f.user_id = (select auth.uid()) and f.friend_id = yapchat_stories.user_id and f.status = 'accepted'
  )
 )
);
drop policy if exists "YapChat users can create own stories" on public.yapchat_stories;
create policy "YapChat users can create own stories" on public.yapchat_stories for insert to authenticated with check ((select auth.uid()) = user_id);
drop policy if exists "YapChat users can delete own stories" on public.yapchat_stories;
create policy "YapChat users can delete own stories" on public.yapchat_stories for delete to authenticated using ((select auth.uid()) = user_id);

revoke all privileges on table
 public.yapchat_profiles,
 public.yapchat_friend_requests,
 public.yapchat_friendships,
 public.yapchat_messages,
 public.yapchat_stories
from anon, authenticated, service_role;
grant select, insert, update on public.yapchat_profiles to authenticated;
grant select, insert, update on public.yapchat_friend_requests to authenticated;
grant select, insert on public.yapchat_friendships to authenticated;
grant select, insert on public.yapchat_messages to authenticated;
grant select, insert, delete on public.yapchat_stories to authenticated;

do $$
begin
 if exists (select 1 from pg_publication where pubname='supabase_realtime') and not exists (
  select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='yapchat_messages'
 ) then
  alter publication supabase_realtime add table public.yapchat_messages;
 end if;
end $$;

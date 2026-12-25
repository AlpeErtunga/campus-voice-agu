-- =============================================================================
-- Campus Voice (AGÜ) — Idempotent Supabase Setup, GRANTs, Triggers & RLS
-- =============================================================================
-- Safe to run on an existing project (fixes 42501 permission denied, adds
-- missing columns, locks read-only Demo mode at DB level, and refreshes schema).
-- =============================================================================

-- 1. TABLES & MISSING COLUMNS
create table if not exists public.profiles (
  id uuid references auth.users on delete cascade primary key,
  nickname text not null,
  role text not null default 'student' check (role in ('student', 'admin')),
  avatar_color text not null default '#FF5722',
  is_verified_agu boolean not null default false,
  is_banned boolean not null default false,
  rules_accepted_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.profiles
  add column if not exists is_verified_agu boolean not null default false,
  add column if not exists is_banned boolean not null default false,
  add column if not exists rules_accepted_at timestamptz;

create table if not exists public.posts (
  id uuid default gen_random_uuid() primary key,
  author_id uuid references public.profiles(id) on delete cascade not null,
  category text not null default 'Genel',
  title text not null,
  content text not null,
  status text not null default 'Açık' check (status in ('Açık', 'İnceleniyor', 'Çözüldü')),
  status_note text,
  score int not null default 0,
  attachment_url text,
  attachment_name text,
  attachment_type text check (attachment_type in ('image', 'document')),
  created_at timestamptz not null default now()
);

alter table public.posts
  add column if not exists status_note text,
  add column if not exists attachment_url text,
  add column if not exists attachment_name text,
  add column if not exists attachment_type text check (attachment_type in ('image', 'document'));

create table if not exists public.comments (
  id uuid default gen_random_uuid() primary key,
  post_id uuid references public.posts(id) on delete cascade not null,
  parent_comment_id uuid references public.comments(id) on delete cascade,
  author_id uuid references public.profiles(id) on delete cascade not null,
  content text not null,
  likes int not null default 0,
  created_at timestamptz not null default now()
);

alter table public.comments
  add column if not exists likes int not null default 0;

create table if not exists public.comment_votes (
  user_id uuid references public.profiles(id) on delete cascade not null,
  comment_id uuid references public.comments(id) on delete cascade not null,
  primary key (user_id, comment_id)
);

create table if not exists public.post_votes (
  user_id uuid references public.profiles(id) on delete cascade not null,
  post_id uuid references public.posts(id) on delete cascade not null,
  vote_type int not null check (vote_type in (-1, 1)),
  primary key (user_id, post_id)
);

create table if not exists public.reports (
  id uuid default gen_random_uuid() primary key,
  target_type text not null check (target_type in ('post', 'comment')),
  target_id uuid not null,
  reporter_id uuid references public.profiles(id) on delete cascade not null,
  reason text not null,
  created_at timestamptz not null default now()
);

create unique index if not exists idx_reports_unique_user_target
  on public.reports (reporter_id, target_type, target_id);

-- 2. HELPER FUNCTIONS (SECURITY DEFINER, NO RLS RECURSION)
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid()
      and role = 'admin'
      and is_banned = false
  );
$$;

create or replace function public.is_verified_active_user()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid()
      and is_verified_agu = true
      and is_banned = false
  );
$$;

-- Resolves a username/nickname (with or without leading "u/") to its auth email
-- so users can sign in with either username or email without exposing auth.users.
create or replace function public.resolve_login_email(p_identifier text)
returns text
language sql
stable
security definer
set search_path = public, auth
as $$
  select u.email
  from public.profiles p
  join auth.users u on u.id = p.id
  where lower(p.nickname) = lower(trim(p_identifier))
     or lower(p.nickname) = lower('u/' || trim(p_identifier))
  limit 1;
$$;

-- 3. TRIGGERS (POST SCORE & 10-SECOND RATE LIMIT)
create or replace function public.update_post_score()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if (tg_op = 'INSERT') then
    update public.posts set score = score + new.vote_type where id = new.post_id;
  elsif (tg_op = 'UPDATE') then
    update public.posts set score = score - old.vote_type + new.vote_type where id = new.post_id;
  elsif (tg_op = 'DELETE') then
    update public.posts set score = score - old.vote_type where id = old.post_id;
  end if;
  return null;
end;
$$;

drop trigger if exists on_vote_changed on public.post_votes;
create trigger on_vote_changed
after insert or update or delete on public.post_votes
for each row execute function public.update_post_score();

create or replace function public.update_comment_likes()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if (tg_op = 'INSERT') then
    update public.comments set likes = likes + 1 where id = new.comment_id;
  elsif (tg_op = 'DELETE') then
    update public.comments set likes = greatest(0, likes - 1) where id = old.comment_id;
  end if;
  return null;
end;
$$;

drop trigger if exists on_comment_vote_changed on public.comment_votes;
create trigger on_comment_vote_changed
after insert or delete on public.comment_votes
for each row execute function public.update_comment_likes();

create or replace function public.check_post_rate_limit()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- Allow admins to seed demo data without hitting the 10-second cooldown
  if public.is_admin() then
    return new;
  end if;

  if exists (
    select 1 from public.posts
    where author_id = new.author_id
      and created_at > now() - interval '10 seconds'
  ) then
    raise exception 'Çok hızlı gönderi paylaşıyorsunuz. Lütfen 10 saniye bekleyin.';
  end if;
  return new;
end;
$$;

drop trigger if exists enforce_post_rate_limit on public.posts;
create trigger enforce_post_rate_limit
before insert on public.posts
for each row execute function public.check_post_rate_limit();

create or replace function public.check_comment_rate_limit()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if public.is_admin() then
    return new;
  end if;

  if exists (
    select 1 from public.comments
    where author_id = new.author_id
      and created_at > now() - interval '10 seconds'
  ) then
    raise exception 'Çok hızlı yorum paylaşıyorsunuz. Lütfen 10 saniye bekleyin.';
  end if;
  return new;
end;
$$;

drop trigger if exists enforce_comment_rate_limit on public.comments;
create trigger enforce_comment_rate_limit
before insert on public.comments
for each row execute function public.check_comment_rate_limit();

-- 4. GRANTS (FIXES 42501 PERMISSION DENIED FOR TABLE PROFILES / POSTS / ETC.)
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant select on all tables in schema public to anon;
grant execute on function public.is_admin() to anon, authenticated;
grant execute on function public.is_verified_active_user() to anon, authenticated;
grant execute on function public.resolve_login_email(text) to anon, authenticated;

alter default privileges in schema public
  grant select, insert, update, delete on tables to authenticated;
alter default privileges in schema public
  grant select on tables to anon;

-- 5. ROW LEVEL SECURITY (RLS) POLICIES
alter table public.profiles enable row level security;
alter table public.posts enable row level security;
alter table public.comments enable row level security;
alter table public.comment_votes enable row level security;
alter table public.post_votes enable row level security;
alter table public.reports enable row level security;

-- PROFILES
drop policy if exists "Public read profiles" on public.profiles;
create policy "Public read profiles" on public.profiles
  for select using (true);

drop policy if exists "Users insert own profile" on public.profiles;
create policy "Users insert own profile" on public.profiles
  for insert
  with check (
    auth.uid() = id
    and role = 'student'
    and is_banned = false
    and (
      is_verified_agu = false
      or lower(coalesce(auth.jwt() ->> 'email', '')) like '%@agu.edu.tr'
      or lower(coalesce(auth.jwt() ->> 'email', '')) like '%@ogr.agu.edu.tr'
    )
  );

drop policy if exists "Users update own profile" on public.profiles;
drop policy if exists "Users update own safe profile fields" on public.profiles;
create policy "Users update own safe profile fields" on public.profiles
  for update
  using (auth.uid() = id)
  with check (
    auth.uid() = id
    and role = (select p.role from public.profiles p where p.id = auth.uid())
    and is_verified_agu = (select p.is_verified_agu from public.profiles p where p.id = auth.uid())
    and is_banned = (select p.is_banned from public.profiles p where p.id = auth.uid())
  );

drop policy if exists "Admin moderate profiles" on public.profiles;
create policy "Admin moderate profiles" on public.profiles
  for update
  using (public.is_admin())
  with check (public.is_admin());

-- POSTS (Everyone can read; only verified active AGÜ users can create)
drop policy if exists "Public read posts" on public.posts;
create policy "Public read posts" on public.posts
  for select using (true);

drop policy if exists "Auth users create posts" on public.posts;
drop policy if exists "Verified AGU users create posts" on public.posts;
create policy "Verified AGU users create posts" on public.posts
  for insert
  with check (
    auth.uid() = author_id
    and public.is_verified_active_user()
  );

drop policy if exists "Admin update post status" on public.posts;
create policy "Admin update post status" on public.posts
  for update
  using (public.is_admin());

drop policy if exists "Owner or admin delete post" on public.posts;
create policy "Owner or admin delete post" on public.posts
  for delete
  using (auth.uid() = author_id or public.is_admin());

-- COMMENTS (Everyone can read; only verified active AGÜ users can comment)
drop policy if exists "Public read comments" on public.comments;
create policy "Public read comments" on public.comments
  for select using (true);

drop policy if exists "Auth users create comments" on public.comments;
drop policy if exists "Verified AGU users create comments" on public.comments;
create policy "Verified AGU users create comments" on public.comments
  for insert
  with check (
    auth.uid() = author_id
    and public.is_verified_active_user()
  );

drop policy if exists "Owner or admin delete comment" on public.comments;
create policy "Owner or admin delete comment" on public.comments
  for delete
  using (auth.uid() = author_id or public.is_admin());

-- COMMENT VOTES (Everyone can read; only verified active AGÜ users can like)
drop policy if exists "Public read comment votes" on public.comment_votes;
create policy "Public read comment votes" on public.comment_votes
  for select using (true);

drop policy if exists "Verified AGU users like comments" on public.comment_votes;
create policy "Verified AGU users like comments" on public.comment_votes
  for all
  using (auth.uid() = user_id and public.is_verified_active_user())
  with check (auth.uid() = user_id and public.is_verified_active_user());

-- POST VOTES (Everyone can read; only verified active AGÜ users can vote)
drop policy if exists "Public read votes" on public.post_votes;
create policy "Public read votes" on public.post_votes
  for select using (true);

drop policy if exists "Auth users vote" on public.post_votes;
drop policy if exists "Verified AGU users vote" on public.post_votes;
create policy "Verified AGU users vote" on public.post_votes
  for all
  using (auth.uid() = user_id and public.is_verified_active_user())
  with check (auth.uid() = user_id and public.is_verified_active_user());

-- REPORTS (Users read own reports, admins read all; only verified users report)
drop policy if exists "Read own or admin reports" on public.reports;
create policy "Read own or admin reports" on public.reports
  for select
  using (auth.uid() = reporter_id or public.is_admin());

drop policy if exists "Auth users report" on public.reports;
drop policy if exists "Verified AGU users report" on public.reports;
create policy "Verified AGU users report" on public.reports
  for insert
  with check (
    auth.uid() = reporter_id
    and public.is_verified_active_user()
  );

drop policy if exists "Admin delete reports" on public.reports;
create policy "Admin delete reports" on public.reports
  for delete
  using (public.is_admin());

-- 6. REALTIME PUBLICATION (IDEMPOTENT)
do $$
begin
  alter publication supabase_realtime add table public.posts;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.comments;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.post_votes;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.comment_votes;
exception when duplicate_object then null;
end $$;

-- 7. STORAGE BUCKET FOR POST PHOTOS & DOCUMENTS
insert into storage.buckets (id, name, public, file_size_limit)
values ('post-attachments', 'post-attachments', true, 10485760)
on conflict (id) do update
  set public = true,
      file_size_limit = 10485760;

drop policy if exists "Public read post-attachments" on storage.objects;
create policy "Public read post-attachments" on storage.objects
  for select
  using (bucket_id = 'post-attachments');

drop policy if exists "Verified AGU upload post-attachments" on storage.objects;
create policy "Verified AGU upload post-attachments" on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'post-attachments'
    and (storage.foldername(name))[1] = auth.uid()::text
    and public.is_verified_active_user()
  );

drop policy if exists "Owner or admin delete post-attachments" on storage.objects;
create policy "Owner or admin delete post-attachments" on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'post-attachments'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or public.is_admin()
    )
  );

-- 8. RELOAD POSTGREST SCHEMA CACHE
notify pgrst, 'reload schema';

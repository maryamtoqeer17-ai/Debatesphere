-- DebateSphere initial schema. Run in Supabase SQL Editor or via Supabase CLI.
create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text,
 bio text default '',
 avatar_url text,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.debates (
 id uuid primary key default gen_random_uuid(),
 creator_id uuid not null references public.profiles(id) on delete cascade,
 title text not null check (char_length(title) between 5 and 140),
 description text not null check (char_length(description) between 10 and 2000),
 category text not null default 'Other',
 debate_type text not null default 'Open discussion',
 image_url text,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.debate_participants (
 id uuid primary key default gen_random_uuid(),
 debate_id uuid not null references public.debates(id) on delete cascade,
 user_id uuid not null references public.profiles(id) on delete cascade,
 joined_at timestamptz not null default now(),
 unique(debate_id,user_id)
);
create table if not exists public.arguments (
 id uuid primary key default gen_random_uuid(),
 debate_id uuid not null references public.debates(id) on delete cascade,
 author_id uuid not null references public.profiles(id) on delete cascade,
 content text not null check (char_length(content) between 2 and 5000),
 stance text not null default 'neutral' check (stance in ('support','oppose','neutral')),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.comments (
 id uuid primary key default gen_random_uuid(),
 argument_id uuid not null references public.arguments(id) on delete cascade,
 author_id uuid not null references public.profiles(id) on delete cascade,
 content text not null check (char_length(content) between 1 and 2000),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.comment_replies (
 id uuid primary key default gen_random_uuid(),
 comment_id uuid not null references public.comments(id) on delete cascade,
 author_id uuid not null references public.profiles(id) on delete cascade,
 content text not null check (char_length(content) between 1 and 2000),
 created_at timestamptz not null default now()
);
create table if not exists public.argument_votes (
 id uuid primary key default gen_random_uuid(),
 argument_id uuid not null references public.arguments(id) on delete cascade,
 user_id uuid not null references public.profiles(id) on delete cascade,
 created_at timestamptz not null default now(),
 unique(argument_id,user_id)
);
create table if not exists public.favorite_debates (
 id uuid primary key default gen_random_uuid(),
 debate_id uuid not null references public.debates(id) on delete cascade,
 user_id uuid not null references public.profiles(id) on delete cascade,
 created_at timestamptz not null default now(),
 unique(debate_id,user_id)
);
create table if not exists public.activities (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 activity_type text not null,
 description text,
 entity_id uuid,
 created_at timestamptz not null default now()
);
create table if not exists public.notifications (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 actor_id uuid references public.profiles(id) on delete set null,
 title text not null,
 body text,
 is_read boolean not null default false,
 created_at timestamptz not null default now()
);
create index if not exists debates_created_idx on public.debates(created_at desc);
create index if not exists debates_creator_idx on public.debates(creator_id);
create index if not exists arguments_debate_idx on public.arguments(debate_id,created_at);
create index if not exists activities_user_idx on public.activities(user_id,created_at desc);
create index if not exists notifications_user_idx on public.notifications(user_id,is_read,created_at desc);

-- Create a profile automatically after Auth sign-up.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
 insert into public.profiles(id,full_name) values(new.id,coalesce(new.raw_user_meta_data->>'full_name','Student'))
 on conflict(id) do nothing;
 return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.debates enable row level security;
alter table public.debate_participants enable row level security;
alter table public.arguments enable row level security;
alter table public.comments enable row level security;
alter table public.comment_replies enable row level security;
alter table public.argument_votes enable row level security;
alter table public.favorite_debates enable row level security;
alter table public.activities enable row level security;
alter table public.notifications enable row level security;

create policy "Profiles are visible to authenticated users" on public.profiles for select to authenticated using(true);
create policy "Users insert own profile" on public.profiles for insert to authenticated with check(auth.uid()=id);
create policy "Users update own profile" on public.profiles for update to authenticated using(auth.uid()=id) with check(auth.uid()=id);
create policy "Debates visible to everyone" on public.debates for select using(true);
create policy "Authenticated users create debates" on public.debates for insert to authenticated with check(auth.uid()=creator_id);
create policy "Creators update debates" on public.debates for update to authenticated using(auth.uid()=creator_id) with check(auth.uid()=creator_id);
create policy "Creators delete debates" on public.debates for delete to authenticated using(auth.uid()=creator_id);
create policy "Participants visible" on public.debate_participants for select using(true);
create policy "Users join as self" on public.debate_participants for insert to authenticated with check(auth.uid()=user_id);
create policy "Users leave own participation" on public.debate_participants for delete to authenticated using(auth.uid()=user_id);
create policy "Arguments visible" on public.arguments for select using(true);
create policy "Users post own arguments" on public.arguments for insert to authenticated with check(auth.uid()=author_id);
create policy "Authors edit arguments" on public.arguments for update to authenticated using(auth.uid()=author_id) with check(auth.uid()=author_id);
create policy "Authors delete arguments" on public.arguments for delete to authenticated using(auth.uid()=author_id);
create policy "Comments visible" on public.comments for select using(true);
create policy "Users post own comments" on public.comments for insert to authenticated with check(auth.uid()=author_id);
create policy "Authors manage comments" on public.comments for all to authenticated using(auth.uid()=author_id) with check(auth.uid()=author_id);
create policy "Replies visible" on public.comment_replies for select using(true);
create policy "Users post own replies" on public.comment_replies for insert to authenticated with check(auth.uid()=author_id);
create policy "Authors manage replies" on public.comment_replies for all to authenticated using(auth.uid()=author_id) with check(auth.uid()=author_id);
create policy "Votes visible" on public.argument_votes for select using(true);
create policy "Users vote as self" on public.argument_votes for insert to authenticated with check(auth.uid()=user_id);
create policy "Users remove own vote" on public.argument_votes for delete to authenticated using(auth.uid()=user_id);
create policy "Favorites private to owner" on public.favorite_debates for select to authenticated using(auth.uid()=user_id);
create policy "Users save own favorites" on public.favorite_debates for insert to authenticated with check(auth.uid()=user_id);
create policy "Users remove own favorites" on public.favorite_debates for delete to authenticated using(auth.uid()=user_id);
create policy "Activities private to owner" on public.activities for select to authenticated using(auth.uid()=user_id);
create policy "Users create own activities" on public.activities for insert to authenticated with check(auth.uid()=user_id);
create policy "Notifications private to owner" on public.notifications for select to authenticated using(auth.uid()=user_id);
create policy "Users update own notifications" on public.notifications for update to authenticated using(auth.uid()=user_id) with check(auth.uid()=user_id);

-- Storage bucket for profile avatars (public read, authenticated owner write).
insert into storage.buckets(id,name,public) values('avatars','avatars',true) on conflict(id) do nothing;
create policy "Avatar images are public" on storage.objects for select using(bucket_id='avatars');
create policy "Users upload own avatar" on storage.objects for insert to authenticated with check(bucket_id='avatars' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "Users update own avatar" on storage.objects for update to authenticated using(bucket_id='avatars' and (storage.foldername(name))[1]=auth.uid()::text) with check(bucket_id='avatars' and (storage.foldername(name))[1]=auth.uid()::text);

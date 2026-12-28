-- DREAMINK өгөгдлийн сан.
-- Supabase → SQL Editor → New query дээр бүхэлд нь хуулж тавиад Run дарна.
-- Дахин ажиллуулахад аюулгүй: өгөгдөл устгахгүй.

-- ---------------------------------------------------------------------------
-- Хүснэгтүүд
-- ---------------------------------------------------------------------------

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  nickname text not null check (char_length(btrim(nickname)) between 1 and 30),
  username text unique check (username ~ '^[a-z0-9_.]{3,20}$'),
  bio text not null default '' check (char_length(bio) <= 120),
  favorite_book text not null default '' check (char_length(favorite_book) <= 80),
  -- avatars bucket доторх зам. Зөвхөн өөрийн хавтас.
  photo_path text check (photo_path like id::text || '/%'),
  created_at timestamptz not null default now()
);

-- author_id хоосон мөрүүд нь апп доторх жишээ номууд.
create table if not exists public.stories (
  id text primary key check (char_length(id) between 1 and 64),
  author_id uuid references public.profiles (id) on delete cascade,
  title text not null check (char_length(title) between 1 and 300),
  body text not null default '' check (char_length(body) <= 2000000),
  delta text check (char_length(delta) <= 8000000),
  genre text not null,
  published boolean not null default false,
  updated_at timestamptz not null default now(),
  -- Жагсаалтад бүтэн бичвэрийг татахгүйн тулд
  excerpt text generated always as (left(body, 300)) stored,
  words integer generated always as (
    case when btrim(body, E' \n\t\r') = '' then 0
    else array_length(regexp_split_to_array(btrim(body, E' \n\t\r'), '\s+'), 1) end
  ) stored
);
create index if not exists stories_author on public.stories (author_id);
create index if not exists stories_published on public.stories (updated_at desc) where published;

create table if not exists public.likes (
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  story_id text not null references public.stories (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, story_id)
);
create index if not exists likes_story on public.likes (story_id);

create table if not exists public.ratings (
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  story_id text not null references public.stories (id) on delete cascade,
  stars smallint not null check (stars between 1 and 5),
  primary key (user_id, story_id)
);
create index if not exists ratings_story on public.ratings (story_id);

create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  story_id text not null references public.stories (id) on delete cascade,
  text text not null check (char_length(btrim(text)) between 1 and 1000),
  created_at timestamptz not null default now()
);
create index if not exists comments_story on public.comments (story_id, created_at desc);
create index if not exists comments_user on public.comments (user_id);

-- "Миний дуртай зохиол"
create table if not exists public.profile_works (
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  story_id text not null references public.stories (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, story_id)
);
create index if not exists profile_works_story on public.profile_works (story_id);

-- Апп доторх сонгодог зохиолууд: сэтгэгдэл, үнэлгээ холбогдох мөрүүд (lib/models/classic_stories.dart)
insert into public.stories (id, title, genre, published)
select id, 'classic', 'demo', true
from unnest(array[
    'mn-khuuchin-khuu', 'mn-shuvuun-saaral', 'mn-soyolyg-gaikhav', 'mn-khudoo-tal',
    'mn-lambugain-nulims', 'mn-tsagaan-sar', 'mn-uzegdeegui-yum', 'mn-minii-nutag',
    'mn-durvun-tsag', 'mn-od', 'mn-khenz-khurga', 'mn-yanag',
    'mn-nuuts-yanag', 'mn-ider-khoyor', 'mn-als-gazar', 'mn-tsenkherlen',
    'mn-guanzny-khuukhen', 'mn-shansonet', 'mn-uvchtunii-duu', 'mn-urgui-bol-bayan',
    'mn-dorno-salkhi', 'mn-terguulegch-tsetseg', 'mn-chiglersen-setgel', 'mn-ulemjiin-chanar',
    'mn-ertnii-yeruul', 'mn-erkhii-mergen', 'mn-khukhuu-namjil', 'mn-temee-ever',
    'mn-arvan-khoyor-jil', 'mn-alun-goa', 'mn-kharaatsai', 'mn-tuulai-arslan',
    'w-match-girl', 'w-star-money', 'w-aesop', 'w-tolstoi',
    'w-chekhov', 'w-gibran', 'w-happy-prince', 'w-magi'
  ]) as id
on conflict (id) do nothing;

-- ---------------------------------------------------------------------------
-- Функцууд
-- ---------------------------------------------------------------------------

-- Бүртгүүлэх үед профайл автоматаар үүснэ.
create or replace function public.create_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, nickname)
  values (
    new.id,
    coalesce(nullif(left(btrim(new.raw_user_meta_data ->> 'name'), 30), ''), 'Reader')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;
revoke execute on function public.create_profile() from public, anon, authenticated;

drop trigger if exists create_profile on auth.users;
create trigger create_profile
  after insert on auth.users
  for each row execute function public.create_profile();

-- Энэ хэрэглэгч тухайн түүхийг уншиж болох уу
create or replace function public.can_read_story(story text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.stories s
    where s.id = story and (s.published or s.author_id = (select auth.uid()))
  );
$$;
revoke execute on function public.can_read_story(text) from public, anon;
grant execute on function public.can_read_story(text) to authenticated;

-- Like, үнэлгээний зөвхөн нийт тоо. Хэн дарсныг хэнд ч харуулахгүй.
create or replace function public.story_stats()
returns table (story_id text, likes bigint, ratings bigint, average numeric)
language sql
stable
security definer
set search_path = ''
as $$
  select s.id,
    (select count(*) from public.likes l where l.story_id = s.id),
    r.total,
    r.average
  from public.stories s
  cross join lateral (
    select count(*) as total, round(avg(stars), 1) as average
    from public.ratings where ratings.story_id = s.id
  ) r
  where s.published or s.author_id = (select auth.uid());
$$;
revoke execute on function public.story_stats() from public, anon;
grant execute on function public.story_stats() to authenticated;

-- ---------------------------------------------------------------------------
-- Эрх: зөвхөн нэвтэрсэн хэрэглэгч, зөвхөн өөрийнхөө зүйлийг өөрчилнө.
-- ---------------------------------------------------------------------------

revoke all on public.profiles, public.stories, public.likes, public.ratings,
  public.comments, public.profile_works from anon, authenticated;

grant select, update (nickname, username, bio, favorite_book, photo_path)
  on public.profiles to authenticated;
grant select, insert, update, delete on public.stories, public.ratings to authenticated;
grant select, insert, delete on public.likes, public.comments, public.profile_works
  to authenticated;

alter table public.profiles enable row level security;
alter table public.stories enable row level security;
alter table public.likes enable row level security;
alter table public.ratings enable row level security;
alter table public.comments enable row level security;
alter table public.profile_works enable row level security;

drop policy if exists "read profiles" on public.profiles;
create policy "read profiles" on public.profiles for select to authenticated using (true);
drop policy if exists "edit own profile" on public.profiles;
create policy "edit own profile" on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

drop policy if exists "read stories" on public.stories;
create policy "read stories" on public.stories for select to authenticated
  using (published or author_id = (select auth.uid()));
drop policy if exists "add own stories" on public.stories;
create policy "add own stories" on public.stories for insert to authenticated
  with check (author_id = (select auth.uid()));
drop policy if exists "edit own stories" on public.stories;
create policy "edit own stories" on public.stories for update to authenticated
  using (author_id = (select auth.uid())) with check (author_id = (select auth.uid()));
drop policy if exists "delete own stories" on public.stories;
create policy "delete own stories" on public.stories for delete to authenticated
  using (author_id = (select auth.uid()));

drop policy if exists "own likes" on public.likes;
create policy "own likes" on public.likes for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()) and public.can_read_story(story_id));

drop policy if exists "own ratings" on public.ratings;
create policy "own ratings" on public.ratings for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()) and public.can_read_story(story_id));

drop policy if exists "read comments" on public.comments;
create policy "read comments" on public.comments for select to authenticated
  using (public.can_read_story(story_id));
drop policy if exists "add own comments" on public.comments;
create policy "add own comments" on public.comments for insert to authenticated
  with check (user_id = (select auth.uid()) and public.can_read_story(story_id));
-- Сэтгэгдлийг бичсэн хүн нь, эсвэл түүхийн зохиолч устгаж болно.
drop policy if exists "delete comments" on public.comments;
create policy "delete comments" on public.comments for delete to authenticated
  using (
    user_id = (select auth.uid())
    or exists (
      select 1 from public.stories s
      where s.id = story_id and s.author_id = (select auth.uid())
    )
  );

drop policy if exists "read profile works" on public.profile_works;
create policy "read profile works" on public.profile_works for select to authenticated
  using (public.can_read_story(story_id));
drop policy if exists "add own profile works" on public.profile_works;
create policy "add own profile works" on public.profile_works for insert to authenticated
  with check (user_id = (select auth.uid()) and public.can_read_story(story_id));
drop policy if exists "delete own profile works" on public.profile_works;
create policy "delete own profile works" on public.profile_works for delete to authenticated
  using (user_id = (select auth.uid()));

-- ---------------------------------------------------------------------------
-- Профайл зураг
-- ---------------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 2097152,
  array['image/jpeg', 'image/png', 'image/webp', 'image/gif'])
on conflict (id) do nothing;

drop policy if exists "read own avatar" on storage.objects;
create policy "read own avatar" on storage.objects for select to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists "add own avatar" on storage.objects;
create policy "add own avatar" on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists "delete own avatar" on storage.objects;
create policy "delete own avatar" on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- ---------------------------------------------------------------------------
-- Зохиолын хавтас
-- ---------------------------------------------------------------------------

-- 'art:<id>' бол апп доторх бэлэн зураг, бусад нь covers bucket доторх зам. Хоосон бол төрлийн зураг.
alter table public.stories add column if not exists cover text
  check (char_length(cover) <= 200 and (cover like 'art:%' or cover like author_id::text || '/%'));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('covers', 'covers', true, 2097152,
  array['image/jpeg', 'image/png', 'image/webp', 'image/gif'])
on conflict (id) do nothing;

drop policy if exists "read own cover" on storage.objects;
create policy "read own cover" on storage.objects for select to authenticated
  using (bucket_id = 'covers' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists "add own cover" on storage.objects;
create policy "add own cover" on storage.objects for insert to authenticated
  with check (bucket_id = 'covers' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists "delete own cover" on storage.objects;
create policy "delete own cover" on storage.objects for delete to authenticated
  using (bucket_id = 'covers' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- ---------------------------------------------------------------------------
-- AI хэрэгслийн өдрийн хязгаар (supabase/functions/ai)
-- ---------------------------------------------------------------------------

create table if not exists public.ai_usage (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  uses integer not null default 1,
  primary key (user_id, day)
);
create index if not exists ai_usage_day on public.ai_usage (day);
alter table public.ai_usage enable row level security;
revoke all on public.ai_usage from anon, authenticated;

-- Нэг хүн өдөрт 10, бүх хүн нийлээд өдөрт 100 удаа. AI үнэтэй тул тоог эндээс өөрчилнө.
create or replace function public.use_ai()
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  today date := (now() at time zone 'Asia/Ulaanbaatar')::date;
  mine integer;
begin
  if (select auth.uid()) is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  -- Зэрэг ирсэн хүсэлтүүд хязгаарыг давахаас сэргийлнэ.
  perform pg_advisory_xact_lock(hashtext('use_ai'));
  select uses into mine from public.ai_usage where user_id = (select auth.uid()) and day = today;
  if mine >= 10 then
    return 'user_limit';
  end if;
  if (select coalesce(sum(uses), 0) from public.ai_usage where day = today) >= 100 then
    return 'app_limit';
  end if;
  insert into public.ai_usage (user_id, day) values ((select auth.uid()), today)
  on conflict (user_id, day) do update set uses = public.ai_usage.uses + 1;
  return 'ok';
end;
$$;
revoke execute on function public.use_ai() from public, anon;
grant execute on function public.use_ai() to authenticated;

-- API шинэ багана, функцийг шууд харна.
notify pgrst, 'reload schema';

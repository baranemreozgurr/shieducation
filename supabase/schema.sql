-- Hedef Akademi veritabanı şeması (Supabase / PostgreSQL)
-- Supabase SQL Editor'da veya psql ile bir kez çalıştırılır. Idempotent'tir.

-- ---------------------------------------------------------------------------
-- Tablolar
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('admin', 'teacher', 'student')),
  full_name text not null,
  email text not null unique,
  title text,
  phone text,
  created_at timestamptz not null default now()
);

create table if not exists public.classes (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  grade text,
  capacity int not null default 24,
  created_at timestamptz not null default now()
);

create table if not exists public.students (
  id uuid primary key references public.profiles(id) on delete cascade,
  student_no text not null unique,
  class_id uuid references public.classes(id) on delete set null,
  exam_type text,
  package text,
  parent_name text,
  parent_phone text,
  advisor_name text,
  created_at timestamptz not null default now()
);

create table if not exists public.teachers (
  id uuid primary key references public.profiles(id) on delete cascade,
  branch text,
  title text,
  code text unique,
  weekly_hours int not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.lessons (
  id uuid primary key default gen_random_uuid(),
  day int not null check (day between 0 and 5),       -- 0 Pazartesi ... 5 Cumartesi
  slot int not null check (slot between 0 and 5),
  class_id uuid not null references public.classes(id) on delete cascade,
  subject text not null,
  topic text not null default '',
  teacher_id uuid references public.teachers(id) on delete set null,
  room text not null default '',
  capacity int not null default 24,
  created_at timestamptz not null default now()
);
create index if not exists lessons_class_day_idx on public.lessons (class_id, day, slot);
create index if not exists lessons_teacher_day_idx on public.lessons (teacher_id, day, slot);

create table if not exists public.attendance (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  date date not null default current_date,
  status int not null check (status in (0, 1, 2)),    -- 0 katıldı, 1 devamsız, 2 izinli
  note text,
  recorded_by uuid references public.profiles(id) on delete set null,
  updated_at timestamptz not null default now(),
  unique (lesson_id, student_id, date)
);
create index if not exists attendance_student_idx on public.attendance (student_id, date desc);

create table if not exists public.etut_slots (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.teachers(id) on delete cascade,
  date date not null,
  start_time text not null,
  end_time text not null,
  room text,
  topic text,
  capacity int not null default 4,
  status text not null default 'open' check (status in ('open', 'closed')),
  created_at timestamptz not null default now()
);
create index if not exists etut_slots_teacher_idx on public.etut_slots (teacher_id, date);

create table if not exists public.etut_appointments (
  id uuid primary key default gen_random_uuid(),
  slot_id uuid not null references public.etut_slots(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  status text not null default 'confirmed' check (status in ('pending', 'confirmed', 'completed', 'cancelled')),
  note text,
  created_at timestamptz not null default now(),
  unique (slot_id, student_id)
);
create index if not exists etut_appointments_student_idx on public.etut_appointments (student_id);

create table if not exists public.exams (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  exam_type text not null,
  exam_date date not null,
  start_time text not null default '09:30',
  location text,
  duration_min int not null default 165,
  class_id uuid references public.classes(id) on delete set null,
  status text not null default 'upcoming' check (status in ('upcoming', 'done')),
  created_at timestamptz not null default now()
);

create table if not exists public.exam_results (
  id uuid primary key default gen_random_uuid(),
  exam_id uuid not null references public.exams(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  net numeric(5, 2) not null,
  score numeric(6, 1),
  rank int,
  created_at timestamptz not null default now(),
  unique (exam_id, student_id)
);

-- ---------------------------------------------------------------------------
-- Yardımcı fonksiyonlar (RLS içinde kullanılır)
-- ---------------------------------------------------------------------------
create or replace function public.my_role()
returns text language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid()
$$;

create or replace function public.teaches_lesson(p_lesson uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.lessons where id = p_lesson and teacher_id = auth.uid())
$$;

create or replace function public.owns_slot(p_slot uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.etut_slots where id = p_slot and teacher_id = auth.uid())
$$;

grant execute on function public.my_role() to authenticated;
grant execute on function public.teaches_lesson(uuid) to authenticated;
grant execute on function public.owns_slot(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- İş kuralları: etüt kontenjanı, haftalık hak, kapalı seans
-- ---------------------------------------------------------------------------
create or replace function public.etut_booking_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_slot public.etut_slots;
  v_booked int;
  v_weekly int;
begin
  if new.status in ('cancelled', 'completed') then
    return new;
  end if;
  select * into v_slot from public.etut_slots where id = new.slot_id;
  if v_slot is null then
    raise exception 'Etüt seansı bulunamadı';
  end if;
  if v_slot.status <> 'open' or v_slot.date < current_date then
    raise exception 'Bu etüt seansı kapalı';
  end if;
  if v_slot.start_time < to_char(now(), 'HH24:MI') and v_slot.date = current_date then
    raise exception 'Bu etüt seansının saati geçti';
  end if;
  select count(*) into v_booked from public.etut_appointments
   where slot_id = new.slot_id and status in ('pending', 'confirmed', 'completed');
  if v_booked >= v_slot.capacity then
    raise exception 'Etüt kontenjanı dolu';
  end if;
  select count(*) into v_weekly
    from public.etut_appointments a
    join public.etut_slots s on s.id = a.slot_id
   where a.student_id = new.student_id
     and a.status in ('pending', 'confirmed', 'completed')
     and date_trunc('week', s.date) = date_trunc('week', v_slot.date);
  if v_weekly >= 4 then
    raise exception 'Haftalık etüt hakkın doldu (4/4)';
  end if;
  return new;
end $$;

drop trigger if exists etut_booking_guard on public.etut_appointments;
create trigger etut_booking_guard
before insert on public.etut_appointments
for each row execute function public.etut_booking_guard();

-- ---------------------------------------------------------------------------
-- Satır düzeyi güvenlik (RLS)
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.classes enable row level security;
alter table public.students enable row level security;
alter table public.teachers enable row level security;
alter table public.lessons enable row level security;
alter table public.attendance enable row level security;
alter table public.etut_slots enable row level security;
alter table public.etut_appointments enable row level security;
alter table public.exams enable row level security;
alter table public.exam_results enable row level security;

-- profiles: herkes okur, sadece yönetici yazar
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select to authenticated using (true);
drop policy if exists profiles_insert_admin on public.profiles;
create policy profiles_insert_admin on public.profiles for insert to authenticated with check (public.my_role() = 'admin');
drop policy if exists profiles_update_admin on public.profiles;
create policy profiles_update_admin on public.profiles for update to authenticated using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- classes
drop policy if exists classes_select on public.classes;
create policy classes_select on public.classes for select to authenticated using (true);
drop policy if exists classes_admin on public.classes;
create policy classes_admin on public.classes for all to authenticated using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- students: okuma herkes, yazma yönetici
drop policy if exists students_select on public.students;
create policy students_select on public.students for select to authenticated using (true);
drop policy if exists students_admin on public.students;
create policy students_admin on public.students for all to authenticated using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- teachers
drop policy if exists teachers_select on public.teachers;
create policy teachers_select on public.teachers for select to authenticated using (true);
drop policy if exists teachers_admin on public.teachers;
create policy teachers_admin on public.teachers for all to authenticated using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- lessons
drop policy if exists lessons_select on public.lessons;
create policy lessons_select on public.lessons for select to authenticated using (true);
drop policy if exists lessons_admin on public.lessons;
create policy lessons_admin on public.lessons for all to authenticated using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- attendance: öğrenci kendi kaydını, öğretmen dersinin kaydını görür/yazar
drop policy if exists attendance_select on public.attendance;
create policy attendance_select on public.attendance for select to authenticated using (
  public.my_role() = 'admin' or student_id = auth.uid() or public.teaches_lesson(lesson_id)
);
drop policy if exists attendance_insert on public.attendance;
create policy attendance_insert on public.attendance for insert to authenticated with check (
  public.my_role() = 'admin' or public.teaches_lesson(lesson_id)
);
drop policy if exists attendance_update on public.attendance;
create policy attendance_update on public.attendance for update to authenticated using (
  public.my_role() = 'admin' or public.teaches_lesson(lesson_id)
) with check (
  public.my_role() = 'admin' or public.teaches_lesson(lesson_id)
);
drop policy if exists attendance_delete on public.attendance;
create policy attendance_delete on public.attendance for delete to authenticated using (
  public.my_role() = 'admin' or public.teaches_lesson(lesson_id)
);

-- etut_slots: herkes okur; öğretmen kendi seansını, yönetici hepsini yazar
drop policy if exists etut_slots_select on public.etut_slots;
create policy etut_slots_select on public.etut_slots for select to authenticated using (true);
drop policy if exists etut_slots_insert on public.etut_slots;
create policy etut_slots_insert on public.etut_slots for insert to authenticated with check (
  public.my_role() = 'admin' or teacher_id = auth.uid()
);
drop policy if exists etut_slots_update on public.etut_slots;
create policy etut_slots_update on public.etut_slots for update to authenticated using (
  public.my_role() = 'admin' or teacher_id = auth.uid()
) with check (
  public.my_role() = 'admin' or teacher_id = auth.uid()
);
drop policy if exists etut_slots_delete on public.etut_slots;
create policy etut_slots_delete on public.etut_slots for delete to authenticated using (
  public.my_role() = 'admin' or teacher_id = auth.uid()
);

-- etut_appointments
drop policy if exists etut_appointments_select on public.etut_appointments;
create policy etut_appointments_select on public.etut_appointments for select to authenticated using (
  public.my_role() = 'admin' or student_id = auth.uid() or public.owns_slot(slot_id)
);
drop policy if exists etut_appointments_insert on public.etut_appointments;
create policy etut_appointments_insert on public.etut_appointments for insert to authenticated with check (
  student_id = auth.uid() or public.my_role() = 'admin'
);
drop policy if exists etut_appointments_update on public.etut_appointments;
create policy etut_appointments_update on public.etut_appointments for update to authenticated using (
  public.my_role() = 'admin' or owns_slot(slot_id) or student_id = auth.uid()
) with check (
  public.my_role() = 'admin' or public.owns_slot(slot_id) or student_id = auth.uid()
);
drop policy if exists etut_appointments_delete on public.etut_appointments;
create policy etut_appointments_delete on public.etut_appointments for delete to authenticated using (
  public.my_role() = 'admin' or public.owns_slot(slot_id) or student_id = auth.uid()
);

-- exams
drop policy if exists exams_select on public.exams;
create policy exams_select on public.exams for select to authenticated using (true);
drop policy if exists exams_admin on public.exams;
create policy exams_admin on public.exams for all to authenticated using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- exam_results: öğrenci kendi sonucunu, öğretmen ve yönetici hepsini görür
drop policy if exists exam_results_select on public.exam_results;
create policy exam_results_select on public.exam_results for select to authenticated using (
  public.my_role() in ('admin', 'teacher') or student_id = auth.uid()
);
drop policy if exists exam_results_write on public.exam_results;
create policy exam_results_write on public.exam_results for all to authenticated using (
  public.my_role() in ('admin', 'teacher')
) with check (
  public.my_role() in ('admin', 'teacher')
);

-- ---------------------------------------------------------------------------
-- Yetkiler
-- ---------------------------------------------------------------------------
grant usage on schema public to authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- ---------------------------------------------------------------------------
-- Etüt doluluk görünümü (öğrenci başkalarının randevularını görmez, sadece sayıyı görür)
-- ---------------------------------------------------------------------------
create or replace view public.etut_slot_availability as
select
  s.id, s.teacher_id, p.full_name as teacher_name, s.date, s.start_time, s.end_time,
  s.room, s.topic, s.capacity, s.status,
  (select count(*) from public.etut_appointments a
    where a.slot_id = s.id and a.status in ('pending', 'confirmed', 'completed'))::int as booked
from public.etut_slots s
join public.profiles p on p.id = s.teacher_id;

grant select on public.etut_slot_availability to authenticated;

-- Yönetici, kayıt sırasında oluşan profil kaydını geri alabilsin
drop policy if exists profiles_delete_admin on public.profiles;
create policy profiles_delete_admin on public.profiles for delete to authenticated using (public.my_role() = 'admin');

-- ---------------------------------------------------------------------------
-- Yönetici: yeni kullanıcı hesabı açma
-- E-posta göndermez, hesabı anında onaylı açar; Supabase e-posta hız sınırına takılmaz.
-- ---------------------------------------------------------------------------
create or replace function public.admin_create_user(p_email text, p_password text, p_full_name text)
returns uuid language plpgsql security definer set search_path = public, auth as $$
declare
  v_uid uuid := gen_random_uuid();
  v_email text := lower(trim(p_email));
begin
  if public.my_role() is distinct from 'admin' then
    raise exception 'Yetkisiz işlem';
  end if;
  if v_email is null or v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'Geçerli bir e-posta adresi gir';
  end if;
  if p_password is null or length(p_password) < 6 then
    raise exception 'Şifre en az 6 karakter olmalı';
  end if;
  if trim(coalesce(p_full_name, '')) = '' then
    raise exception 'Ad soyad zorunlu';
  end if;
  if exists (select 1 from auth.users where email = v_email) then
    raise exception 'Bu e-posta ile kayıtlı bir kullanıcı var';
  end if;

  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, recovery_token, email_change_token_new, email_change,
    email_change_token_current, phone_change, phone_change_token, reauthentication_token
  ) values (
    '00000000-0000-0000-0000-000000000000', v_uid, 'authenticated', 'authenticated', v_email,
    extensions.crypt(p_password, extensions.gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}'::jsonb, jsonb_build_object('full_name', trim(p_full_name)),
    now(), now(), '', '', '', '', '', '', '', ''
  );

  insert into auth.identities (id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at)
  values (
    gen_random_uuid(), v_uid,
    jsonb_build_object('sub', v_uid::text, 'email', v_email, 'email_verified', true, 'phone_verified', false),
    'email', v_uid::text, now(), now(), now()
  );
  return v_uid;
end $$;

revoke all on function public.admin_create_user(text, text, text) from public;
grant execute on function public.admin_create_user(text, text, text) to authenticated;

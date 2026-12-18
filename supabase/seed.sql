-- Hedef Akademi örnek veriler (bir kez çalıştırılır).
-- Tüm demo hesapların şifresi: Hedef2026!
--
-- Giriş hesapları:
--   yonetici@hedefakademi.com  (Dr. Kemal Arslan - Yönetici)
--   ogretmen@hedefakademi.com  (Ahmet Yılmaz - Matematik Öğretmeni)
--   ogrenci@hedefakademi.com   (Ahmet Yılmaz - 12-A Öğrencisi)

do $$
declare r record; v_uid uuid;
begin
  for r in select * from (values
    ('00000000-0000-4000-8000-000000000001'::uuid, 'yonetici@hedefakademi.com', 'Dr. Kemal Arslan'),
    ('00000000-0000-4000-8000-000000000101'::uuid, 'ogretmen@hedefakademi.com', 'Ahmet Yılmaz'),
    ('00000000-0000-4000-8000-000000000102'::uuid, 'murat.kaya@hedefakademi.com', 'Murat Kaya'),
    ('00000000-0000-4000-8000-000000000103'::uuid, 'selin.demir@hedefakademi.com', 'Selin Demir'),
    ('00000000-0000-4000-8000-000000000104'::uuid, 'zeynep.arslan@hedefakademi.com', 'Zeynep Arslan'),
    ('00000000-0000-4000-8000-000000000105'::uuid, 'mehmet.kaya@hedefakademi.com', 'Mehmet Kaya'),
    ('00000000-0000-4000-8000-000000000201'::uuid, 'ogrenci@hedefakademi.com', 'Ahmet Yılmaz'),
    ('00000000-0000-4000-8000-000000000202'::uuid, 'mehmet.kaya@ogrenci.hedefakademi.com', 'Mehmet Kaya'),
    ('00000000-0000-4000-8000-000000000203'::uuid, 'elif.demir@ogrenci.hedefakademi.com', 'Elif Demir'),
    ('00000000-0000-4000-8000-000000000204'::uuid, 'zeynep.arslan@ogrenci.hedefakademi.com', 'Zeynep Arslan'),
    ('00000000-0000-4000-8000-000000000205'::uuid, 'can.ozkan@ogrenci.hedefakademi.com', 'Can Özkan'),
    ('00000000-0000-4000-8000-000000000206'::uuid, 'burak.sahin@ogrenci.hedefakademi.com', 'Burak Şahin'),
    ('00000000-0000-4000-8000-000000000207'::uuid, 'emre.arslan@ogrenci.hedefakademi.com', 'Emre Arslan'),
    ('00000000-0000-4000-8000-000000000208'::uuid, 'dilek.yurtsever@ogrenci.hedefakademi.com', 'Dilek Yurtsever')
  ) v(id, email, name)
  loop
    v_uid := r.id;
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      confirmation_token, recovery_token, email_change_token_new, email_change,
      email_change_token_current, phone_change, phone_change_token, reauthentication_token
    ) values (
      '00000000-0000-0000-0000-000000000000', v_uid, 'authenticated', 'authenticated', r.email,
      extensions.crypt('Hedef2026!', extensions.gen_salt('bf')), now(),
      '{"provider":"email","providers":["email"]}'::jsonb, jsonb_build_object('full_name', r.name),
      now(), now(), '', '', '', '', '', '', '', ''
    ) on conflict (id) do nothing;

    insert into auth.identities (id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at)
    values (
      gen_random_uuid(), v_uid,
      jsonb_build_object('sub', v_uid::text, 'email', r.email, 'email_verified', true, 'phone_verified', false),
      'email', v_uid::text, now(), now(), now()
    ) on conflict do nothing;
  end loop;
end $$;

-- Profiller
insert into public.profiles (id, role, full_name, email, title, phone) values
  ('00000000-0000-4000-8000-000000000001', 'admin',   'Dr. Kemal Arslan', 'yonetici@hedefakademi.com', 'Kurum Müdürü & Genel Koordinatör', '0532 000 00 01'),
  ('00000000-0000-4000-8000-000000000101', 'teacher', 'Ahmet Yılmaz',    'ogretmen@hedefakademi.com', 'Matematik Zümre Başkanı • Kıdemli Eğitmen', '0532 000 01 01'),
  ('00000000-0000-4000-8000-000000000102', 'teacher', 'Murat Kaya',      'murat.kaya@hedefakademi.com', 'Fizik Öğretmeni', '0532 000 01 02'),
  ('00000000-0000-4000-8000-000000000103', 'teacher', 'Selin Demir',     'selin.demir@hedefakademi.com', 'Türkçe / Edebiyat Öğretmeni', '0532 000 01 03'),
  ('00000000-0000-4000-8000-000000000104', 'teacher', 'Zeynep Arslan',   'zeynep.arslan@hedefakademi.com', 'Kimya / Biyoloji Öğretmeni', '0532 000 01 04'),
  ('00000000-0000-4000-8000-000000000105', 'teacher', 'Mehmet Kaya',     'mehmet.kaya@hedefakademi.com', 'Geometri Öğretmeni', '0532 000 01 05'),
  ('00000000-0000-4000-8000-000000000201', 'student', 'Ahmet Yılmaz',    'ogrenci@hedefakademi.com', '12–A Sayısal', '0532 000 02 01'),
  ('00000000-0000-4000-8000-000000000202', 'student', 'Mehmet Kaya',     'mehmet.kaya@ogrenci.hedefakademi.com', '12–A Sayısal', null),
  ('00000000-0000-4000-8000-000000000203', 'student', 'Elif Demir',      'elif.demir@ogrenci.hedefakademi.com', '12–A Sayısal', null),
  ('00000000-0000-4000-8000-000000000204', 'student', 'Zeynep Arslan',   'zeynep.arslan@ogrenci.hedefakademi.com', '12–A Sayısal', null),
  ('00000000-0000-4000-8000-000000000205', 'student', 'Can Özkan',       'can.ozkan@ogrenci.hedefakademi.com', '12–A Sayısal', null),
  ('00000000-0000-4000-8000-000000000206', 'student', 'Burak Şahin',     'burak.sahin@ogrenci.hedefakademi.com', '12–A Sayısal', null),
  ('00000000-0000-4000-8000-000000000207', 'student', 'Emre Arslan',     'emre.arslan@ogrenci.hedefakademi.com', '12–B Sayısal', null),
  ('00000000-0000-4000-8000-000000000208', 'student', 'Dilek Yurtsever', 'dilek.yurtsever@ogrenci.hedefakademi.com', '11–A Sayısal', null)
on conflict (id) do nothing;

-- Sınıflar
insert into public.classes (id, name, grade, capacity) values
  ('00000000-0000-4000-8000-000000001001', '12–A Sayısal', '12', 24),
  ('00000000-0000-4000-8000-000000001002', '12–B Sayısal', '12', 24),
  ('00000000-0000-4000-8000-000000001003', '11–A Sayısal', '11', 24),
  ('00000000-0000-4000-8000-000000001004', '12–C Eşit Ağırlık', '12', 24)
on conflict (id) do nothing;

-- Öğretmenler
insert into public.teachers (id, branch, title, code, weekly_hours, is_active) values
  ('00000000-0000-4000-8000-000000000101', 'Matematik', 'Matematik Zümre Başkanı', 'T-104', 26, true),
  ('00000000-0000-4000-8000-000000000102', 'Fizik', 'Fizik Öğretmeni', 'T-112', 18, true),
  ('00000000-0000-4000-8000-000000000103', 'Türkçe / Edebiyat', 'Türkçe / Edebiyat Öğretmeni', 'T-108', 20, true),
  ('00000000-0000-4000-8000-000000000104', 'Kimya / Biyoloji', 'Kimya / Biyoloji Öğretmeni', 'T-121', 22, true),
  ('00000000-0000-4000-8000-000000000105', 'Geometri', 'Geometri Öğretmeni', 'T-115', 16, true)
on conflict (id) do nothing;

-- Öğrenciler
insert into public.students (id, student_no, class_id, exam_type, package, parent_name, parent_phone, advisor_name) values
  ('00000000-0000-4000-8000-000000000201', '20261234', '00000000-0000-4000-8000-000000001001', 'YKS – Sayısal', 'YKS Tam Hazırlık', 'Hasan Yılmaz', '0532 000 03 01', 'Ahmet Yılmaz (Matematik Zümre Bşk.)'),
  ('00000000-0000-4000-8000-000000000202', '20261102', '00000000-0000-4000-8000-000000001001', 'YKS – Sayısal', 'YKS Tam Hazırlık', 'Kemal Kaya', '0532 000 03 02', 'Ahmet Yılmaz (Matematik Zümre Bşk.)'),
  ('00000000-0000-4000-8000-000000000203', '20261450', '00000000-0000-4000-8000-000000001001', 'YKS – Sayısal', 'YKS Tam Hazırlık', 'Ayşe Demir', '0532 000 03 03', 'Ahmet Yılmaz (Matematik Zümre Bşk.)'),
  ('00000000-0000-4000-8000-000000000204', '20261188', '00000000-0000-4000-8000-000000001001', 'YKS – Sayısal', 'YKS Tam Hazırlık', 'Fatma Arslan', '0532 000 03 04', 'Ahmet Yılmaz (Matematik Zümre Bşk.)'),
  ('00000000-0000-4000-8000-000000000205', '20261309', '00000000-0000-4000-8000-000000001001', 'YKS – Sayısal', 'YKS Tam Hazırlık', 'Osman Özkan', '0532 000 03 05', 'Ahmet Yılmaz (Matematik Zümre Bşk.)'),
  ('00000000-0000-4000-8000-000000000206', '20261412', '00000000-0000-4000-8000-000000001001', 'YKS – Sayısal', 'YKS Tam Hazırlık', 'İsmail Şahin', '0532 000 03 06', 'Ahmet Yılmaz (Matematik Zümre Bşk.)'),
  ('00000000-0000-4000-8000-000000000207', '20261120', '00000000-0000-4000-8000-000000001002', 'YKS – Sayısal', 'YKS VIP Tam Hazırlık', 'Ali Arslan', '0532 000 03 07', 'Selin Demir (Geometri Zümresi)'),
  ('00000000-0000-4000-8000-000000000208', '20261210', '00000000-0000-4000-8000-000000001003', 'YKS – Sayısal', 'YKS Tam Hazırlık', 'Hüseyin Yurtsever', '0532 000 03 08', 'Mehmet Kaya (TYT Geometri)')
on conflict (id) do nothing;

-- Ders programı (salon: C=12-A, B=12-B, D=11-A, E=12-C)
insert into public.lessons (id, day, slot, class_id, subject, topic, teacher_id, room, capacity) values
  -- 12–A Sayısal / Pazartesi
  ('10000000-0000-4000-8000-000000000001', 0, 0, '00000000-0000-4000-8000-000000001001', 'Matematik', 'Türev', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000002', 0, 1, '00000000-0000-4000-8000-000000001001', 'Fizik', 'Elektromanyetizma', '00000000-0000-4000-8000-000000000102', 'Fizik Lab 1', 20),
  ('10000000-0000-4000-8000-000000000003', 0, 3, '00000000-0000-4000-8000-000000001001', 'Geometri', 'Çemberde Açılar', '00000000-0000-4000-8000-000000000105', 'Derslik 204', 24),
  -- 12–A Salı
  ('10000000-0000-4000-8000-000000000004', 1, 0, '00000000-0000-4000-8000-000000001001', 'Türkçe / Edebiyat', 'Paragraf Taktikleri', '00000000-0000-4000-8000-000000000103', 'Derslik 102', 24),
  ('10000000-0000-4000-8000-000000000005', 1, 1, '00000000-0000-4000-8000-000000001001', 'Matematik', 'Fonksiyonlar', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000006', 1, 3, '00000000-0000-4000-8000-000000001001', 'Kimya', 'Gaz Yasaları', '00000000-0000-4000-8000-000000000104', 'Derslik 301', 24),
  ('10000000-0000-4000-8000-000000000007', 1, 4, '00000000-0000-4000-8000-000000001001', 'Geometri', 'Çemberde Açılar', '00000000-0000-4000-8000-000000000105', 'Derslik 204', 24),
  -- 12–A Çarşamba
  ('10000000-0000-4000-8000-000000000008', 2, 0, '00000000-0000-4000-8000-000000001001', 'Kimya', 'Gaz Yasaları', '00000000-0000-4000-8000-000000000104', 'Derslik 301', 24),
  ('10000000-0000-4000-8000-000000000009', 2, 1, '00000000-0000-4000-8000-000000001001', 'Biyoloji', 'Hücre Bölünmesi', '00000000-0000-4000-8000-000000000104', 'Derslik 301', 24),
  ('10000000-0000-4000-8000-000000000010', 2, 2, '00000000-0000-4000-8000-000000001001', 'Matematik', 'İntegral', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000011', 2, 4, '00000000-0000-4000-8000-000000001001', 'Türkçe / Edebiyat', 'Paragraf Taktikleri', '00000000-0000-4000-8000-000000000103', 'Derslik 102', 24),
  -- 12–A Perşembe
  ('10000000-0000-4000-8000-000000000012', 3, 0, '00000000-0000-4000-8000-000000001001', 'Fizik', 'Kuvvet ve Hareket', '00000000-0000-4000-8000-000000000102', 'Fizik Lab 1', 20),
  ('10000000-0000-4000-8000-000000000013', 3, 1, '00000000-0000-4000-8000-000000001001', 'Matematik', 'Belirli İntegral Uygulamaları', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000014', 3, 2, '00000000-0000-4000-8000-000000001001', 'Türkçe / Edebiyat', 'Paragraf Taktikleri', '00000000-0000-4000-8000-000000000103', 'Derslik 102', 24),
  ('10000000-0000-4000-8000-000000000015', 3, 3, '00000000-0000-4000-8000-000000001001', 'Kimya', 'Gaz Yasaları', '00000000-0000-4000-8000-000000000104', 'Derslik 301', 24),
  ('10000000-0000-4000-8000-000000000016', 3, 4, '00000000-0000-4000-8000-000000001001', 'Geometri', 'Çemberde Açılar', '00000000-0000-4000-8000-000000000105', 'Derslik 204', 24),
  -- 12–A Cuma
  ('10000000-0000-4000-8000-000000000017', 4, 0, '00000000-0000-4000-8000-000000001001', 'Matematik', 'İntegral', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000018', 4, 1, '00000000-0000-4000-8000-000000001001', 'Fizik', 'Kuvvet ve Hareket', '00000000-0000-4000-8000-000000000102', 'Fizik Lab 1', 20),
  ('10000000-0000-4000-8000-000000000019', 4, 3, '00000000-0000-4000-8000-000000001001', 'Biyoloji', 'Hücre Bölünmesi', '00000000-0000-4000-8000-000000000104', 'Derslik 301', 24),
  ('10000000-0000-4000-8000-000000000020', 4, 5, '00000000-0000-4000-8000-000000001001', 'Geometri', 'Çemberde Açılar', '00000000-0000-4000-8000-000000000105', 'Derslik 204', 24),
  -- 12–A Cumartesi
  ('10000000-0000-4000-8000-000000000021', 5, 0, '00000000-0000-4000-8000-000000001001', 'Türkçe / Edebiyat', 'Deneme Analizi', '00000000-0000-4000-8000-000000000103', 'Derslik 102', 24),
  ('10000000-0000-4000-8000-000000000022', 5, 1, '00000000-0000-4000-8000-000000001001', 'Matematik', 'Deneme Çözümü', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),

  -- 12–B Sayısal / Pazartesi
  ('10000000-0000-4000-8000-000000000101', 0, 0, '00000000-0000-4000-8000-000000001002', 'Fizik', 'Elektromanyetizma', '00000000-0000-4000-8000-000000000102', 'Fizik Lab 1', 20),
  ('10000000-0000-4000-8000-000000000102', 0, 1, '00000000-0000-4000-8000-000000001002', 'Matematik', 'Türev', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000103', 0, 2, '00000000-0000-4000-8000-000000001002', 'Kimya', 'Gaz Yasaları', '00000000-0000-4000-8000-000000000104', 'Derslik 301', 24),
  ('10000000-0000-4000-8000-000000000104', 0, 4, '00000000-0000-4000-8000-000000001002', 'Türkçe / Edebiyat', 'Paragraf Taktikleri', '00000000-0000-4000-8000-000000000103', 'Derslik 102', 24),
  -- 12–B Salı
  ('10000000-0000-4000-8000-000000000105', 1, 0, '00000000-0000-4000-8000-000000001002', 'Matematik', 'Fonksiyonlar', '00000000-0000-4000-8000-000000000101', 'Derslik 206', 24),
  ('10000000-0000-4000-8000-000000000106', 1, 1, '00000000-0000-4000-8000-000000001002', 'Türkçe / Edebiyat', 'Paragraf Taktikleri', '00000000-0000-4000-8000-000000000103', 'Derslik 102', 24),
  ('10000000-0000-4000-8000-000000000107', 1, 2, '00000000-0000-4000-8000-000000001002', 'Biyoloji', 'Hücre Bölünmesi', '00000000-0000-4000-8000-000000000104', 'Derslik 301', 24),
  ('10000000-0000-4000-8000-000000000108', 1, 4, '00000000-0000-4000-8000-000000001002', 'Fizik', 'Kuvvet ve Hareket', '00000000-0000-4000-8000-000000000102', 'Fizik Lab 1', 20),
  -- 12–B Çarşamba
  ('10000000-0000-4000-8000-000000000109', 2, 0, '00000000-0000-4000-8000-000000001002', 'Geometri', 'Çemberde Açılar', '00000000-0000-4000-8000-000000000105', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000110', 2, 1, '00000000-0000-4000-8000-000000001002', 'Kimya', 'Gaz Yasaları', '00000000-0000-4000-8000-000000000104', 'Derslik 301', 24),
  ('10000000-0000-4000-8000-000000000111', 2, 3, '00000000-0000-4000-8000-000000001002', 'Matematik', 'İntegral', '00000000-0000-4000-8000-000000000101', 'Derslik 206', 24),
  -- 12–B Perşembe
  ('10000000-0000-4000-8000-000000000112', 3, 0, '00000000-0000-4000-8000-000000001002', 'Türkçe / Edebiyat', 'Paragraf Taktikleri', '00000000-0000-4000-8000-000000000103', 'Derslik 102', 24),
  ('10000000-0000-4000-8000-000000000113', 3, 1, '00000000-0000-4000-8000-000000001002', 'Fizik', 'Kuvvet ve Hareket', '00000000-0000-4000-8000-000000000102', 'Fizik Lab 1', 20),
  ('10000000-0000-4000-8000-000000000114', 3, 3, '00000000-0000-4000-8000-000000001002', 'Matematik', 'Belirli İntegral Uygulamaları', '00000000-0000-4000-8000-000000000101', 'Derslik 206', 24),
  ('10000000-0000-4000-8000-000000000115', 3, 4, '00000000-0000-4000-8000-000000001002', 'Kimya', 'Gaz Yasaları', '00000000-0000-4000-8000-000000000104', 'Derslik 301', 24),
  -- 12–B Cuma
  ('10000000-0000-4000-8000-000000000116', 4, 0, '00000000-0000-4000-8000-000000001002', 'Matematik', 'Türev', '00000000-0000-4000-8000-000000000101', 'Derslik 206', 24),
  ('10000000-0000-4000-8000-000000000117', 4, 2, '00000000-0000-4000-8000-000000001002', 'Biyoloji', 'Hücre Bölünmesi', '00000000-0000-4000-8000-000000000104', 'Derslik 301', 24),
  ('10000000-0000-4000-8000-000000000118', 4, 3, '00000000-0000-4000-8000-000000001002', 'Geometri', 'Çemberde Açılar', '00000000-0000-4000-8000-000000000105', 'Derslik 204', 24),
  -- 12–B Cumartesi
  ('10000000-0000-4000-8000-000000000119', 5, 0, '00000000-0000-4000-8000-000000001002', 'Türkçe / Edebiyat', 'Deneme Analizi', '00000000-0000-4000-8000-000000000103', 'Derslik 102', 24),

  -- 11–A Sayısal
  ('10000000-0000-4000-8000-000000000201', 0, 2, '00000000-0000-4000-8000-000000001003', 'Matematik', 'Fonksiyonlar', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000202', 0, 3, '00000000-0000-4000-8000-000000001003', 'Fizik', 'Kuvvet ve Hareket', '00000000-0000-4000-8000-000000000102', 'Fizik Lab 1', 20),
  ('10000000-0000-4000-8000-000000000203', 1, 1, '00000000-0000-4000-8000-000000001003', 'Türkçe / Edebiyat', 'Paragraf Taktikleri', '00000000-0000-4000-8000-000000000103', 'Derslik 102', 24),
  ('10000000-0000-4000-8000-000000000204', 1, 2, '00000000-0000-4000-8000-000000001003', 'Geometri', 'Çemberde Açılar', '00000000-0000-4000-8000-000000000105', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000205', 2, 0, '00000000-0000-4000-8000-000000001003', 'Biyoloji', 'Hücre Bölünmesi', '00000000-0000-4000-8000-000000000104', 'Derslik 301', 24),
  ('10000000-0000-4000-8000-000000000206', 2, 1, '00000000-0000-4000-8000-000000001003', 'Matematik', 'İntegral', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000207', 3, 1, '00000000-0000-4000-8000-000000001003', 'Kimya', 'Gaz Yasaları', '00000000-0000-4000-8000-000000000104', 'Derslik 301', 24),
  ('10000000-0000-4000-8000-000000000208', 4, 0, '00000000-0000-4000-8000-000000001003', 'Matematik', 'Fonksiyonlar', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000209', 5, 1, '00000000-0000-4000-8000-000000001003', 'Matematik', 'Deneme Çözümü', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),

  -- 12–C Eşit Ağırlık
  ('10000000-0000-4000-8000-000000000301', 0, 0, '00000000-0000-4000-8000-000000001004', 'Türkçe / Edebiyat', 'Paragraf Taktikleri', '00000000-0000-4000-8000-000000000103', 'Derslik 102', 24),
  ('10000000-0000-4000-8000-000000000302', 0, 1, '00000000-0000-4000-8000-000000001004', 'Matematik', 'Türev', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000303', 1, 0, '00000000-0000-4000-8000-000000001004', 'Matematik', 'Fonksiyonlar', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000304', 1, 3, '00000000-0000-4000-8000-000000001004', 'Türkçe / Edebiyat', 'Paragraf Taktikleri', '00000000-0000-4000-8000-000000000103', 'Derslik 102', 24),
  ('10000000-0000-4000-8000-000000000305', 2, 0, '00000000-0000-4000-8000-000000001004', 'Geometri', 'Çemberde Açılar', '00000000-0000-4000-8000-000000000105', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000306', 2, 1, '00000000-0000-4000-8000-000000001004', 'Matematik', 'İntegral', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000307', 3, 0, '00000000-0000-4000-8000-000000001004', 'Türkçe / Edebiyat', 'Paragraf Taktikleri', '00000000-0000-4000-8000-000000000103', 'Derslik 102', 24),
  ('10000000-0000-4000-8000-000000000308', 3, 1, '00000000-0000-4000-8000-000000001004', 'Matematik', 'Belirli İntegral Uygulamaları', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24),
  ('10000000-0000-4000-8000-000000000309', 4, 0, '00000000-0000-4000-8000-000000001004', 'Matematik', 'Türev', '00000000-0000-4000-8000-000000000101', 'Derslik 204', 24)
on conflict (id) do nothing;

-- Geçmiş yoklamalar (12–A öğrencileri, son 2 hafta içindeki dersler)
insert into public.attendance (lesson_id, student_id, date, status, note, recorded_by)
select l.id, s.id,
       (current_date - ((extract(dow from current_date)::int + 6) % 7) - 7 + l.day)::date,
       case
         when s.id = '00000000-0000-4000-8000-000000000205' and l.subject = 'Fizik' then 1
         when s.id = '00000000-0000-4000-8000-000000000204' and l.subject = 'Kimya' then 2
         when s.id = '00000000-0000-4000-8000-000000000202' and l.subject = 'Fizik' then 1
         when s.id = '00000000-0000-4000-8000-000000000206' and l.subject = 'Matematik' then 1
         else 0
       end,
       null, l.teacher_id
  from public.lessons l
  join public.students s on s.class_id = l.class_id
 where l.class_id = '00000000-0000-4000-8000-000000001001'
   and s.id in ('00000000-0000-4000-8000-000000000201','00000000-0000-4000-8000-000000000202','00000000-0000-4000-8000-000000000203','00000000-0000-4000-8000-000000000204','00000000-0000-4000-8000-000000000205','00000000-0000-4000-8000-000000000206')
on conflict (lesson_id, student_id, date) do nothing;

-- Denemeler
insert into public.exams (id, title, exam_type, exam_date, start_time, location, duration_min, class_id, status) values
  ('20000000-0000-4000-8000-000000000001', 'TYT Genel Deneme 12', 'YKS – Sayısal', current_date - 10, '09:30', 'A Blok • Salon 3', 165, '00000000-0000-4000-8000-000000001001', 'done'),
  ('20000000-0000-4000-8000-000000000002', 'TYT Genel Deneme 13', 'YKS – Sayısal', current_date - 3, '09:30', 'A Blok • Salon 3', 165, '00000000-0000-4000-8000-000000001001', 'done'),
  ('20000000-0000-4000-8000-000000000003', 'TYT Genel Deneme 14', 'YKS – Sayısal', current_date + 4, '09:30', 'A Blok • Salon 3', 165, '00000000-0000-4000-8000-000000001001', 'upcoming'),
  ('20000000-0000-4000-8000-000000000004', 'LGS Genel Deneme 8', 'LGS – 8. Sınıf', current_date + 6, '10:00', 'B Blok • Salon 1', 155, null, 'upcoming')
on conflict (id) do nothing;

-- Deneme sonuçları (12–A öğrencileri)
insert into public.exam_results (exam_id, student_id, net, score, rank) values
  ('20000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000201', 70.00, 390.5, 24),
  ('20000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000201', 72.50, 405.0, 18),
  ('20000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000202', 58.50, 330.0, 64),
  ('20000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000203', 66.00, 369.0, 31),
  ('20000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000204', 61.00, 342.5, 52),
  ('20000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000205', 54.00, 305.0, 81),
  ('20000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000206', 49.50, 281.0, 97)
on conflict (exam_id, student_id) do nothing;

-- Etüt seansları (öğretmen Ahmet Yılmaz ve Murat Kaya)
insert into public.etut_slots (id, teacher_id, date, start_time, end_time, room, topic, capacity, status) values
  ('30000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', current_date + 1, '15:00', '16:00', 'Etüt Odası B–04', 'Soru Çözümü & Birebir Etüt Seansı', 4, 'open'),
  ('30000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000101', current_date + 2, '15:00', '16:00', 'Etüt Odası B–04', 'Soru Çözümü & Birebir Etüt Seansı', 4, 'open'),
  ('30000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000101', current_date + 3, '16:00', '17:00', 'Etüt Odası B–04', 'TYT Deneme Analizi', 4, 'open'),
  ('30000000-0000-4000-8000-000000000004', '00000000-0000-4000-8000-000000000102', current_date + 1, '14:00', '15:00', 'Fizik Lab 1', 'Kuvvet ve Hareket Soru Çözümü', 2, 'open'),
  ('30000000-0000-4000-8000-000000000005', '00000000-0000-4000-8000-000000000102', current_date - 1, '14:00', '15:00', 'Fizik Lab 1', 'Elektromanyetizma Soru Çözümü', 2, 'closed'),
  ('30000000-0000-4000-8000-000000000006', '00000000-0000-4000-8000-000000000102', current_date - 2, '14:00', '15:00', 'Fizik Lab 1', 'Kuvvet ve Hareket Soru Çözümü', 2, 'closed')
on conflict (id) do nothing;

-- Etüt randevuları
insert into public.etut_appointments (slot_id, student_id, status) values
  ('30000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000204', 'confirmed'),
  ('30000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000205', 'confirmed'),
  ('30000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000203', 'confirmed'),
  ('30000000-0000-4000-8000-000000000004', '00000000-0000-4000-8000-000000000207', 'confirmed'),
  ('30000000-0000-4000-8000-000000000005', '00000000-0000-4000-8000-000000000201', 'completed'),
  ('30000000-0000-4000-8000-000000000006', '00000000-0000-4000-8000-000000000201', 'completed')
on conflict (slot_id, student_id) do nothing;

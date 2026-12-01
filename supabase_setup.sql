-- =====================================================================
-- Plant Cloud: ตั้งค่าฐานข้อมูลและที่เก็บรูปภาพใน Supabase
-- วิธีใช้: Supabase Dashboard > SQL Editor > New query > วางทั้งไฟล์ > Run
-- รันซ้ำได้ ไม่ทำให้ข้อมูลเดิมหาย
-- ต้องมีตาราง admin_users (user_id, role, enabled) อยู่แล้ว (ใช้ตอน login)
-- =====================================================================

-- 1) ฟังก์ชันตรวจสอบว่าผู้ใช้ปัจจุบันเป็น admin หรือไม่
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.admin_users
    where user_id = auth.uid() and role = 'admin' and enabled = true
  );
$$;

-- 2) ตารางพรรณไม้
create table if not exists public.plants (
  id         uuid primary key default gen_random_uuid(),
  code       text not null unique,
  name       text not null,
  sci_name   text default '',
  location   text not null,
  images     text[] not null default '{}',   -- เก็บ public URL ของรูป (สูงสุด 5 รูป)
  created_at timestamptz not null default now()
);

-- ถ้ามีตาราง plants อยู่ก่อนแล้ว (โครงสร้างไม่ครบ) ให้เติมคอลัมน์ที่ขาด
alter table public.plants add column if not exists code       text;
alter table public.plants add column if not exists name       text;
alter table public.plants add column if not exists sci_name   text default '';
alter table public.plants add column if not exists location   text;
alter table public.plants add column if not exists images     text[] not null default '{}';
alter table public.plants add column if not exists created_at timestamptz not null default now();
create unique index if not exists plants_code_unique on public.plants (code);

alter table public.plants enable row level security;

drop policy if exists "plants_public_read"  on public.plants;
drop policy if exists "plants_admin_insert" on public.plants;
drop policy if exists "plants_admin_update" on public.plants;
drop policy if exists "plants_admin_delete" on public.plants;

create policy "plants_public_read"  on public.plants for select using (true);
create policy "plants_admin_insert" on public.plants for insert with check (public.is_admin());
create policy "plants_admin_update" on public.plants for update using (public.is_admin()) with check (public.is_admin());
create policy "plants_admin_delete" on public.plants for delete using (public.is_admin());

-- 3) Bucket เก็บรูปภาพ (public = ทุกคนดูรูปได้)
insert into storage.buckets (id, name, public)
values ('plant-images', 'plant-images', true)
on conflict (id) do update set public = true;

drop policy if exists "plant_images_public_read"  on storage.objects;
drop policy if exists "plant_images_admin_insert" on storage.objects;
drop policy if exists "plant_images_admin_update" on storage.objects;
drop policy if exists "plant_images_admin_delete" on storage.objects;

create policy "plant_images_public_read"  on storage.objects for select
  using (bucket_id = 'plant-images');
create policy "plant_images_admin_insert" on storage.objects for insert
  with check (bucket_id = 'plant-images' and public.is_admin());
create policy "plant_images_admin_update" on storage.objects for update
  using (bucket_id = 'plant-images' and public.is_admin());
create policy "plant_images_admin_delete" on storage.objects for delete
  using (bucket_id = 'plant-images' and public.is_admin());

-- 4) ข้อมูลตัวอย่าง 9 รายการ (ข้ามถ้ามีรหัสนั้นอยู่แล้ว)
insert into public.plants (code, name, sci_name, location)
select v.code, v.name, v.sci_name, v.location
from (values
  ('P001', 'มะม่วง',      'Mangifera indica',          'อาคารเรียน 1'),
  ('P002', 'ลีลาวดี',     'Plumeria rubra',            'สวนหน้าอาคาร'),
  ('P003', 'กุหลาบ',      'Rosa chinensis',            'สวนหย่อมหน้าอาคาร'),
  ('P004', 'เฟื่องฟ้า',    'Bougainvillea spectabilis', 'ริมรั้ววิทยาลัย'),
  ('P005', 'เข็ม',        'Ixora coccinea',            'สวนหน้าอาคาร'),
  ('P006', 'ต้นมะขาม',    'Tamarindus indica',         'สวนหน้าอาคาร3'),
  ('P007', 'รายการที่ 7', 'Sample Science Name',       'บริเวณโรงเรียน'),
  ('P008', 'รายการที่ 8', 'Sample Science Name',       'บริเวณโรงเรียน'),
  ('P009', 'รายการที่ 9', 'Sample Science Name',       'บริเวณโรงเรียน')
) as v(code, name, sci_name, location)
where not exists (select 1 from public.plants p where p.code = v.code);

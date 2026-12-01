-- ใส่รูปตัวอย่างให้พรรณไม้ P001–P009 (ไฟล์รูปอยู่ในโฟลเดอร์ images/ ของเว็บ)
-- วิธีใช้: Supabase > SQL Editor > New query > วางทั้งไฟล์ > Run
-- อัปเดตเฉพาะรายการที่ยังไม่มีรูป จึงไม่ทับรูปที่อัปโหลดเองไว้แล้ว
update public.plants p
set images = array[v.url]
from (values
  ('P001', '/images/P001.jpg'),
  ('P002', '/images/P002.jpg'),
  ('P003', '/images/P003.jpg'),
  ('P004', '/images/P004.jpg'),
  ('P005', '/images/P005.jpg'),
  ('P006', '/images/P006.jpg'),
  ('P007', '/images/P007.jpg'),
  ('P008', '/images/P008.jpg'),
  ('P009', '/images/P009.jpg')
) as v(code, url)
where p.plant_code = v.code
  and coalesce(array_length(p.images, 1), 0) = 0;

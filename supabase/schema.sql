create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null,
  email text not null unique,
  class_name text not null,
  role text not null default 'student' check (role in ('student', 'admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.categories (
  name text primary key,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.materials (
  id text primary key,
  title text not null,
  category text not null,
  description text not null,
  content text not null,
  important_points text not null,
  icon_code_point integer not null,
  created_at timestamptz not null default now()
);

create table if not exists public.bookmarks (
  user_id uuid not null references auth.users (id) on delete cascade,
  material_id text not null references public.materials (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, material_id)
);

create table if not exists public.material_history (
  user_id uuid not null references auth.users (id) on delete cascade,
  material_id text not null,
  title text not null,
  category text not null,
  last_opened timestamptz not null default now(),
  primary key (user_id, material_id)
);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles
    where id = (select auth.uid()) and role = 'admin'
  );
$$;

create or replace function public.admin_delete_user(target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not public.is_admin() then
    raise exception 'Akses admin diperlukan.';
  end if;

  if target_user_id = auth.uid() then
    raise exception 'Admin tidak dapat menghapus akunnya sendiri.';
  end if;

  delete from auth.users
  where id = target_user_id;

  if not found then
    raise exception 'Pengguna tidak ditemukan.';
  end if;
end;
$$;

revoke all on function public.admin_delete_user(uuid) from public, anon;
grant execute on function public.admin_delete_user(uuid) to authenticated;

create or replace function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, name, email, class_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'name', ''),
    new.email,
    coalesce(new.raw_user_meta_data ->> 'class_name', '')
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.create_profile_for_new_user();

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.materials enable row level security;
alter table public.bookmarks enable row level security;
alter table public.material_history enable row level security;

drop policy if exists "profiles_select_self_or_admin" on public.profiles;
create policy "profiles_select_self_or_admin" on public.profiles
  for select to authenticated
  using (id = (select auth.uid()) or (select public.is_admin()));

drop policy if exists "profiles_admin_all" on public.profiles;
create policy "profiles_admin_all" on public.profiles
  for all to authenticated
  using ((select public.is_admin()))
  with check ((select public.is_admin()));

drop policy if exists "categories_read_authenticated" on public.categories;
create policy "categories_read_authenticated" on public.categories
  for select to authenticated using (true);

drop policy if exists "categories_admin_all" on public.categories;
create policy "categories_admin_all" on public.categories
  for all to authenticated
  using ((select public.is_admin()))
  with check ((select public.is_admin()));

drop policy if exists "materials_read_authenticated" on public.materials;
create policy "materials_read_authenticated" on public.materials
  for select to authenticated using (true);

drop policy if exists "materials_admin_all" on public.materials;
create policy "materials_admin_all" on public.materials
  for all to authenticated
  using ((select public.is_admin()))
  with check ((select public.is_admin()));

drop policy if exists "bookmarks_owner_all" on public.bookmarks;
create policy "bookmarks_owner_all" on public.bookmarks
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists "history_owner_all" on public.material_history;
create policy "history_owner_all" on public.material_history
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

grant execute on function public.is_admin() to authenticated;
grant usage on schema public to authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert, update, delete on public.categories to authenticated;
grant select, insert, update, delete on public.materials to authenticated;
grant select, insert, update, delete on public.bookmarks to authenticated;
grant select, insert, update, delete on public.material_history to authenticated;

-- Idempotent seed for the learning content already bundled with the app.
insert into public.categories (name, sort_order) values
  ('Pengenalan Komputer', 0),
  ('Hardware (Perangkat Keras)', 1),
  ('Software (Perangkat Lunak)', 2),
  ('Sistem Operasi', 3),
  ('Perangkat Input dan Output', 4),
  ('Dasar Jaringan Komputer', 5),
  ('Perangkat Jaringan', 6),
  ('Istilah-Istilah Komputer', 7)
on conflict (name) do nothing;

insert into public.materials
  (id, title, category, description, content, important_points, icon_code_point)
values
  ('computer-basics-introduction', 'Pengertian Komputer', 'Pengenalan Komputer', 'Komputer adalah mesin elektronik yang menerima data, mengolahnya, dan menghasilkan informasi yang berguna bagi manusia.', 'Komputer adalah perangkat elektronik yang digunakan untuk menerima data, mengolahnya, menyimpannya, dan menghasilkan informasi. Proses kerja komputer secara umum terdiri dari input, process, output, dan storage.

Pada tahap input, pengguna memasukkan data melalui keyboard, mouse, scanner, atau perangkat masukan lainnya. Data kemudian diproses oleh processor sesuai instruksi program. Hasil pengolahan ditampilkan pada monitor, speaker, atau dicetak melalui printer. Setelah itu, data dapat disimpan dalam media penyimpanan seperti HDD, SSD, atau flash drive.

Contoh penggunaan komputer adalah mengetik dokumen, mengolah angka, browsing internet, membuat presentasi, dan mengedit gambar. Manfaat komputer sangat luas, mulai dari pendidikan, pekerjaan, komunikasi, hingga hiburan. Dengan komputer, manusia dapat menyelesaikan pekerjaan lebih cepat, akurat, dan efisien.', '• Input adalah proses memasukkan data.
• Process dilakukan oleh processor.
• Output adalah hasil informasi yang ditampilkan.
• Storage digunakan untuk menyimpan data.
• Komputer membantu pekerjaan, belajar, dan komunikasi.', 57733),
  ('computer-basics-system', 'Sistem Komputer', 'Pengenalan Komputer', 'Sistem komputer terdiri dari perangkat keras, perangkat lunak, dan pengguna yang saling bekerja sama.', 'Sistem komputer merupakan gabungan dari perangkat keras (hardware), perangkat lunak (software), dan pengguna (brainware) yang bekerja bersama untuk menjalankan proses komputasi. Hardware adalah komponen fisik seperti monitor, keyboard, mouse, CPU, dan printer. Software adalah program yang mengendalikan kerja komputer, seperti sistem operasi, Microsoft Word, dan browser. Brainware adalah manusia yang menggunakan komputer untuk menjalankan tugas tertentu.

Contoh sistem komputer dapat dilihat saat seseorang membuka aplikasi belajar, mengetik tugas, dan menyimpannya ke hard disk. Ketiga komponen ini saling bergantung: hardware menyediakan alat, software memberi perintah, dan brainware mengoperasikan sistem. Manfaat sistem komputer adalah memudahkan manusia dalam mengelola, memproses, dan menyimpan data dengan cepat dan akurat.', '• Hardware adalah perangkat fisik komputer.
• Software adalah program dan aplikasi.
• Brainware adalah manusia pengguna komputer.
• Ketiga komponen saling berhubungan.
• Sistem komputer membantu pekerjaan lebih efisien.', 57803),
  ('hardware-motherboard', 'Motherboard', 'Hardware (Perangkat Keras)', 'Motherboard adalah papan utama yang menjadi pusat hubungan semua komponen komputer.', 'Motherboard atau papan induk adalah komponen utama pada komputer yang menjadi tempat pemasangan processor, RAM, kartu grafis, kartu jaringan, media penyimpanan, dan perangkat lain. Motherboard berfungsi sebagai pusat penghubung dan koordinasi kerja semua komponen agar komputer dapat berjalan dengan baik.

Pada motherboard terdapat socket processor, slot RAM, slot ekspansi, konektor daya, dan port USB. Semua komponen terhubung melalui jalur elektronik pada motherboard. Contoh perangkat yang terhubung adalah CPU, RAM, SSD, keyboard, mouse, dan monitor.

Manfaat motherboard sangat besar karena tanpa papan induk, komponen-komponen komputer tidak dapat bekerja secara terkoordinasi. Motherboard memungkinkan data dan sinyal listrik mengalir ke seluruh sistem, sehingga komputer dapat melakukan proses pengolahan dan komunikasi antar bagian.', '• Motherboard adalah papan utama komputer.
• Menghubungkan processor, RAM, dan perangkat lain.
• Memiliki slot, port, dan konektor.
• Menjadi pusat komunikasi antar komponen.
• Tanpa motherboard, sistem komputer tidak dapat berfungsi.', 57797),
  ('hardware-processor', 'Processor', 'Hardware (Perangkat Keras)', 'Processor adalah otak komputer yang menjalankan instruksi dan mengolah data.', 'Processor atau CPU (Central Processing Unit) adalah komponen yang bertanggung jawab untuk menjalankan instruksi dan mengolah data. Processor membaca program, memproses perintah, dan menghasilkan hasil yang dibutuhkan pengguna. Dalam setiap komputer, processor menjadi pusat operasi utama.

Processor memiliki kecepatan yang diukur dalam GHz dan biasanya dilengkapi beberapa core. Semakin tinggi kecepatan dan jumlah core, semakin cepat komputer dapat menjalankan aplikasi. Contoh penerapannya adalah saat membuka browser, memutar video, atau menjalankan game.

Manfaat processor sangat penting karena ia menentukan kemampuan komputer dalam menjalankan berbagai program. Processor yang kuat membuat tugas seperti editing video, analisis data, dan simulasi komputer dapat berjalan lebih cepat dan lancar.', '• Processor adalah otak komputer.
• Mengolah instruksi dan data.
• Kecepatan processor memengaruhi performa komputer.
• Memiliki core untuk menjalankan beberapa tugas.
• Processor menentukan kemampuan komputer dalam menjalankan aplikasi.', 58331),
  ('hardware-ram', 'RAM', 'Hardware (Perangkat Keras)', 'RAM adalah memori sementara yang dipakai saat komputer aktif untuk menjalankan program dan data yang sedang dibuka.', 'RAM atau Random Access Memory adalah memori yang digunakan untuk menyimpan data dan instruksi sementara ketika komputer sedang aktif. Data di RAM dapat diakses dengan cepat oleh processor saat program sedang berjalan. RAM berfungsi sebagai ruang kerja sementara bagi komputer.

Saat seseorang membuka browser, Microsoft Word, dan aplikasi musik sekaligus, semua data aktif akan disimpan sementara di RAM. Semakin besar kapasitas RAM, semakin banyak aplikasi yang dapat dijalankan tanpa terasa lambat. Namun, RAM bersifat sementara, sehingga data di dalamnya akan hilang saat komputer dimatikan atau di-restart.

Manfaat RAM adalah mempercepat akses data dan meningkatkan kemampuan multitasking. Dengan RAM yang cukup besar, user dapat bekerja lebih nyaman dan aplikasi dapat berjalan dengan cepat.', '• RAM adalah memori sementara.
• Dipakai saat komputer aktif.
• Menyimpan data program yang sedang dibuka.
• Data RAM hilang saat komputer dimatikan.
• Kapasitas RAM memengaruhi kecepatan multitasking.', 58889),
  ('hardware-storage-hdd-ssd', 'Hard Disk dan SSD', 'Hardware (Perangkat Keras)', 'Hard disk dan SSD adalah media penyimpanan utama yang digunakan untuk menyimpan data, aplikasi, dan sistem operasi.', 'Hard Disk Drive (HDD) dan Solid State Drive (SSD) adalah perangkat penyimpanan data yang berfungsi menyimpan sistem operasi, aplikasi, file, foto, video, dan dokumen. HDD menggunakan piringan magnetik, sedangkan SSD menggunakan chip flash memory. Kedua perangkat ini memiliki fungsi yang sama, yaitu menyimpan data dalam jangka waktu lama.

Contohnya, sistem operasi Windows atau Linux biasanya berada dalam SSD atau HDD, sedangkan file tugas sekolah, foto keluarga, dan permainan digital juga tersimpan di sana. SSD umumnya lebih cepat, lebih ringan, dan lebih tahan guncangan dibanding HDD.

Manfaat media penyimpanan adalah memungkinkan data disimpan secara permanen dan dibuka kembali saat dibutuhkan. Dengan penyimpanan yang baik, komputer dapat menyimpan banyak file dan menjalankan aplikasi tanpa kehilangan data.', '• HDD menggunakan piringan magnetik.
• SSD menggunakan flash memory.
• Keduanya menyimpan data jangka panjang.
• SSD biasanya lebih cepat dari HDD.
• Menyimpan OS, aplikasi, dan file penting.', 58889),
  ('software-operating-system', 'Sistem Operasi', 'Sistem Operasi', 'Sistem operasi adalah perangkat lunak yang mengelola sumber daya komputer dan menjadi penghubung antara pengguna dan hardware.', 'Sistem operasi (Operating System) adalah perangkat lunak yang mengelola sumber daya komputer dan bekerja sebagai penghubung antara pengguna, aplikasi, dan perangkat keras. Fungsi utamanya adalah mengatur penggunaan CPU, RAM, penyimpanan, perangkat input-output, serta menjalankan program.

Contoh sistem operasi adalah Windows, Linux, dan macOS. Saat pengguna membuka aplikasi seperti browser atau Microsoft Word, sistem operasi mengatur bagaimana aplikasi tersebut berjalan dan menggunakan sumber daya komputer. Sistem operasi juga mengelola file, folder, dan memory, serta menjaga agar komputer bisa berjalan dengan tertib.

Manfaat sistem operasi adalah membuat komputer mudah digunakan, aman, dan terorganisir. Tanpa sistem operasi, komputer tidak akan bisa menjalankan program dan tugas-tugas sehari-hari menjadi sulit dilakukan.', '• Sistem operasi mengatur hardware dan software.
• Menjadi penghubung user dengan komputer.
• Mengelola file, memori, dan proses aplikasi.
• Contoh: Windows, Linux, macOS.
• Membuat komputer mudah digunakan dan aman.', 57795),
  ('software-driver', 'Driver', 'Software (Perangkat Lunak)', 'Driver adalah perangkat lunak yang memungkinkan sistem operasi berkomunikasi dengan perangkat keras tertentu.', 'Driver adalah program khusus yang memungkinkan sistem operasi mengenali dan mengendalikan perangkat keras tertentu. Tanpa driver, perangkat seperti printer, kartu grafis, Wi-Fi, dan scanner tidak dapat berfungsi dengan baik. Driver berperan sebagai penerjemah antara hardware dan software.

Contoh driver adalah driver printer untuk kegiatan cetak, driver kartu grafis untuk menampilkan gambar di monitor, dan driver jaringan untuk menghubungkan komputer ke internet. Jika driver tidak sesuai atau rusak, perangkat mungkin tidak terdeteksi atau tampil error.

Manfaat driver adalah memastikan perangkat keras bisa berfungsi normal dan kompatibel dengan sistem operasi. Dengan driver yang tepat, user dapat bekerja dengan komputer secara optimal dan stabil.', '• Driver menghubungkan software dengan hardware.
• Membuat hardware bisa dikenali sistem operasi.
• Contoh: driver printer, VGA, Wi-Fi.
• Driver harus sesuai dengan perangkat.
• Tanpa driver, hardware tidak bekerja maksimal.', 58753),
  ('networking-fundamentals', 'Jaringan Komputer', 'Dasar Jaringan Komputer', 'Jaringan komputer adalah hubungan antara beberapa perangkat yang memungkinkan komunikasi dan berbagi sumber daya.', 'Jaringan komputer adalah kumpulan perangkat yang saling terhubung agar dapat bertukar data dan berbagi sumber daya. Perangkat yang terhubung bisa berupa komputer, laptop, printer, server, dan smartphone. Jaringan dapat dibuat dengan kabel maupun tanpa kabel.

Contoh jaringan komputer adalah Wi-Fi di rumah, jaringan komputer di sekolah, dan internet yang menghubungkan seluruh dunia. Dalam jaringan, data dikirim dalam bentuk paket dan diterima oleh perangkat tujuan.

Manfaat jaringan komputer adalah memudahkan komunikasi, berbagi file, menggunakan printer bersama, dan mengakses internet. Jaringan juga membantu kerja tim karena data dapat dibagikan secara cepat dan mudah.', '• Jaringan menghubungkan beberapa perangkat.
• Memungkinkan pertukaran data.
• Bisa menggunakan kabel atau nirkabel.
• Mempermudah berbagi sumber daya.
• Jaringan memungkinkan internet dan komunikasi.', 984372),
  ('networking-lan-man-wan', 'LAN, MAN, dan WAN', 'Dasar Jaringan Komputer', 'Jenis jaringan dibedakan berdasarkan jangkauan wilayahnya: LAN, MAN, dan WAN.', 'LAN (Local Area Network) adalah jaringan yang mencakup wilayah kecil seperti rumah, kantor, atau laboratorium komputer. Jaringan ini biasanya menghubungkan beberapa komputer yang berdekatan.

MAN (Metropolitan Area Network) memiliki cakupan yang lebih luas, biasanya mencakup kota atau kampus besar. WAN (Wide Area Network) adalah jaringan dengan cakupan yang sangat luas, bahkan bisa menghubungkan antar negara. Contoh WAN adalah internet.

Contoh LAN adalah jaringan komputer di sekolah, contoh MAN adalah jaringan antara gedung di satu kota, dan contoh WAN adalah internet global. Manfaat memahami jenis-jenis jaringan adalah untuk menentukan desain yang sesuai dengan kebutuhan pengguna serta memudahkan pengelolaan jaringan.', '• LAN: cakupan kecil seperti rumah atau sekolah.
• MAN: cakupan kota atau kampus.
• WAN: cakupan luas seperti internet.
• Perbedaannya berdasarkan luas wilayah.
• Jenis jaringan dipilih sesuai kebutuhan.', 57412),
  ('networking-ip-address', 'IP Address', 'Istilah-Istilah Komputer', 'IP Address adalah alamat unik yang digunakan untuk mengidentifikasi perangkat dalam jaringan.', 'IP Address atau alamat IP adalah identitas numerik yang diberikan kepada perangkat agar dapat dikenal dalam jaringan. Setiap komputer, smartphone, router, atau server mempunyai IP untuk memastikan data dikirim ke perangkat yang benar.

Pada IPv4, alamat IP ditulis dalam empat blok angka desimal seperti 192.168.1.10. IP Address dapat diberikan secara manual atau otomatis menggunakan DHCP. Selain IP, jaringan juga memerlukan subnet mask, gateway, dan DNS agar komunikasi berjalan dengan baik.

Contoh penggunaan IP Address adalah laptop yang mendapat alamat 192.168.0.5 agar dapat terhubung ke router dan internet. Manfaat utama IP Address adalah memastikan data sampai ke tujuan yang tepat dalam jaringan besar seperti internet.', '• IP Address adalah identitas perangkat dalam jaringan.
• IPv4 bentuknya seperti 192.168.1.10.
• Dapat diatur manual atau otomatis.
• Digunakan agar data sampai ke perangkat tujuan.
• Memungkinkan komunikasi antar perangkat di jaringan.', 58214),
  ('networking-topologies', 'Topologi Jaringan', 'Dasar Jaringan Komputer', 'Topologi jaringan menggambarkan bentuk hubungan antarperangkat dalam suatu jaringan.', 'Topologi jaringan adalah pola atau bentuk hubungan antarperangkat dalam sebuah jaringan komputer. Topologi menjelaskan bagaimana komputer, switch, router, dan perangkat lain terhubung satu sama lain.

Beberapa topologi yang umum adalah bus, star, ring, mesh, dan tree. Topologi star sering digunakan di sekolah dan kantor karena semua perangkat terhubung ke satu titik pusat seperti switch. Topologi bus menggunakan jalur utama, sedangkan mesh memiliki banyak jalur koneksi antar perangkat.

Manfaat mempelajari topologi jaringan adalah memahami cara kerja jaringan, menentukan desain yang tepat, dan memperbaiki masalah saat gangguan terjadi. Dengan topologi yang tepat, jaringan dapat lebih stabil, mudah dikelola, dan efisien.', '• Topologi menunjukkan pola hubungan perangkat.
• Star menggunakan perangkat pusat.
• Bus menggunakan jalur utama bersama.
• Setiap topologi memiliki kelebihan dan kekurangan.
• Topologi penting untuk desain jaringan yang baik.', 984349),
  ('network-device-router', 'Router', 'Perangkat Jaringan', 'Router adalah perangkat yang menghubungkan jaringan yang berbeda dan meneruskan data ke tujuan yang tepat.', 'Router adalah perangkat jaringan yang berfungsi menghubungkan beberapa jaringan menjadi satu sistem. Router bekerja dengan meneruskan paket data berdasarkan alamat tujuan agar data sampai ke jaringan yang benar.

Router sering digunakan untuk menghubungkan jaringan lokal dengan internet. Dalam rumah atau sekolah, router memungkinkan komputer, laptop, dan smartphone terhubung ke internet dan berbagi koneksi. Router juga dapat memilih jalur terbaik agar data dikirim dengan cepat dan efisien.

Contoh penerapannya adalah router Wi-Fi rumah yang menghubungkan perangkat ke internet. Manfaat router adalah memungkinkan banyak perangkat terhubung sekaligus, bekerja dalam jaringan lokal, dan melakukan akses internet dengan satu sambungan utama.', '• Router menghubungkan jaringan yang berbeda.
• Meneruskan paket data berdasarkan tujuan.
• Sering dipakai untuk akses internet.
• Menetapkan jalur terbaik untuk data.
• Menghubungkan LAN dengan internet.', 58690),
  ('network-device-switch', 'Switch', 'Perangkat Jaringan', 'Switch adalah perangkat jaringan yang menghubungkan banyak perangkat dalam satu jaringan lokal secara lebih efisien.', 'Switch adalah perangkat jaringan yang berfungsi menghubungkan beberapa perangkat dalam satu jaringan lokal, seperti komputer, printer, server, dan laptop. Switch bekerja dengan meneruskan data berdasarkan alamat MAC, sehingga pengiriman data lebih cepat dan lebih tepat sasaran.

Dalam jaringan LAN, switch sangat penting karena memungkinkan perangkat untuk bertukar informasi dengan lancar dalam area yang sama. Switch biasanya memiliki beberapa port sehingga banyak perangkat dapat terhubung sekaligus.

Contoh penggunaannya adalah di laboratorium komputer sekolah, dimana semua komputer terhubung ke switch. Manfaat switch adalah membuat komunikasi antar perangkat dalam jaringan lokal menjadi lebih efektif, stabil, dan cepat dibandingkan hanya menggunakan hub.', '• Switch menghubungkan perangkat dalam LAN.
• Meneruskan data berdasarkan alamat MAC.
• Memiliki banyak port.
• Digunakan dalam satu jaringan lokal.
• Meningkatkan efisiensi komunikasi jaringan.', 58917),
  ('network-device-access-point', 'Access Point', 'Perangkat Jaringan', 'Access Point adalah perangkat yang menyediakan koneksi nirkabel agar perangkat dapat terhubung ke jaringan Wi-Fi.', 'Access Point (AP) adalah perangkat jaringan yang menyediakan akses nirkabel menggunakan teknologi Wi-Fi. AP biasanya terhubung ke router atau switch melalui kabel, lalu menyebarkan sinyal Wi-Fi ke perangkat seperti laptop, smartphone, dan tablet.

Contoh penggunaannya dapat ditemukan di sekolah, kantor, cafe, rumah, dan area publik. Banyak perangkat dapat terhubung ke jaringan tanpa perlu kabel. AP membantu mobilitas pengguna karena mereka bisa bergerak di area jangkauan Wi-Fi sambil tetap terhubung ke jaringan.

Manfaat Access Point adalah memudahkan akses internet secara nirkabel, meningkatkan kenyamanan pengguna, dan memungkinkan banyak perangkat terhubung ke jaringan dengan cepat dan praktis.', '• Access Point menyediakan koneksi Wi-Fi.
• Menghubungkan perangkat wireless ke jaringan.
• Biasanya terhubung ke router atau switch.
• Memudahkan akses internet secara nirkabel.
• Digunakan di sekolah, kantor, dan rumah.', 59111),
  ('troubleshooting-network', 'Troubleshooting Jaringan', 'Dasar Jaringan Komputer', 'Troubleshooting jaringan adalah proses mencari dan memperbaiki gangguan agar jaringan kembali berfungsi normal.', 'Troubleshooting jaringan merupakan langkah sistematis untuk menemukan penyebab gangguan pada jaringan komputer lalu memperbaikinya. Gangguan bisa terjadi karena kabel putus, IP tidak sesuai, router rusak, atau sinyal Wi-Fi lemah. Proses ini penting agar jaringan dapat kembali berfungsi seperti semula.

Langkah umum troubleshooting adalah memeriksa kabel dan port, mengecek status perangkat, menguji koneksi menggunakan ping, memeriksa konfigurasi IP Address, gateway, dan DNS, serta melihat apakah router atau switch berfungsi dengan baik. Contohnya, saat internet tidak bisa diakses, teknisi akan mengecek apakah modem atau router hidup, apakah kabel LAN terhubung, dan apakah perangkat menerima IP yang benar.

Manfaat troubleshooting adalah menjaga jaringan tetap stabil, mengurangi gangguan, dan memastikan layanan seperti internet, komunikasi, dan berbagi file dapat terus digunakan tanpa hambatan.', '• Troubleshooting adalah proses mencari penyebab gangguan.
• Cek kabel, perangkat, dan konfigurasi jaringan.
• Gunakan ping untuk menguji koneksi.
• Periksa IP, gateway, dan DNS.
• Tujuannya adalah jaringan kembali normal dan stabil.', 57622),
  ('input-keyboard-mouse', 'Keyboard dan Mouse', 'Perangkat Input dan Output', 'Keyboard dan mouse merupakan perangkat input untuk memasukkan perintah serta mengendalikan pointer pada komputer.', 'Perangkat input digunakan untuk memasukkan data atau perintah ke komputer. Keyboard membantu pengguna mengetik teks, angka, dan kombinasi tombol. Mouse digunakan untuk menggerakkan pointer, memilih objek, membuka menu, serta menjalankan perintah dengan klik.

Perangkat ini dapat terhubung melalui kabel USB atau secara nirkabel. Contoh penggunaannya adalah mengetik tugas sekolah dengan keyboard dan memilih file menggunakan mouse.', '• Keyboard memasukkan teks, angka, dan perintah.
• Mouse mengendalikan pointer dan memilih objek.
• Keduanya termasuk perangkat input.', 58193),
  ('output-monitor-printer', 'Monitor dan Printer', 'Perangkat Input dan Output', 'Monitor dan printer menyajikan hasil pengolahan komputer dalam bentuk visual dan cetakan.', 'Perangkat output menampilkan hasil pengolahan data komputer kepada pengguna. Monitor menampilkan teks, gambar, dan video pada layar. Printer menghasilkan salinan fisik dokumen atau gambar ke media kertas.

Kualitas monitor dapat dilihat dari ukuran, resolusi, dan jenis panel. Printer dapat menggunakan teknologi inkjet atau laser, bergantung pada kebutuhan pencetakan.', '• Monitor menampilkan keluaran secara visual.
• Printer mencetak dokumen ke kertas.
• Keduanya termasuk perangkat output.', 58602),
  ('software-application', 'Aplikasi Komputer', 'Software (Perangkat Lunak)', 'Aplikasi adalah perangkat lunak yang membantu pengguna menyelesaikan tugas tertentu.', 'Aplikasi komputer merupakan program yang dibuat untuk menjalankan pekerjaan tertentu. Contohnya aplikasi pengolah kata untuk membuat dokumen, spreadsheet untuk mengolah angka, browser untuk membuka halaman web, dan aplikasi presentasi untuk menyusun bahan paparan.

Aplikasi berjalan dengan dukungan sistem operasi. Pengguna sebaiknya memilih aplikasi sesuai kebutuhan, memasangnya dari sumber tepercaya, dan memperbaruinya secara berkala.', '• Aplikasi membantu tugas tertentu.
• Contohnya pengolah kata, browser, dan spreadsheet.
• Aplikasi berjalan di atas sistem operasi.', 57487),
  ('computer-terminology-data-information', 'Data dan Informasi', 'Istilah-Istilah Komputer', 'Data adalah fakta yang belum diolah, sedangkan informasi merupakan hasil pengolahan data yang bermakna.', 'Data dapat berupa angka, teks, gambar, atau suara yang dimasukkan ke komputer. Setelah data diproses dan disusun sesuai tujuan, hasilnya menjadi informasi yang dapat dipahami dan digunakan.

Sebagai contoh, daftar nilai siswa merupakan data. Rata-rata nilai yang dihitung dari daftar tersebut menjadi informasi untuk membantu memahami hasil belajar.', '• Data merupakan bahan yang diolah komputer.
• Informasi adalah hasil pengolahan data.
• Informasi membantu pengguna mengambil keputusan.', 984294)
on conflict (id) do nothing;

notify pgrst, 'reload schema';

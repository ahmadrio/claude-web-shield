# Checklist review PR/MR

Tidak semua poin relevan untuk setiap PR. Fokus ke file yang berubah dan kategori yang ditandai `pr-context.sh`.

## Keamanan (prioritas utama)

- Route/endpoint/Server Action/handler baru: ada auth? Cek grup route dan middleware global, bukan hanya file ini.
- Setiap ID dari request (path, query, body) di-scope ke user/tenant atau dicek lewat Policy (BOLA).
- Endpoint admin/aksi sensitif dicek role/permission di server (BFLA).
- Input lewat validasi/DTO; tidak ada `$request->all()`, `...req.body`, atau decode body langsung ke model.
- Response lewat Resource/DTO; tidak ada password hash, token, field internal, data user lain.
- SQL dengan binding; nama kolom sort/filter lewat whitelist.
- Tidak ada secret/API key di kode, test fixture, atau `.env.example` berisi nilai asli.
- Tidak ada pelonggaran: CSRF exception baru, CORS `*`/origin dipantulkan, verifikasi TLS dimatikan, `withoutMiddleware`, `withoutGlobalScope`, debug aktif.
- Upload: validasi MIME/ukuran, disimpan di luar web root atau dengan nama acak.
- Fitur AI: kunci LLM di server, output model tidak dirender sebagai HTML, tool calling dicek otorisasinya.
- Rate limit untuk login/OTP/reset/endpoint mahal yang baru.

## Kebenaran logika

- Kondisi batas: `null`, string kosong, array kosong, nol, angka negatif, duplikat, data sangat banyak.
- Uang: jangan `float`; pakai integer (rupiah/sen) atau decimal. Pembulatan konsisten.
- Waktu: zona waktu (`Asia/Jakarta` vs UTC), awal/akhir hari, format tanggal dari client.
- Konkurensi: stok/saldo/kupon/nomor urut diubah tanpa transaksi + lock → bisa dobel. Idempotensi webhook dan tombol submit.
- Transaksi DB: beberapa write yang harus atomik dibungkus transaksi; event/queue dikirim setelah commit (`afterCommit`).
- Error: exception tidak ditelan diam-diam (`catch {}` kosong); pesan error tidak membocorkan detail.
- Perbandingan: `==` vs `===` di PHP/JS untuk string angka; `in_array` tanpa strict.
- Kode lama yang memanggil fungsi yang signature/perilakunya berubah sudah ikut diperbarui.

## Dampak ke fitur yang sudah berjalan

- Kontrak API: field response dihapus/diganti nama/diubah tipe, kode status berubah, pagination berubah. Siapa pemakainya (frontend, mobile, integrasi)?
- Perilaku default berubah (nilai default kolom, flag config, urutan sorting).
- Env/config baru: ada di `.env.example`, ada nilai default yang aman, didokumentasikan untuk deploy.
- Laravel: `env()` dipanggil di luar folder `config/` akan bernilai `null` setelah `php artisan config:cache`.
- Perubahan keamanan yang bisa merusak client sah (CSP, CORS, rate limit, SameSite, kedaluwarsa token): lihat `safe-fix/references/risky-changes.md`.
- Fitur dihapus: route/menu/job/command yang masih dirujuk di tempat lain.
- Queue/job: payload job berubah sementara job lama masih ada di antrean saat deploy.

- Aplikasi desktop/mobile: versi lama yang masih terpasang tetap bisa memakai API dan tetap bisa memperbarui diri ke versi ini.
- Error baru yang terlihat pengguna punya nomor di `errors.json`, dan nomor lama tidak berubah arti (kalau proyek memakai `kode-error`).

## Migrasi database

- Destruktif: `dropColumn`, `dropTable`/`dropIfExists`, `renameColumn`, `->change()` mengecilkan tipe/panjang, `TRUNCATE`/`DELETE` tanpa `WHERE`. Ada backup/rencana data? Kode lama yang masih membaca kolom itu saat deploy bertahap?
- Kolom `NOT NULL` baru di tabel berisi data tanpa `default` → migrasi gagal.
- Index/kolom baru di tabel besar bisa mengunci tabel (MySQL tanpa `ALGORITHM=INPLACE`, PostgreSQL tanpa `CONCURRENTLY`).
- `down()` bisa dijalankan dan benar.
- Kolom yang dipakai di `where`/`orderBy`/join baru punya index.
- Seeder production tidak menimpa data asli.

## Performa

- N+1: relasi diakses di loop/Blade/Resource tanpa `with()`/`load()`. Prisma/ORM Node: query di dalam `map`/`for`.
- Query tanpa batas (`->get()`/`findMany()` untuk tabel yang tumbuh) di request web.
- `count()` di koleksi besar vs query `count`.
- Pekerjaan berat (email, export, panggilan API luar, proses gambar) di request sinkron → pindah ke queue.
- Cache: invalidasi saat data berubah; key cache per user untuk data pribadi (jangan bocor antar user).
- React/Next: `useEffect` tanpa dependency yang benar (loop fetch), fetch di client untuk data yang bisa di server, bundle membengkak karena import library besar.
- Go: goroutine tanpa batas/context, `defer` di loop panjang, koneksi DB/HTTP body tidak ditutup.

## Test

- Logika bisnis baru/berubah punya test; bug fix punya test yang gagal sebelum perbaikan.
- Test lama tidak dihapus/di-skip/dilemahkan tanpa alasan. Waspadai `.only`, `.skip`, `markTestSkipped`, `t.Skip`.
- Test keamanan untuk endpoint baru: user lain → 403/404; tanpa login → 401.
- Assertion bermakna (bukan hanya `assertOk()` tanpa cek isi).

## Per stack, yang sering terlewat

**Laravel**: `Model::findOrFail($id)` di controller tanpa Policy; `$fillable` bertambah field sensitif; `DB::raw` dengan variabel; Blade `{!! !!}`; `Route::` baru di luar grup `auth`; `dispatch` di dalam transaksi tanpa `afterCommit`; `env()` di luar config; `->paginate($request->per_page)` tanpa batas.

**React/Next.js**: `dangerouslySetInnerHTML`; secret di `NEXT_PUBLIC_*`; Server Action tanpa cek session; data sensitif ikut ke props client component; `key` index di list yang bisa diurutkan ulang; state form tidak di-reset.

**macOS/Swift**: `sh -c`/AppleScript dengan interpolasi; secret di `UserDefaults`; `NSAllowsArbitraryLoads`; pembaru yang tidak memeriksa tanda tangan dan versi; sertifikat atau bundle ID berubah (memutus auto-update dan izin privasi); deployment target turun di bawah macOS 26; pekerjaan berat di main actor; `Task` tanpa pembatalan; closure yang menahan `self`.

**Go**: error diabaikan (`_ =`); SQL `fmt.Sprintf`; handler tanpa cek kepemilikan; `context` tidak diteruskan; race di map global (jalankan `go test -race` kalau bisa); body request tanpa `MaxBytesReader`.

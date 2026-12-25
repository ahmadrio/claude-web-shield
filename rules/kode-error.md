# Nomor dan deskripsi error (kode-error)

- Setiap aplikasi dan website wajib punya katalog error (`errors.json`) dan dokumentasinya (`docs/KODE-ERROR.md`). Saat membuat proyek, menambah error handling, atau menulis pesan error, pakai skill `kode-error:katalog-error`.
- Error yang tampil ke pengguna memuat pesan yang jelas, cara mengatasi, dan kodenya, misalnya `KOS-2003`. Nomor tidak pernah dipakai ulang.
- Error yang tidak dikenali memakai kode `9000` + ID kejadian yang sama dengan di log. Detail teknis hanya masuk log.
- Jalankan `kode_error.py cek` sebelum menyebut pekerjaan selesai.

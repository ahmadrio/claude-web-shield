---
name: minta-review
description: Tunjukkan hasil pekerjaan ke user lewat screenshot dan minta persetujuan sebelum commit. Gunakan setiap kali sebuah task selesai dikerjakan, sebelum git commit, push, atau rilis; saat hook review-dulu menahan commit; dan saat user menjawab "setuju", "oke lanjut", "commit", "revisi", atau memberi catatan perbaikan atas hasil yang ditunjukkan.
argument-hint: "[minta | status]"
---

# Review dulu, baru commit

```
selesai + sudah diuji → screenshot → matikan aplikasi uji → tunjukkan → TUNGGU
                                                              ├─ disetujui → commit
                                                              └─ belum     → revisi → screenshot baru → tunjukkan lagi
```

## 1. Ambil screenshot

Tunjukkan **hasil yang diminta user**, bukan layar pembuka. Untuk perubahan tampilan, sertakan sebelum dan sesudah kalau ada.

| Jenis | Cara |
| :- | :- |
| Website | ego lite (`ego-browser`, lihat `e2e-ego:e2e-ego`), bukan Playwright. Lebar 1440 dan 390 kalau tampilannya berubah |
| Aplikasi macOS | `screencapture -o -l <windowid> hasil.png` untuk jendelanya saja. Terminal perlu izin Screen Recording; kalau ditolak, minta user mengizinkannya atau render view-nya dengan `ImageRenderer` |
| Android / iOS | `adb exec-out screencap -p > hasil.png` / `xcrun simctl io booted screenshot hasil.png` |
| API, CLI, skrip, refactor | Tidak ada tampilan: simpan keluaran test atau respons nyata ke berkas teks, pakai `--teks` |

- Lihat sendiri gambarnya sebelum dikirim. Layar kosong, error, atau masih memuat berarti pekerjaannya belum selesai.
- Pakai data contoh. Jangan menampilkan data pelanggan, token, isi `.env`, atau notifikasi pribadi.

## 2. Tunjukkan

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/review.sh" minta --judul "Halaman login baru" \
  --gambar desktop.png --gambar mobile.png --teks hasil-test.txt --catatan "Cek teks tombol dan warna error"
```

Di Mac, halaman review terbuka sendiri. Kalau ada alat untuk mengirim berkas ke chat, lampirkan gambarnya juga di sana. Lalu tulis singkat: apa yang selesai, apa yang **belum** diuji, dan tutup dengan pertanyaan: **"Setuju saya commit, atau ada revisi?"** Setelah itu berhenti.

## 3. Setelah user menjawab

- **Setuju** ("oke", "lanjut", "commit"): commit sesuai yang ditunjukkan. Halaman review terhapus otomatis; hapus juga screenshot asli dan berkas hasil uji yang Anda buat. Push, merge, dan rilis hanya kalau user memintanya atau memang bagian dari tugasnya.
- **Ada catatan:** kerjakan semua poinnya, uji lagi, lalu ulangi dari langkah 1. Tunjukkan bagian yang direvisi. Jangan commit versi yang belum disetujui.
- **Jawaban tidak jelas atau pindah topik:** belum dianggap setuju. Tanyakan sekali.
- **Setuju sebagian:** commit hanya bagian yang disetujui, sisanya direvisi.

## Hook

`git commit` ditahan kalau hasil belum ditunjukkan, user belum menjawab, atau isi proyek berubah setelah ditunjukkan. Ikuti petunjuk di pesan penolakannya; jangan menghindarinya dengan cara lain (`commit-tree`, alias, skrip).

`review.sh disetujui` hanya dipakai kalau user **sudah jelas** meminta commit tanpa review ("langsung commit saja"), atau perubahannya cuma hasil formatter/pre-commit dari pekerjaan yang baru disetujui.

Pekerjaan bertahap dengan subagent: subagent melapor ke agen utama tanpa commit. Agen utama menunjukkan hasilnya per tahap, atau sekaligus di akhir kalau user memintanya begitu.

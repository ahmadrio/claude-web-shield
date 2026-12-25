# Menulis skenario `*.e2e.mjs`

Ringkasan dari panduan resmi ego-browser (versi 2.3.x) ditambah helper harness e2e-ego. Kalau ada perbedaan, keluaran `ego-browser skill` yang berlaku.

## Bentuk file

```js
export default {
  name: "nama alur yang jelas",
  // skip: true,
  async run({ page, step, expect, env, data, baseUrl, url, goto, task, log }) {
    await step("langkah 1", async () => { /* aksi + pengecekan */ });
    await step("langkah 2", async () => { /* ... */ });
  },
};
```

| Konteks | Isi |
| :- | :- |
| `page` | Page ego (`p1`) di task space khusus skenario ini |
| `step(nama, fn)` | Satu langkah dengan batas waktu `stepTimeout`; gagal → skenario berhenti, screenshot otomatis |
| `expect` | Helper pengecekan (tabel di bawah) |
| `env` | Isi `.env.e2e` (akun uji). Script ego tidak bisa membaca environment variable shell |
| `data` | `data` dari `config.json` |
| `baseUrl`, `url(path)`, `goto(path)` | `goto("/login")` = `page.goto(baseUrl + "/login")` |
| `task` | TaskSpace (untuk popup/tab tambahan; jangan panggil `finish` sendiri) |
| `log(...)` | Catatan yang ikut masuk laporan JSON |

`run()` berjalan di Node.js. `window`/`document` hanya ada di dalam `page.evaluate()`.

## Helper `expect`

Semua menunggu sampai kondisi terpenuhi atau `expectTimeout` habis (default 10 detik; kecuali `noText`, `ok`, `equal`). Satu langkah dibatasi `stepTimeout` (default 30 detik).

| Helper | Arti |
| :- | :- |
| `expect.url(page, "/dashboard" \| /regex/)` | URL memuat teks / cocok regex |
| `expect.title(page, "Judul")` | Judul tab |
| `expect.visible(page, selector)` | Elemen terlihat |
| `expect.hidden(page, selector)` | Elemen hilang |
| `expect.text(page, "Berhasil disimpan")` | Teks muncul di halaman |
| `expect.noText(page, "Error")` | Teks tidak ada (dicek sekali) |
| `expect.count(page, "table tbody tr", 10)` | Jumlah elemen (selector CSS) |
| `expect.value(page, "input[name=qty]", "2")` | Nilai input (selector CSS) |
| `expect.status(page, "/api/orders/1", 200 \| [403, 404], init?)` | Status HTTP memakai cookie halaman |
| `expect.ok(kondisi, pesan)`, `expect.equal(a, b, pesan)` | Pengecekan bebas |

Opsi waktu per pengecekan: `expect.text(page, "Selesai", { timeout: 30000 })`.

## Selector ego

| Bentuk | Contoh |
| :- | :- |
| CSS | `input[name=email]`, `[data-testid=submit]` |
| Teks (substring, tidak peka huruf besar) | `text=Simpan` |
| Teks persis | `text="Simpan Perubahan"` |
| Role aksesibilitas | `loc=role:button[name='Masuk']`, `loc=role:link[name*='Profil']` |
| Link | `loc=href:/settings` |
| XPath | `xpath=//button[contains(., 'Hapus')]` |
| Ke-N | `text=Edit >> nth=0` |

Selector harus cocok dengan tepat satu elemen. Urutan prioritas agar stabil: `data-testid` → `name`/`id` → role + nama → teks. Kalau aplikasinya milik user dan elemen penting tidak punya penanda, sarankan menambahkan `data-testid`.

## Aksi Page yang sering dipakai

```js
await page.goto(url);                       // sudah menunggu event load
await page.click(selector);                 // otomatis scroll ke elemen
await page.fill(selector, "teks");
await page.selectOption("select[name=bank]", { label: "BCA" });
await page.press(selector, "Enter");
await page.setInputFiles("input[type=file]", ["/path/absolut/foto.jpg"]);
await page.waitForSelector(selector, { state: "visible" | "hidden", timeout: 10000 });
await page.waitForURL(/\/orders\/\d+/);
await page.waitForFunction(() => window.appReady === true, undefined, { timeout: 5000 });
const n = await page.evaluate((s) => document.querySelectorAll(s).length, "tr");
const res = await page.fetch("/api/me");    // { ok, status, headers, body }
console.log(await page.snapshot());         // saat menjelajah, bukan di skenario final
```

Dialog `alert/confirm`: aksi seperti `click()` mengembalikan `receipt.dialog`; tangani dengan `await page.acceptDialog()` atau `page.dismissDialog()` sebelum aksi berikutnya.

Popup/tab baru:

```js
const popupPromise = page.waitForEvent("popup");
await page.click('a[target="_blank"]');
const popup = await popupPromise;
await popup.waitForLoadState();
```

Unduhan:

```js
const dl = page.waitForEvent("download", { timeout: 30000 });
await page.click("text=Export Excel");
const file = await dl;
expect.ok(file.suggestedFilename().endsWith(".xlsx"), "File export bukan .xlsx");
```

## Pola yang baik

- Satu skenario = satu alur bisnis (login, checkout, buat invoice), 3–10 langkah.
- Setiap langkah diakhiri pengecekan hasil yang dilihat pengguna, bukan sekadar "tidak error".
- Data uji dibuat unik per run (`const kode = "E2E-" + Date.now()`) agar skenario bisa diulang tanpa bentrok.
- Bersihkan data uji lewat UI/API aplikasi di langkah terakhir kalau perlu, bukan dengan menghapus cookie/cache profil.
- Jangan `waitForTimeout()` (tunggu kondisi yang jelas). Jangan screenshot di skenario yang lulus, kecuali untuk ditunjukkan ke user sebelum commit.

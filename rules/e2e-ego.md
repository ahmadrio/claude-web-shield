# E2E memakai ego lite (e2e-ego)

- Untuk uji end-to-end, smoke test, atau QA alur di browser, pakai skill `e2e-ego:e2e-ego` dengan ego lite (`ego-browser`).
- Jangan memasang atau menjalankan Playwright, Puppeteer, atau Cypress kecuali user memintanya secara eksplisit: terlalu berat memori dan CPU di mesin user.
- Jalankan skenario berurutan dalam satu browser ego lite yang sudah terbuka, ke lokal/staging dengan akun uji, dan tutup task space setelah selesai.

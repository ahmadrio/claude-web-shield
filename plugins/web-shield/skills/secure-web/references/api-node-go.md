# API: Node.js (Express/Fastify/Nest/Hono) dan Go (net/http, Gin)

## Node.js (contoh Express)

```ts
import express from 'express'
import helmet from 'helmet'
import cors from 'cors'
import rateLimit from 'express-rate-limit'

const app = express()
app.disable('x-powered-by')
app.set('trust proxy', 1) // sesuaikan jumlah reverse proxy di depan app (Nginx = 1)
app.use(helmet())
app.use(cors({ origin: ['https://domainanda.com'], credentials: true }))
app.use(express.json({ limit: '100kb' }))
app.use('/api/', rateLimit({ windowMs: 60_000, limit: 100 }))
app.use('/api/auth/', rateLimit({ windowMs: 15 * 60_000, limit: 10 }))
```

- Validasi body, query, dan params dengan zod/valibot. Pakai `.strict()` untuk menolak field yang tidak dikenal.
- SQL pakai parameter: `pool.query('select * from users where id = $1', [id])`.
- Prisma: `$queryRaw` dengan tagged template aman. `$queryRawUnsafe`, `$executeRawUnsafe`, dan `Prisma.raw()` dengan input user berarti SQL injection.
- MongoDB: paksa tipe dengan zod. Object seperti `{ "$ne": null }` di field yang seharusnya string adalah NoSQL injection.
- JWT: `jwt.verify(token, secret, { algorithms: ['HS256'] })`, masa berlaku pendek (15–60 menit), secret acak minimal 32 byte. Payload JWT bisa dibaca siapa pun, jadi jangan isi data sensitif.
- Prototype pollution: jangan deep-merge object dari request (`_.merge(target, req.body)`). Validasi skema dulu.
- Perintah sistem: `execFile('convert', [input, output])`, bukan ``exec(`convert ${input}`)``.
- Error handler production: pesan generik, tanpa stack trace.
- Upload (multer): `limits: { fileSize }`, `fileFilter` whitelist, cek magic bytes dengan package `file-type`, simpan dengan nama acak di luar folder static.

## Go

```go
srv := &http.Server{
    Addr:              ":8080",
    Handler:           mux,
    ReadHeaderTimeout: 5 * time.Second, // cegah Slowloris
    ReadTimeout:       15 * time.Second,
    WriteTimeout:      15 * time.Second,
    IdleTimeout:       60 * time.Second,
}
log.Fatal(srv.ListenAndServe())
```

- Batasi body: `r.Body = http.MaxBytesReader(w, r.Body, 1<<20)`.
- SQL: `db.QueryContext(ctx, "SELECT ... WHERE id = $1", id)`. Jangan `fmt.Sprintf` ke query. Kolom `ORDER BY` lewat map whitelist.
- HTML: `html/template` (auto-escape), bukan `text/template`.
- Perintah sistem: `exec.Command("convert", input, output)` dengan argumen terpisah, jangan `sh -c`.
- TLS client: jangan `InsecureSkipVerify: true`.
- Password: `golang.org/x/crypto/bcrypt` atau argon2id.
- Gin: `gin.SetMode(gin.ReleaseMode)`, `r.SetTrustedProxies([]string{"127.0.0.1"})` agar `c.ClientIP()` tidak bisa dipalsukan, dan CORS lewat `github.com/gin-contrib/cors` dengan origin eksplisit.
- Tools: `govulncheck ./...` dan `gosec ./...`.

## Umum untuk API

- Pagination wajib punya batas maksimum (mis. `limit` ≤ 100) agar data tidak bisa di-dump massal.
- ID publik pakai UUID/ULID kalau resource tidak boleh ditebak, tapi otorisasi tetap dicek.
- Endpoint pembayaran/order pakai idempotency key.
- Webhook masuk: verifikasi signature HMAC dengan perbandingan constant-time, cek timestamp, dan tolak replay.

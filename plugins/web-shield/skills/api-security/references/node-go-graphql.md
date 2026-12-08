# API Node.js, Next.js, Go, dan GraphQL

Dasar (helmet, timeout server Go, SQL binding, JWT verify) ada di `secure-web/references/api-node-go.md`. File ini fokus ke otorisasi dan batas API.

## Node / Express

Auth di level router, lalu cek kepemilikan di query:

```ts
const api = express.Router()
api.use(requireAuth)                      // semua route di bawah butuh login

api.get('/orders/:id', async (req, res) => {
  const { id } = z.object({ id: z.string().uuid() }).parse(req.params)
  const order = await db.order.findFirst({
    where: { id, userId: req.user.id },   // scope ke pemilik (BOLA)
    select: { id: true, status: true, total: true, items: true }, // field eksplisit (API3)
  })
  if (!order) return res.status(404).json({ message: 'Not found' })
  res.json(order)
})

api.delete('/admin/users/:id', requireRole('admin'), handler) // BFLA
app.use('/api', api)
```

- Input: `schema.strict().parse(req.body)` lalu pakai hasil parse, bukan `req.body`. Field seperti `role`/`userId` tidak ada di skema update.
- Pagination: `const limit = Math.min(Number(req.query.limit) || 20, 100)`.
- Rate limit: `express-rate-limit` global + limiter ketat untuk `/auth`, `/otp`, endpoint mahal. Di belakang proxy, set `app.set('trust proxy', 1)` sesuai jumlah proxy; kalau salah, limiter bisa dilewati dengan header `X-Forwarded-For` palsu atau semua user terkunci bersama.
- CORS: `cors({ origin: ['https://app.domain.com'], credentials: true })`. Jangan `origin: true` (memantulkan origin apa pun).
- NestJS: `ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, transform: true })` global, `@UseGuards(AuthGuard, RolesGuard)` di controller, ownership dicek di service.

## Next.js (App Router)

- Route Handler `app/api/**/route.ts` dan Server Action adalah endpoint publik. Setiap handler: cek session, validasi input, scope query ke user.
- Jangan mengandalkan `middleware.ts`/`proxy.ts` sebagai satu-satunya cek auth (pernah bisa di-bypass, CVE-2025-29927). Cek lagi di data access layer.
- Response: pilih field (`select`), jangan kirim object Prisma utuh.

## Go

Middleware auth di grup, ownership di query:

```go
r := chi.NewRouter()
r.Use(middleware.Timeout(15 * time.Second))
r.Group(func(r chi.Router) {
    r.Use(authMiddleware, httprate.LimitByIP(100, time.Minute))
    r.Get("/orders/{id}", getOrder)
    r.With(requireRole("admin")).Delete("/admin/users/{id}", deleteUser)
})

func getOrder(w http.ResponseWriter, r *http.Request) {
    uid := userIDFrom(r.Context())
    var o OrderDTO
    err := db.QueryRowContext(r.Context(),
        `SELECT id, status, total FROM orders WHERE id = $1 AND user_id = $2`,
        chi.URLParam(r, "id"), uid).Scan(&o.ID, &o.Status, &o.Total)
    if errors.Is(err, sql.ErrNoRows) { http.NotFound(w, r); return }
    // ...
}
```

- Gin: `auth := r.Group("/api", AuthRequired())`. Echo/Fiber: grup + middleware yang sama polanya.
- Decode body ke struct request khusus (DTO), bukan ke struct model DB. Pakai `dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 1<<20)); dec.DisallowUnknownFields()`.
- Response lewat struct DTO dengan tag `json`, atau `json:"-"` untuk field rahasia di model.
- JWT (`golang-jwt/jwt/v5`): `jwt.Parse(tok, keyFunc, jwt.WithValidMethods([]string{"HS256"}), jwt.WithExpirationRequired())`.
- Rate limit: `golang.org/x/time/rate` atau `httprate`. Di belakang proxy, ambil IP dari header hanya kalau proxy-nya tepercaya.

## GraphQL

- Introspection dan playground mati di production.
- Batas depth (mis. 7), complexity/cost, jumlah alias, dan ukuran batch query. Apollo Server: `introspection: false` dan plugin pembatas depth/cost; gqlgen: `extension.FixedComplexityLimit`.
- Otorisasi di resolver per object dan per field, bukan hanya di query root. Resolver relasi (`order.user.email`) tetap mengecek izin.
- Persisted queries/allowlist untuk API yang hanya dipakai aplikasi sendiri.

## Webhook masuk (Node/Go)

- Baca raw body, hitung HMAC, bandingkan dengan `crypto.timingSafeEqual` / `hmac.Equal`, cek timestamp (±5 menit), simpan ID event untuk menolak replay, balas cepat lalu proses async.

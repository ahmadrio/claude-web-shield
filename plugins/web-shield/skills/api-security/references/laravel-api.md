# API Laravel (10–12, Sanctum/Passport)

Aturan umum Laravel (env production, upload, header) ada di `secure-web/references/laravel.md`. File ini khusus API.

## Route: auth di level grup

```php
// routes/api.php
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:login');
Route::post('/otp/verify', [OtpController::class, 'verify'])->middleware('throttle:otp');

Route::middleware(['auth:sanctum', 'throttle:api'])->group(function () {
    Route::apiResource('orders', OrderController::class);

    Route::middleware('can:access-admin')->prefix('admin')->group(function () {
        Route::apiResource('users', Admin\UserController::class);
    });
});
```

- Inventaris: `php artisan route:list --path=api --json`. Setiap route tanpa `auth:sanctum`/`auth:api` harus memang publik.
- Matikan route starter kit yang tidak dipakai. Jangan biarkan route `/api/test` atau closure debug.
- Laravel 11+: `php artisan install:api` membuat `routes/api.php` dengan prefix `/api`. Pastikan rate limiter yang dipakai route (`throttle:api`, `throttle:login`, …) memang didefinisikan di `AppServiceProvider::boot()` seperti contoh di bawah, dan benar-benar terpasang di route (cek kolom middleware di `route:list`).

```php
// AppServiceProvider::boot()
RateLimiter::for('api', fn (Request $r) => Limit::perMinute(60)->by($r->user()?->id ?: $r->ip()));
RateLimiter::for('login', fn (Request $r) => [
    Limit::perMinute(5)->by(Str::lower((string) $r->input('email')).'|'.$r->ip()),
    Limit::perMinute(20)->by($r->ip()),
]);
RateLimiter::for('otp', fn (Request $r) => [
    Limit::perMinute(3)->by((string) $r->input('phone')),
    Limit::perDay(10)->by((string) $r->input('phone')),
]);
```

Rate limit per IP hanya akurat kalau trusted proxies benar (lihat `laravel.md`). Kalau salah, semua user terlihat satu IP dan saling terkunci.

## BOLA: scope ke pemilik

```php
public function show(Request $request, string $id)
{
    $order = $request->user()->orders()->with('items')->findOrFail($id);
    return new OrderResource($order);
}
```

Atau route model binding + Policy:

```php
public function update(UpdateOrderRequest $request, Order $order)
{
    Gate::authorize('update', $order);   // Laravel 11+; Laravel 10: $this->authorize('update', $order)
    $order->update($request->validated());
    return new OrderResource($order);
}
```

- `apiResource` + `authorizeResource` (Laravel 10) atau `Gate::authorize` di tiap method (11+). Jangan lupa `index`: daftar wajib di-scope, bukan `Order::paginate()`.
- Multi-tenant: global scope `TenantScope` + tetap cek di Policy.
- Nested: `Route::scopeBindings()`.
- Endpoint bulk: `$request->user()->orders()->whereIn('id', $ids)->get()`, lalu bandingkan jumlahnya dengan `count($ids)`.

## BFLA: permission di server

- Gate/Policy atau `spatie/laravel-permission` (`->middleware('permission:refund orders')`).
- FormRequest `authorize()` tidak asal `return true` untuk aksi sensitif.

## Mass assignment dan response

```php
class Order extends Model
{
    protected $fillable = ['address_id', 'note'];        // tanpa user_id, total, status
    protected $hidden = ['internal_note'];
}

class OrderResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'status' => $this->status,
            'total' => $this->total,
            'items' => OrderItemResource::collection($this->whenLoaded('items')),
            'customer_email' => $this->when($request->user()->can('viewCustomer', $this->resource), $this->user->email),
        ];
    }
}
```

- Jangan `return $order;` atau `return response()->json($user)` untuk model yang punya kolom sensitif.
- `address_id` dari body tetap dicek miliknya: `'address_id' => ['required', Rule::exists('addresses', 'id')->where('user_id', $request->user()->id)]`.

## Pagination

```php
$perPage = min(max($request->integer('per_page', 15), 1), 100);
return OrderResource::collection($request->user()->orders()->latest()->paginate($perPage));
```

## Sanctum / token

- `config/sanctum.php`: `'expiration' => 60 * 24 * 7` (menit) atau sesuai kebutuhan, plus `php artisan sanctum:prune-expired` di scheduler.
- Abilities: `$user->createToken('mobile', ['orders:read'])`, cek dengan `tokenCan()` atau middleware `abilities:`/`ability:`.
- Logout: `$request->user()->currentAccessToken()->delete()`. Ganti password: hapus semua token lain.
- SPA satu domain: pakai cookie stateful (`statefulApi()` di `bootstrap/app.php`, `SANCTUM_STATEFUL_DOMAINS`), bukan token di localStorage.
- Passport: matikan grant yang tidak dipakai (password grant sudah usang).

## Error dan dokumentasi

- `APP_DEBUG=false`. Untuk API, pastikan exception render JSON generik.
- Scribe/L5-Swagger/Scramble: lindungi route dokumentasi di production (middleware auth/IP) atau jangan publish.
- Telescope/Horizon/Pulse: gate admin.

## Webhook

- Route di `routes/api.php` (tanpa CSRF) atau `web.php` dengan pengecualian CSRF. Verifikasi signature dengan `hash_equals`, cek ulang status ke API provider, simpan ID event untuk idempotensi, balas 200 cepat lalu proses di queue.

## Test regresi BOLA (Pest)

```php
it('tidak bisa melihat order milik user lain', function () {
    [$a, $b] = User::factory()->count(2)->create();
    $order = Order::factory()->for($a)->create();

    $this->actingAs($b, 'sanctum')->getJson("/api/orders/{$order->id}")->assertNotFound();
    $this->actingAs($a, 'sanctum')->getJson("/api/orders/{$order->id}")->assertOk();
});
```

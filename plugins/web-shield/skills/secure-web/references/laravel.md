# Laravel (10–12)

Contoh memakai struktur Laravel 11+ (`bootstrap/app.php`). Untuk Laravel 10, daftarkan middleware di `app/Http/Kernel.php`.

## Production (.env dan deploy)

```dotenv
APP_ENV=production
APP_DEBUG=false
APP_URL=https://domainanda.com
SESSION_SECURE_COOKIE=true
SESSION_SAME_SITE=lax
LOG_LEVEL=warning
```

- `APP_KEY` unik per environment dan tidak pernah di-commit.
- Document root web server wajib ke `public/`. Kalau ke root proyek, `.env` bisa diunduh orang.
- Deploy: `composer install --no-dev --optimize-autoloader`, lalu `php artisan optimize` (config, route, view cache). Jalankan `composer audit`.
- Telescope, Horizon, Debugbar, Log Viewer: jangan dipasang di production, atau lindungi dengan gate yang mengecek user admin.
- PHP: `expose_php = Off` di `php.ini` untuk menghapus header `X-Powered-By`.
- Di belakang Nginx/Cloudflare: set trusted proxies dengan benar agar `$request->ip()` dan `isSecure()` akurat (rate limit per IP bergantung pada ini): `$middleware->trustProxies(at: ['127.0.0.1'])`, sesuaikan dengan IP proxy Anda.

## Mass assignment

- Model memakai `$fillable` eksplisit. Hindari `$guarded = []`.
- Controller: `Post::create($request->validated())`, bukan `$request->all()`.
- Field sensitif (`role`, `is_admin`, `user_id`, `price`, `balance`, `status`) jangan masuk `$fillable` kalau nilainya bisa datang dari user. Set manual:

```php
$order = new Order($request->validated());
$order->user_id = $request->user()->id;
$order->total = $cart->total(); // dihitung di server
$order->save();
```

## Validasi

- Pakai FormRequest. Method `authorize()` benar-benar mengecek izin, jangan asal `return true`.
- Kolom sort/filter dari user: `'sort' => ['nullable', Rule::in(['created_at', 'price', 'name'])]`.

## Otorisasi (cegah IDOR)

- Buat Policy per model. Di controller: `Gate::authorize('update', $post);` (Laravel 11+) atau `$this->authorize('update', $post);`.
- Scope query ke pemilik:

```php
$order = $request->user()->orders()->findOrFail($id); // bukan Order::findOrFail($id)
```

- Nested route: `Route::scopeBindings()->group(...)` agar `/users/{user}/posts/{post}` memastikan post itu milik user tersebut.
- Area admin: middleware role ditambah policy, jangan hanya menyembunyikan menu.

## Query

- Eloquent dan Query Builder aman. Raw query wajib binding:

```php
Order::whereRaw('total > ?', [$min])->get();
DB::select('select * from orders where user_id = ?', [$userId]);
```

- `orderBy($request->sort)` hanya setelah di-whitelist (nama kolom tidak bisa di-binding).
- Jangan interpolasi `"... $var ..."` atau konkatenasi `'...' . $var` ke `DB::raw`, `whereRaw`, `selectRaw`, `orderByRaw`, `havingRaw`.

## Blade, Inertia, Livewire

- `{{ $x }}` aman. `{!! $x !!}` hanya untuk HTML yang sudah disanitasi (mis. package `mews/purifier`: `{!! clean($post->body) !!}`).
- Data ke JavaScript: `@json($data)` atau `{{ Js::from($data) }}`.
- **Inertia:** semua props dan shared data (`HandleInertiaRequests::share`) tampil di source halaman. Kirim hanya field yang dibutuhkan (API Resource atau `->only([...])`). Jangan share object user lengkap.
- **Livewire:** property public bisa diubah dari browser. Validasi dan otorisasi di setiap action, kunci ID dengan atribut `#[Locked]`.

## Auth

```php
// app/Providers/AppServiceProvider.php → boot()
RateLimiter::for('login', function (Request $request) {
    return Limit::perMinute(5)->by(Str::lower((string) $request->input('email')).'|'.$request->ip());
});

// routes/web.php
Route::post('/login', [LoginController::class, 'store'])->middleware('throttle:login');
```

- Starter kit (Breeze/Fortify/Jetstream) sudah punya rate limit login. Jangan dihapus.
- Aturan password: `Password::min(8)->letters()->numbers()->uncompromised()`.
- Login: `$request->session()->regenerate()`. Logout: `Auth::logout(); $request->session()->invalidate(); $request->session()->regenerateToken();`.
- Sanctum: set `expiration` di `config/sanctum.php`, abilities token seminimal mungkin. SPA di domain yang sama pakai autentikasi cookie (stateful), bukan token di localStorage.
- Model User: `$hidden = ['password', 'remember_token', 'two_factor_secret', 'two_factor_recovery_codes']`.

## CSRF dan webhook

- CSRF aktif default untuk route web. Pengecualian hanya untuk webhook yang diverifikasi signature-nya:

```php
// bootstrap/app.php
->withMiddleware(function (Middleware $middleware) {
    $middleware->validateCsrfTokens(except: ['webhook/midtrans']);
})
```

- Midtrans: cocokkan `signature_key` = `hash('sha512', $order_id.$status_code.$gross_amount.$serverKey)` dengan `hash_equals()`, lalu cek ulang status transaksi ke API Midtrans sebelum mengubah order. Xendit: cocokkan header `x-callback-token`.
- Proses webhook harus idempoten (webhook yang sama bisa datang dua kali).

## Upload

```php
$request->validate([
    'file' => ['required', 'file', 'mimes:jpg,jpeg,png,webp,pdf', 'max:2048'], // KB
]);

$path = $request->file('file')->store('uploads'); // disk 'local' = storage/app/private (Laravel 11+)
```

- `store()` sudah memakai nama acak (`hashName()`). Jangan menyimpan dengan `getClientOriginalName()`.
- File privat diakses lewat controller yang mengecek policy, atau `URL::temporarySignedRoute()` dengan middleware `signed`.
- Tolak SVG dari user kecuali disanitasi. Jangan simpan upload langsung di `public/`.

## Security headers

```php
// app/Http/Middleware/SecurityHeaders.php
namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class SecurityHeaders
{
    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);

        $response->headers->set('X-Content-Type-Options', 'nosniff');
        $response->headers->set('X-Frame-Options', 'SAMEORIGIN');
        $response->headers->set('Referrer-Policy', 'strict-origin-when-cross-origin');
        $response->headers->set('Permissions-Policy', 'camera=(), microphone=(), geolocation=()');

        if ($request->isSecure()) {
            $response->headers->set('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
        }

        return $response;
    }
}
```

Daftarkan di `bootstrap/app.php`: `$middleware->append(\App\Http\Middleware\SecurityHeaders::class);`

- CSP: mulai dengan header `Content-Security-Policy-Report-Only`, lalu tegakkan. Dengan Vite, pakai `Vite::useCspNonce()` atau package `spatie/laravel-csp`.

## Lain-lain

- Kolom sensitif (NIK, nomor rekening): cast `'nik' => 'encrypted'`.
- Link download/unsubscribe: signed URL.
- Job/queue yang memproses input user tetap divalidasi ulang.
- Jangan `Log::info($request->all())` karena bisa berisi password.

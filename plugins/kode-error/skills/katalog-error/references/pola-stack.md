# Pola kode error per stack

Bentuk respons API yang disarankan (field `message` dipertahankan supaya cocok dengan bawaan Laravel):

```json
{ "kode": "KOS-3001", "message": "Data tidak ditemukan.", "solusi": "Muat ulang halaman...", "id": "01JH3K8Z6Q" }
```

`id` adalah ID kejadian: acak, dibuat per permintaan, dan ditulis juga di log.

## Laravel

`buat php app/Enums/KodeError.php`, lalu satu exception untuk semua error yang dikenal:

```php
final class AplikasiException extends \RuntimeException
{
    public function __construct(public readonly KodeError $kode, ?\Throwable $asal = null)
    {
        parent::__construct($kode->pesan(), 0, $asal);
    }
}

// Pakai
throw new AplikasiException(KodeError::KamarPenuh);
```

`bootstrap/app.php`: `Context` ikut tertulis di setiap log pada permintaan yang sama.

```php
->withExceptions(function (Exceptions $exceptions) {
    $exceptions->render(function (\Throwable $e, Request $request) {
        if (! $request->expectsJson() || $e instanceof HttpResponseException) {
            return null; // halaman web: resources/views/errors/*.blade.php, tampilkan kode di sana
        }
        $kode = match (true) {
            $e instanceof AplikasiException => $e->kode,
            $e instanceof ValidationException => KodeError::InputTidakValid,
            $e instanceof AuthenticationException => KodeError::SesiHabis,
            $e instanceof AccessDeniedHttpException, $e instanceof AuthorizationException => KodeError::TidakBerhak,
            $e instanceof NotFoundHttpException, $e instanceof ModelNotFoundException => KodeError::DataTidakDitemukan,
            $e instanceof TooManyRequestsHttpException => KodeError::TerlaluSering,
            $e instanceof HttpExceptionInterface => null,       // 405, 419, 503: status bawaan dipertahankan
            default => config('app.debug') ? null : KodeError::TakTerduga, // saat debug, stack trace tetap tampil
        };
        if ($kode === null) {
            return null;
        }

        return response()->json(array_filter([
            'kode' => $kode->value,
            'message' => $kode->pesan(),
            'solusi' => $kode->solusi(),
            'errors' => $e instanceof ValidationException ? $e->errors() : null,
            'id' => Context::get('id_kejadian'),
        ]), $e instanceof ValidationException ? $e->status : $kode->http(),
            $e instanceof HttpExceptionInterface ? $e->getHeaders() : []); // mis. Retry-After
    });
})
```

Isi `id_kejadian` di middleware paling awal: `Context::add('id_kejadian', (string) Str::ulid());`

## React, Next.js, TypeScript

`buat ts src/lib/kode-error.ts`:

```ts
export class AplikasiError extends Error {
  constructor(readonly kunci: KunciError, readonly id?: string, options?: ErrorOptions) {
    super(KODE_ERROR[kunci].pesan, options);
  }
  get kode() { return KODE_ERROR[this.kunci].kode; }
}
```

- Satu komponen `<PesanError>` menampilkan pesan, solusi, kode, dan tombol **Salin kode**. Jangan merakit teks error di setiap halaman.
- Pasang di `error.tsx`/`global-error.tsx` (Next.js) atau Error Boundary, dengan `TAK_TERDUGA` sebagai bawaan. Di Next.js, `error.digest` bisa dipakai sebagai ID kejadian.
- `fetch` gagal tanpa respons → `KONEKSI_PUTUS`. Respons punya `kode` → tampilkan apa adanya.

## Go

`buat go internal/galat/kode.go`:

```go
return fmt.Errorf("booking %d: %w", id, galat.ErrKamarPenuh) // konteks untuk log

// Satu tempat yang mengubah error menjadi respons
var k galat.KodeError
if !errors.As(err, &k) {
    k = galat.ErrTakTerduga
}
slog.ErrorContext(ctx, "permintaan gagal", "kode", k.Kode, "id", idKejadian, "err", err)
c.JSON(k.HTTP, gin.H{"kode": k.Kode, "message": k.Pesan, "solusi": k.Solusi, "id": idKejadian})
```

## macOS dan iOS (Swift)

`buat swift Sources/<App>/KodeError.swift`. Enum-nya sudah `LocalizedError`, jadi `Alert` dan `NSAlert(error:)` langsung menampilkan pesan, kode, dan solusinya.

```swift
throw KodeError.izinDitolak

catch let galat as KodeError { tampilkan(galat) }
catch {
    let id = UUID().uuidString.prefix(8)
    log.error("\(KodeError.takTerduga.kode, privacy: .public) \(id, privacy: .public): \(error.localizedDescription, privacy: .private)")
    tampilkan(.takTerduga, id: String(id))
}
```

Kode 7001–7008 sudah dipakai template `PembaruOtomatis.swift` dari plugin `macos-app` (`init --preset macos`).

## Stack lain

Kotlin, Dart, dan lainnya: baca `errors.json` saat build, atau tulis enum manual dengan nomor yang sama. `cek` tetap mencari `KOS-NNNN` di `.kt`, `.java`, `.dart`, `.rs`, `.py`, `.rb`, dan `.cs`.

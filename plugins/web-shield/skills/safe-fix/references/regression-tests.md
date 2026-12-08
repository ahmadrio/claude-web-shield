# Contoh test regresi keamanan

Setiap perbaikan membawa minimal satu test "jalur sah tetap jalan" dan satu test "jalur serangan tertolak". Sesuaikan nama model/route dengan proyek.

## Laravel (Pest)

```php
use App\Models\{Order, User};

it('pemilik tetap bisa melihat ordernya', function () {
    $user = User::factory()->create();
    $order = Order::factory()->for($user)->create();
    $this->actingAs($user, 'sanctum')->getJson("/api/orders/{$order->id}")->assertOk()->assertJsonPath('data.id', $order->id);
});

it('user lain tidak bisa melihat order (BOLA)', function () {
    $order = Order::factory()->create();
    $this->actingAs(User::factory()->create(), 'sanctum')->getJson("/api/orders/{$order->id}")->assertNotFound();
});

it('field sensitif dari body diabaikan (mass assignment)', function () {
    $user = User::factory()->create(['role' => 'customer']);
    $this->actingAs($user, 'sanctum')->patchJson('/api/profile', ['name' => 'Baru', 'role' => 'admin'])->assertOk();
    expect($user->fresh())->name->toBe('Baru')->role->toBe('customer');
});

it('user biasa tidak bisa memanggil endpoint admin (BFLA)', function () {
    $this->actingAs(User::factory()->create(), 'sanctum')->deleteJson('/api/admin/users/1')->assertForbidden();
});

it('response tidak membocorkan field rahasia', function () {
    $user = User::factory()->create();
    $this->actingAs($user, 'sanctum')->getJson('/api/user')->assertOk()
        ->assertJsonMissingPath('password')->assertJsonMissingPath('remember_token');
});

it('login dibatasi setelah percobaan berulang', function () {
    foreach (range(1, 5) as $_) {
        $this->postJson('/api/login', ['email' => 'a@b.c', 'password' => 'salah']);
    }
    $this->postJson('/api/login', ['email' => 'a@b.c', 'password' => 'salah'])->assertStatus(429);
});
```

PHPUnit: struktur sama dengan `$this->actingAs(...)` di method `test_...`.

## Node (Vitest/Jest + supertest)

```ts
import request from 'supertest'
import { app } from '../src/app'

it('pemilik bisa, user lain tidak (BOLA)', async () => {
  const { tokenA, tokenB, orderOfA } = await seedTwoUsers()
  await request(app).get(`/api/orders/${orderOfA.id}`).set('Authorization', `Bearer ${tokenA}`).expect(200)
  await request(app).get(`/api/orders/${orderOfA.id}`).set('Authorization', `Bearer ${tokenB}`).expect(404)
})

it('origin asing tidak dipantulkan CORS', async () => {
  const res = await request(app).get('/api/health').set('Origin', 'https://evil.example')
  expect(res.headers['access-control-allow-origin']).toBeUndefined()
})
```

## Go (httptest)

```go
func TestOrderBOLA(t *testing.T) {
    srv := httptest.NewServer(newRouter(testDB))
    defer srv.Close()
    a, b := seedUser(t, "a"), seedUser(t, "b")
    order := seedOrder(t, a)

    if code := get(t, srv.URL+"/orders/"+order.ID, a.Token); code != http.StatusOK {
        t.Fatalf("pemilik dapat %d, harusnya 200", code)
    }
    if code := get(t, srv.URL+"/orders/"+order.ID, b.Token); code != http.StatusNotFound {
        t.Fatalf("user lain dapat %d, harusnya 404", code)
    }
}
```

## Kalau proyek belum punya test

- Laravel: `php artisan make:test OrderSecurityTest --pest` (atau tanpa `--pest`), pakai `RefreshDatabase` dengan SQLite in-memory di `phpunit.xml`.
- Node: `npm i -D vitest supertest`, ekspor `app` tanpa `listen()`.
- Go: `go test ./...` dengan `httptest`.

Kalau menyiapkan test tidak memungkinkan (tanpa DB test, waktu terbatas), tuliskan langkah uji manual yang spesifik di laporan: akun mana, request apa, hasil yang diharapkan.

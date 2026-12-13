// Contoh skenario E2E untuk ego-browser. Ganti selector dan teks sesuai aplikasi.
// Selector ego: CSS ("input[name=email]"), text=..., loc=role:button[name='Masuk'], xpath=...
export default {
  name: "login berhasil lalu logout",
  // skip: true,   // aktifkan untuk melewati skenario ini sementara

  async run({ page, step, expect, env, goto }) {
    await step("buka halaman login", async () => {
      await goto("/login");
      await expect.visible(page, "input[name=email]");
    });

    await step("login dengan akun uji", async () => {
      await page.fill("input[name=email]", env.E2E_EMAIL);
      await page.fill("input[name=password]", env.E2E_PASSWORD);
      await page.click("button[type=submit]");
      await expect.url(page, "/dashboard");
      await expect.text(page, "Dashboard");
    });

    await step("data akun lain tidak bisa diakses", async () => {
      // Contoh cek keamanan ringan: API milik user lain harus ditolak (403/404).
      await expect.status(page, "/api/orders/999999", [403, 404]);
    });

    await step("logout", async () => {
      await page.click("text=Keluar");
      await expect.url(page, "/login");
    });

    await step("halaman dashboard tertutup setelah logout", async () => {
      await goto("/dashboard");
      await expect.url(page, "/login");
    });
  },
};

# React (Vite/SPA) dan Next.js

## Prinsip: semua yang dikirim ke browser itu publik

- Variabel `VITE_*`, `NEXT_PUBLIC_*`, `REACT_APP_*`, dan nilai `env` di `next.config` ikut masuk bundle. Jangan taruh secret di sana: API key server, service-role key Supabase, server key Midtrans, token WA gateway, kredensial database.
- Validasi dan pengecekan role di frontend hanya untuk UX. Server atau API wajib mengecek ulang.

## XSS

- Hindari `dangerouslySetInnerHTML`. Kalau wajib: `DOMPurify.sanitize(html)`.
- URL dari user ke `href`/`src`: izinkan hanya protokol aman.

```ts
export function safeUrl(input: string): string {
  try {
    const url = new URL(input, window.location.origin)
    return ['http:', 'https:', 'mailto:', 'tel:'].includes(url.protocol) ? url.href : '#'
  } catch {
    return '#'
  }
}
```

- Jangan `eval`, `new Function`, atau `innerHTML` dengan data user.
- Markdown dari user: matikan raw HTML atau sanitasi (`rehype-sanitize`).

## Token dan session

- Utamakan cookie `HttpOnly; Secure; SameSite=Lax` yang di-set server. Hindari access token jangka panjang di localStorage karena bisa dicuri lewat XSS.
- Kalau terpaksa menyimpan token di client: masa berlaku pendek, refresh token di cookie HttpOnly, dan CSP ketat.

## Build dan dependency

- Source map production mati: Vite `build.sourcemap: false` (default), Next `productionBrowserSourceMaps: false` (default). Pastikan tidak dinyalakan. Kalau butuh untuk Sentry, pakai source map `hidden`, upload ke Sentry, lalu hapus dari output.
- Lockfile di-commit. CI/deploy pakai `npm ci` atau `pnpm install --frozen-lockfile`. Jalankan `npm audit --omit=dev` sebelum rilis.
- Cek nama package sebelum install (typosquat seperti `axois`, `reactt`): lihat jumlah download, repo, dan maintainer.

## Next.js

- **Update rutin ke patch terbaru.** Contoh celah besar sebelumnya:
  - CVE-2025-29927: bypass middleware lewat header `x-middleware-subrequest` (Next.js ≤ 15.2.2).
  - React2Shell CVE-2025-55182 (Desember 2025): remote code execution tanpa login di React Server Components. Kena App Router di Next.js 15.x dan 16.x yang belum di-patch.
  - Cek versi: `npm ls next react react-dom`, lalu bandingkan dengan advisory terbaru di nextjs.org/blog.
- Next.js 16 mengganti nama `middleware.ts` menjadi `proxy.ts` (export function `proxy`). Auth jangan hanya di sana. Cek session lagi di Server Component, Route Handler, Server Action, atau data access layer.
- **Server Actions adalah endpoint POST publik.** Setiap action wajib cek session, otorisasi, dan validasi input, walau tombolnya hanya tampil untuk admin:

```ts
'use server'
import { z } from 'zod'

export async function deletePost(formData: FormData) {
  const session = await auth()
  if (!session?.user) throw new Error('Unauthorized')

  const { id } = z.object({ id: z.string().uuid() }).parse({ id: formData.get('id') })
  await db.post.delete({ where: { id, authorId: session.user.id } }) // di-scope ke pemilik
}
```

- File yang mengakses database atau secret: tambahkan `import 'server-only'` agar build gagal kalau file itu ter-import ke Client Component.
- Jangan kirim object database utuh ke Client Component. Props ikut terserialisasi ke HTML. Pilih field yang perlu saja.
- `images.remotePatterns` dibuat spesifik. Jangan `hostname: '**'`, karena server bisa disalahgunakan jadi proxy gambar.
- Security headers:

```ts
// next.config.ts
import type { NextConfig } from 'next'

const securityHeaders = [
  { key: 'Strict-Transport-Security', value: 'max-age=31536000; includeSubDomains' },
  { key: 'X-Content-Type-Options', value: 'nosniff' },
  { key: 'X-Frame-Options', value: 'SAMEORIGIN' },
  { key: 'Referrer-Policy', value: 'strict-origin-when-cross-origin' },
  { key: 'Permissions-Policy', value: 'camera=(), microphone=(), geolocation=()' },
]

const nextConfig: NextConfig = {
  poweredByHeader: false,
  async headers() {
    return [{ source: '/:path*', headers: securityHeaders }]
  },
}

export default nextConfig
```

- CSP dengan nonce: ikuti panduan resmi Next.js "Content Security Policy". Mulai dari `Content-Security-Policy-Report-Only`.

## SPA (Vite) di hosting statis

- Header keamanan di-set di hosting. Vercel (`vercel.json`):

```json
{
  "headers": [
    {
      "source": "/(.*)",
      "headers": [
        { "key": "X-Content-Type-Options", "value": "nosniff" },
        { "key": "X-Frame-Options", "value": "SAMEORIGIN" },
        { "key": "Referrer-Policy", "value": "strict-origin-when-cross-origin" },
        { "key": "Strict-Transport-Security", "value": "max-age=31536000; includeSubDomains" }
      ]
    }
  ]
}
```

- Netlify: file `public/_headers`. Nginx: lihat [server-vps.md](server-vps.md).
- Base URL API boleh publik. Kunci akses API tidak.

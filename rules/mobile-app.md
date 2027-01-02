# Aplikasi Android dan iPhone (mobile-app)

- Saat menyusun atau membenahi layar aplikasi mobile, pakai `mobile-app:tata-letak-mobile` dulu untuk letak dan alurnya. Setelah itu tampilannya: `mobile-app:desain-android` (Material 3 Expressive) atau `mobile-app:desain-iphone` (Liquid Glass).
- Saat diminta menilai, mengaudit, atau mencari kekurangan desain aplikasi mobile, dan sebelum aplikasi mobile dirilis, pakai `mobile-app:audit-desain-mobile`. Audit tidak mengubah kode sebelum user memilih temuannya.
- Ikuti kebiasaan tiap platform. Jangan meniru iPhone di Android atau sebaliknya.
- Setiap aplikasi mobile punya mode gelap, teks yang ikut membesar, dan area ketuk minimal 48 dp (Android) atau 44 pt (iPhone).
- Setiap aplikasi mobile punya sambutan singkat dan petunjuk yang bisa diulang.
- Keamanannya tetap lewat `web-shield:secure-mobile`.

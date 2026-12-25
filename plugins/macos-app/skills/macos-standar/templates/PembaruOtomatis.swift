// PembaruOtomatis.swift · template plugin macos-app
//
// Auto-update + auto-install tanpa pustaka luar, lewat GitHub Releases:
// cek → unduh → periksa tanda tangan → tunggu saat aman → tukar app → buka lagi.
// Kalau satu langkah gagal, app lama tetap terpasang.
//
// Pemakaian (lihat references/auto-update.md):
//   let pembaru = PembaruOtomatis(.init(repo: "ahmadrio/nama-app-release", awalanBerkas: "Nama-App"))
//   pembaru.alasanMenunggu = { perekam.sedangMerekam ? "Sedang merekam" : nil }
//   pembaru.mulai()          // di applicationDidFinishLaunching
//
// Butuh Swift 6.2+ dan macOS 26+. Jalan di mode bahasa Swift 5 maupun 6.

import AppKit
import Observation
import OSLog
import Security

@MainActor
@Observable
final class PembaruOtomatis {
    nonisolated struct Konfigurasi: Sendable {
        /// Repo PUBLIK tempat rilis. Berkas di repo privat tidak bisa diunduh pengguna,
        /// dan token GitHub tidak boleh ditanam di aplikasi.
        var repo: String
        /// "Nama-App" berarti berkas rilisnya "Nama-App-1.2.0.zip" dengan tag "v1.2.0".
        var awalanBerkas: String
        var jarakCek: TimeInterval = 6 * 60 * 60
        var jedaAwal: Duration = .seconds(10)
        var api = URL(string: "https://api.github.com")!
        var unduhan = URL(string: "https://github.com")!
    }

    enum Status: Equatable {
        case siaga, mengecek, terbaru
        case mengunduh(String)
        case menunggu(versi: String, alasan: String)
        case memasang(String)
        /// Sudah terpasang, tetapi app menolak ditutup: aktif setelah dibuka ulang.
        case perluDibukaUlang(String)
        case gagal(String)
    }

    private(set) var status = Status.siaga
    /// Terisi sekali setelah app dibuka lagi oleh pembaruan, untuk pesan "Diperbarui ke 1.2.0".
    private(set) var baruDiperbaruiKe: String?
    /// Tampilkan sebagai sakelar "Perbarui otomatis" di Settings. Bawaan: menyala.
    var otomatis: Bool { didSet { defaults.set(otomatis, forKey: Kunci.otomatis) } }

    /// Kembalikan alasan kalau app belum boleh ditutup (merekam, mengekspor, dokumen belum disimpan).
    @ObservationIgnored var alasanMenunggu: () -> String? = { nil }

    @ObservationIgnored private let konfigurasi: Konfigurasi
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "app", category: "pembaruan")
    @ObservationIgnored private var jadwal: Task<Void, Never>?
    @ObservationIgnored private var sibuk = false
    @ObservationIgnored private var sudahTerpasang: Versi?

    private enum Kunci {
        static let otomatis = "pembaruan.otomatis"
        static let terakhirCek = "pembaruan.terakhirCek"
        static let versiGagal = "pembaruan.versiGagal"
        static let waktuGagal = "pembaruan.waktuGagal"
        static let baruTerpasang = "pembaruan.baruTerpasang"
    }

    init(_ konfigurasi: Konfigurasi, defaults: UserDefaults = .standard) {
        self.konfigurasi = konfigurasi
        self.defaults = defaults
        otomatis = defaults.object(forKey: Kunci.otomatis) as? Bool ?? true
        if let versi = defaults.string(forKey: Kunci.baruTerpasang) {
            defaults.removeObject(forKey: Kunci.baruTerpasang)
            if versi == Self.versiIni?.description { baruDiperbaruiKe = versi }
        }
    }

    // MARK: - Dipanggil aplikasi

    /// Cek beberapa detik setelah app dibuka, lalu berkala selama app berjalan.
    func mulai() {
        #if !DEBUG   // Build debug tidak boleh ditimpa versi rilis.
        guard jadwal == nil else { return }
        jadwal = Task { [weak self, jeda = konfigurasi.jedaAwal] in
            try? await Task.sleep(for: jeda)
            while !Task.isCancelled {
                await self?.cekKalauWaktunya()
                // Lebih rapat dari jarakCek, supaya cek yang gagal (tidak ada internet) cepat diulang.
                try? await Task.sleep(for: .seconds(15 * 60), tolerance: .seconds(60))
            }
        }
        #endif
    }

    /// Untuk menu "Periksa Pembaruan…". Kalau ada versi baru, langsung dipasang.
    func cekSekarang() {
        Task { await jalankan(manual: true) }
    }

    // MARK: - Alur

    static var versiIni: Versi? { Versi(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) }

    private func cekKalauWaktunya() async {
        let terakhir = defaults.object(forKey: Kunci.terakhirCek) as? Date ?? .distantPast
        // abs: jam Mac yang pernah salah maju tidak boleh menghentikan pengecekan.
        guard otomatis, abs(terakhir.timeIntervalSinceNow) >= konfigurasi.jarakCek else { return }
        await jalankan(manual: false)
    }

    private func jalankan(manual: Bool) async {
        guard !sibuk, let sekarang = Self.versiIni else { return }
        sibuk = true
        defer { sibuk = false }
        status = .mengecek

        let baru: Versi
        do {
            baru = try await versiTerbaru()
        } catch {
            log.info("cek pembaruan gagal: \(error.localizedDescription, privacy: .public)")
            status = manual ? .gagal("Tidak bisa memeriksa pembaruan. Periksa koneksi internet. (Kode 7001)") : .siaga
            return
        }
        defaults.set(Date(), forKey: Kunci.terakhirCek)
        guard baru > sekarang else { status = .terbaru; return }
        if baru == sudahTerpasang { status = .perluDibukaUlang(baru.description); return }
        // Rilis yang rusak tidak diunduh berulang-ulang; dicoba lagi sehari kemudian.
        if !manual, defaults.string(forKey: Kunci.versiGagal) == baru.description,
           let waktu = defaults.object(forKey: Kunci.waktuGagal) as? Date, abs(waktu.timeIntervalSinceNow) < 24 * 60 * 60 {
            status = .siaga
            return
        }

        do {
            try await pasang(baru, manual: manual)
        } catch {
            log.error("pembaruan ke \(baru.description, privacy: .public) gagal: \(error.localizedDescription, privacy: .public)")
            defaults.set(baru.description, forKey: Kunci.versiGagal)
            defaults.set(Date(), forKey: Kunci.waktuGagal)
            status = .gagal(error.localizedDescription)
        }
    }

    private func pasang(_ versi: Versi, manual: Bool) async throws {
        let app = Bundle.main.bundleURL
        // App yang dibuka langsung dari Downloads berjalan dari salinan sementara (App Translocation).
        guard !app.path.contains("/AppTranslocation/"),
              FileManager.default.isWritableFile(atPath: app.deletingLastPathComponent().path)
        else { throw Masalah(7002, "Pindahkan aplikasi ini ke folder Applications supaya bisa diperbarui otomatis.") }

        status = .mengunduh(versi.description)
        let zip = try await unduh(versi)
        let salinan = try await Task.detached(priority: .utility) {
            defer { try? FileManager.default.removeItem(at: zip) }
            return try Paket.siapkan(zip: zip, menggantikan: app, versi: versi)
        }.value
        defer { try? FileManager.default.removeItem(at: salinan.deletingLastPathComponent()) }

        repeat {
            while let alasan = alasanMenunggu() ?? (manual ? nil : alasanMasihDipakai()) {
                status = .menunggu(versi: versi.description, alasan: alasan)
                try await Task.sleep(for: .seconds(2))
            }
            // Menunggu bisa berhari-hari: periksa lagi tepat sebelum dipasang.
            try await Task.detached(priority: .utility) { try Paket.periksa(salinan, versi: versi) }.value
        } while alasanMenunggu() != nil

        status = .memasang(versi.description)
        try Paket.tukar(app, salinan)
        do {
            try bukaUlang(app, versi: versi)
        } catch {
            try? Paket.tukar(app, salinan)
            throw error
        }
    }

    /// Jangan menutup app yang sedang dipakai: tunggu sampai user pindah app atau diam dua menit.
    private func alasanMasihDipakai() -> String? {
        guard NSApp.isActive, let semua = CGEventType(rawValue: ~0) else { return nil }
        let diam = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: semua)
        return diam < 120 ? "Menunggu aplikasi tidak dipakai" : nil
    }

    private func bukaUlang(_ app: URL, versi: Versi) throws {
        let pembantu = Process()
        pembantu.executableURL = URL(filePath: "/bin/sh")
        // PID dan path dikirim sebagai argumen, tidak pernah menjadi bagian skrip.
        pembantu.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.1; done; exec /usr/bin/open -g \"$2\"",
                              "sh", "\(getpid())", app.path]
        try pembantu.run()
        defaults.set(versi.description, forKey: Kunci.baruTerpasang)
        defaults.removeObject(forKey: Kunci.versiGagal)
        sudahTerpasang = versi
        log.notice("terpasang \(versi.description, privacy: .public), membuka ulang")
        // Di luar Task ini: saat ditutup, AppKit bisa menjalankan run loop di dalam pekerjaan yang sedang berjalan.
        RunLoop.main.perform {
            MainActor.assumeIsolated {
                NSApp.terminate(nil)
                // Hanya sampai di sini kalau app menolak ditutup.
                pembantu.terminate()
                self.status = .perluDibukaUlang(versi.description)
            }
        }
    }

    // MARK: - Jaringan

    private func versiTerbaru() async throws -> Versi {
        struct Rilis: Decodable { let tag_name: String }
        var permintaan = URLRequest(url: konfigurasi.api.appending(path: "repos/\(konfigurasi.repo)/releases/latest"))
        permintaan.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        permintaan.setValue(konfigurasi.awalanBerkas, forHTTPHeaderField: "User-Agent")
        permintaan.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, jawaban) = try await URLSession.shared.data(for: permintaan)
        guard (jawaban as? HTTPURLResponse)?.statusCode == 200,
              let versi = Versi(try JSONDecoder().decode(Rilis.self, from: data).tag_name)
        else { throw Masalah(7001, "Jawaban server pembaruan tidak dikenali.") }
        return versi
    }

    private func unduh(_ versi: Versi) async throws -> URL {
        // Alamat disusun dari repo dan versi, tidak pernah diambil dari jawaban server.
        let alamat = konfigurasi.unduhan
            .appending(path: "\(konfigurasi.repo)/releases/download/v\(versi)/\(konfigurasi.awalanBerkas)-\(versi).zip")
        let (berkas, jawaban) = try await URLSession.shared.download(from: alamat)
        let zip = FileManager.default.temporaryDirectory.appending(path: "pembaruan-\(UUID().uuidString).zip")
        try FileManager.default.moveItem(at: berkas, to: zip)
        guard (jawaban as? HTTPURLResponse)?.statusCode == 200 else {
            try? FileManager.default.removeItem(at: zip)
            throw Masalah(7003, "Berkas versi \(versi) tidak bisa diunduh.")
        }
        return zip
    }
}

// MARK: - Versi

nonisolated struct Versi: Comparable, Sendable, CustomStringConvertible {
    private let bagian: [Int]
    var description: String { bagian.map(String.init).joined(separator: ".") }

    /// Hanya menerima "1.2.0" atau "v1.2.0", jadi teks sembarang dari server ditolak.
    init?(_ teks: String?) {
        guard let cocok = teks?.wholeMatch(of: #/v?([0-9]{1,6})\.([0-9]{1,6})\.([0-9]{1,6})/#),
              let a = Int(cocok.1), let b = Int(cocok.2), let c = Int(cocok.3) else { return nil }
        bagian = [a, b, c]
    }

    static func < (kiri: Versi, kanan: Versi) -> Bool { kiri.bagian.lexicographicallyPrecedes(kanan.bagian) }
}

/// Kode 7001–7009 terdaftar di katalog error (plugin kode-error, preset "macos").
nonisolated struct Masalah: LocalizedError {
    let kode: Int
    let errorDescription: String?
    init(_ kode: Int, _ pesan: String) {
        self.kode = kode
        errorDescription = "\(pesan) (Kode \(kode))"
    }
}

// MARK: - Paket

/// Berkas yang diunduh app sendiri tidak dikarantina, jadi Gatekeeper tidak memeriksanya.
/// Pemeriksaan di sinilah yang menahan aplikasi palsu, sekalipun akun GitHub disusupi.
nonisolated enum Paket {
    /// Ekstrak di volume yang sama dengan app lama (syarat tukar satu langkah), lalu periksa.
    static func siapkan(zip: URL, menggantikan app: URL, versi: Versi) throws -> URL {
        let berkas = FileManager.default
        let folder = try berkas.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        do {
            let ditto = Process()
            ditto.executableURL = URL(filePath: "/usr/bin/ditto")
            ditto.arguments = ["-x", "-k", zip.path, folder.path]
            try ditto.run()
            ditto.waitUntilExit()
            let isi = try berkas.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).filter { $0.pathExtension == "app" }
            guard ditto.terminationStatus == 0, isi.count == 1, let baru = isi.first else {
                throw Masalah(7004, "Unduhan pembaruan rusak atau tidak lengkap.")
            }
            try periksa(baru, versi: versi)
            return baru
        } catch {
            try? berkas.removeItem(at: folder)
            throw error
        }
    }

    static func periksa(_ app: URL, versi: Versi) throws {
        // Symlink bisa menunjuk ke app sah yang lain.
        let jenis = try FileManager.default.attributesOfItem(atPath: app.path)[.type] as? FileAttributeType
        guard jenis == .typeDirectory else { throw Masalah(7004, "Unduhan pembaruan tidak berisi aplikasi.") }

        // Syarat yang sama dengan yang dipakai macOS untuk mempertahankan izin privasi:
        // bundle ID dan sertifikat harus sama dengan app yang sedang berjalan.
        var diri: SecCode?
        var berkasDiri: SecStaticCode?
        var syarat: SecRequirement?
        var baru: SecStaticCode?
        guard SecCodeCopySelf([], &diri) == errSecSuccess, let diri,
              SecCodeCopyStaticCode(diri, [], &berkasDiri) == errSecSuccess, let berkasDiri,
              SecCodeCopyDesignatedRequirement(berkasDiri, [], &syarat) == errSecSuccess, let syarat,
              SecStaticCodeCreateWithPath(app as CFURL, [], &baru) == errSecSuccess, let baru
        else { throw Masalah(7005, "Tanda tangan aplikasi tidak bisa dibaca.") }
        let ketat = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSCheckNestedCode
                                       | kSecCSStrictValidate | kSecCSRestrictSymlinks)
        guard SecStaticCodeCheckValidity(baru, ketat, syarat) == errSecSuccess else {
            throw Masalah(7005, "Pembaruan tidak ditandatangani oleh pembuat aplikasi ini, jadi tidak dipasang.")
        }

        // Rilis lama juga bertanda tangan sah, jadi versinya harus persis sama dengan yang ditawarkan.
        let info = try PropertyListSerialization.propertyList(
            from: Data(contentsOf: app.appending(path: "Contents/Info.plist")), format: nil) as? [String: Any]
        guard info?["CFBundleShortVersionString"] as? String == versi.description else {
            throw Masalah(7006, "Isi unduhan bukan versi \(versi).")
        }
        if let minimum = info?["LSMinimumSystemVersion"] as? String {
            let angka = minimum.split(separator: ".").compactMap { Int($0) }
            let butuh = OperatingSystemVersion(majorVersion: angka.first ?? 0, minorVersion: angka.count > 1 ? angka[1] : 0, patchVersion: angka.count > 2 ? angka[2] : 0)
            guard ProcessInfo.processInfo.isOperatingSystemAtLeast(butuh) else {
                throw Masalah(7007, "Versi \(versi) membutuhkan macOS \(minimum). Perbarui macOS dulu.")
            }
        }
    }

    /// Menukar dua app dalam satu langkah: tidak pernah ada saat app-nya hilang atau setengah jadi.
    static func tukar(_ satu: URL, _ dua: URL) throws {
        guard renamex_np(satu.path, dua.path, UInt32(RENAME_SWAP)) == 0 else {
            throw Masalah(7008, "Aplikasi tidak bisa diganti (errno \(errno)).")
        }
    }
}

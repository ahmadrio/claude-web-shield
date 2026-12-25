#!/usr/bin/env python3
"""kode-error · katalog nomor error untuk aplikasi dan website.

  kode_error.py init --awalan KOS --nama "Kost Malang" [--preset web|macos|mobile]
  kode_error.py tambah KUNCI --jenis 3 --pesan "..." --penyebab "..." --solusi "..." [--http 404]
  kode_error.py pensiunkan 3004 --alasan "digabung ke 3001"
  kode_error.py buat ts|php|go|swift PATH     daftarkan berkas konstanta yang dibuat dari katalog
  kode_error.py sinkron                       tulis ulang dokumentasi dan semua berkas konstanta
  kode_error.py cek                           periksa katalog, kode sumber, dan dokumentasi (exit 1 kalau ada masalah)
  kode_error.py cari 3004                     jelaskan satu kode

Opsi umum: --root FOLDER (default: folder saat ini). Katalog: errors.json di root proyek.
Hanya memakai pustaka bawaan Python 3.9+.
"""
import argparse
import json
import os
import re
import sys
from pathlib import Path

JENIS = {
    "1": ("Input", "Data yang diisi pengguna belum benar"),
    "2": ("Login dan izin", "Belum login, sesi habis, atau tidak berhak"),
    "3": ("Data", "Data tidak ada, bentrok, atau statusnya tidak sesuai"),
    "4": ("Layanan luar dan koneksi", "Internet, pembayaran, email, WhatsApp, atau API pihak lain"),
    "5": ("Server", "Gangguan di sisi server"),
    "6": ("Perangkat dan file", "Izin sistem, file, penyimpanan, atau perangkat keras"),
    "7": ("Pembaruan aplikasi", "Gagal memeriksa, mengunduh, atau memasang versi baru"),
    "9": ("Tak terduga", "Belum punya kode sendiri; cari lewat ID kejadian di log"),
}


def e(kunci, http, pesan, penyebab, solusi):
    d = {"kunci": kunci, "http": http, "pesan": pesan, "penyebab": penyebab, "solusi": solusi}
    return {k: v for k, v in d.items() if v is not None}


AKHIR = {
    "9000": e("TAK_TERDUGA", 500, "Terjadi kesalahan yang tidak terduga.",
              "Exception yang tidak ditangani. Detailnya ada di log dengan ID kejadian yang sama.",
              "Coba lagi. Kalau tetap muncul, kirim kode dan ID kejadian ke pengelola."),
}
KONEKSI = {
    "4002": e("KONEKSI_PUTUS", None, "Tidak bisa terhubung ke internet.",
              "Perangkat offline, DNS gagal, atau server tidak bisa dijangkau.",
              "Periksa koneksi internet, lalu coba lagi."),
}
WEB = {
    "1001": e("INPUT_TIDAK_VALID", 422, "Ada isian yang belum benar.",
              "Validasi server menolak satu atau beberapa field; daftar field ada di respons.",
              "Perbaiki isian yang ditandai, lalu kirim lagi."),
    "2001": e("LOGIN_SALAH", 401, "Email atau kata sandi salah.",
              "Akun tidak ada atau kata sandi tidak cocok. Sengaja satu kode, supaya email terdaftar tidak bisa ditebak.",
              "Periksa email dan kata sandi, atau pakai Lupa Kata Sandi."),
    "2002": e("SESI_HABIS", 401, "Sesi Anda sudah berakhir.",
              "Session/token kedaluwarsa atau dicabut.", "Masuk lagi untuk melanjutkan."),
    "2003": e("TIDAK_BERHAK", 403, "Anda tidak punya akses ke halaman ini.",
              "Role atau permission tidak cukup. Untuk data milik orang lain pakai 3001, supaya keberadaannya tidak bocor.",
              "Hubungi pengelola kalau Anda seharusnya punya akses."),
    "2004": e("TERLALU_SERING", 429, "Terlalu banyak percobaan.",
              "Batas permintaan (rate limit) terlampaui.", "Tunggu beberapa menit, lalu coba lagi."),
    "3001": e("DATA_TIDAK_DITEMUKAN", 404, "Data tidak ditemukan.",
              "ID salah, data sudah dihapus, atau bukan milik pengguna ini.",
              "Muat ulang halaman dan pilih data dari daftar."),
    "3002": e("DATA_BENTROK", 409, "Data sudah diubah oleh orang lain.",
              "Versi data di server lebih baru, atau nilai unik sudah dipakai.",
              "Muat ulang halaman, lalu ulangi perubahan Anda."),
    "4001": e("LAYANAN_LUAR_GAGAL", 502, "Layanan pendukung sedang bermasalah.",
              "API pihak ketiga (pembayaran, email, WhatsApp) gagal atau terlalu lama menjawab.",
              "Coba lagi beberapa menit lagi."),
    **KONEKSI,
    "5001": e("SERVER_SIBUK", 503, "Server sedang sibuk atau dalam perawatan.",
              "Mode maintenance, database tidak menjawab, atau antrean penuh.", "Coba lagi beberapa menit lagi."),
    **AKHIR,
}
PERANGKAT = {
    "6001": e("IZIN_DITOLAK", None, "Aplikasi belum diberi izin yang dibutuhkan.",
              "Izin sistem (kamera, mikrofon, rekam layar, aksesibilitas, file) ditolak atau dicabut.",
              "Buka pengaturan privasi perangkat, lalu izinkan aplikasi ini."),
    "6002": e("FILE_TIDAK_BISA_DIBUKA", None, "File tidak bisa dibuka.",
              "File dipindah, rusak, formatnya tidak didukung, atau tidak ada izin baca.",
              "Pastikan file masih ada dan formatnya didukung."),
    "6003": e("FILE_TIDAK_BISA_DISIMPAN", None, "File tidak bisa disimpan.",
              "Folder tujuan hanya bisa dibaca, hilang, atau tidak ada izin tulis.", "Pilih folder lain, lalu simpan lagi."),
    "6004": e("PENYIMPANAN_PENUH", None, "Ruang penyimpanan tidak cukup.",
              "Sisa ruang disk lebih kecil dari yang dibutuhkan.", "Kosongkan sebagian ruang penyimpanan, lalu coba lagi."),
}
MACOS = {
    **KONEKSI,
    **PERANGKAT,
    "7001": e("UPDATE_CEK_GAGAL", None, "Tidak bisa memeriksa pembaruan.",
              "Internet terputus, batas GitHub API tercapai, atau tag rilis bukan vX.Y.Z.", "Periksa koneksi internet, lalu coba lagi."),
    "7002": e("UPDATE_LOKASI_SALAH", None, "Aplikasi tidak bisa diperbarui dari lokasi ini.",
              "App dijalankan dari Downloads/DMG (App Translocation) atau foldernya tidak bisa ditulis.",
              "Pindahkan aplikasi ke folder Applications."),
    "7003": e("UPDATE_UNDUH_GAGAL", None, "Berkas pembaruan tidak bisa diunduh.",
              "Nama berkas di rilis tidak sesuai, atau repo rilisnya privat.", "Coba lagi nanti atau unduh dari halaman rilis."),
    "7004": e("UPDATE_BERKAS_RUSAK", None, "Unduhan pembaruan rusak atau tidak lengkap.",
              "Zip tidak berisi tepat satu .app, atau unduhan terpotong.", "Coba periksa pembaruan lagi."),
    "7005": e("UPDATE_TANDA_TANGAN_SALAH", None, "Pembaruan tidak ditandatangani oleh pembuat aplikasi ini.",
              "Sertifikat atau bundle ID berbeda dari app yang berjalan. Cek sertifikat rilis; kalau bukan Anda yang merilis, anggap akun GitHub disusupi.",
              "Jangan memasang manual. Hubungi pembuat aplikasi."),
    "7006": e("UPDATE_VERSI_TIDAK_COCOK", None, "Isi pembaruan tidak sesuai dengan versinya.",
              "CFBundleShortVersionString berbeda dari tag rilis.", "Tunggu rilis berikutnya."),
    "7007": e("UPDATE_MACOS_LAMA", None, "Versi baru membutuhkan macOS yang lebih baru.",
              "LSMinimumSystemVersion rilis lebih tinggi dari macOS pengguna.", "Perbarui macOS, lalu coba lagi."),
    "7008": e("UPDATE_PASANG_GAGAL", None, "Aplikasi tidak bisa diganti.",
              "macOS menolak menukar bundel app (izin folder atau App Management).", "Tutup aplikasi, lalu pasang versi baru dari halaman rilis."),
    **AKHIR,
}
PRESET = {"web": WEB, "macos": MACOS,
          "mobile": {**{k: WEB[k] for k in ("1001", "2001", "2002", "2003", "3001")}, **KONEKSI, **PERANGKAT, **AKHIR}}

LEWATI = {".git", "node_modules", "vendor", "dist", "build", ".next", ".nuxt", ".build", "DerivedData", "Pods", "target",
          "storage", "coverage", "out", ".gradle", ".idea", ".vscode"}
SUMBER = {".ts", ".tsx", ".js", ".jsx", ".mjs", ".cjs", ".vue", ".svelte", ".php", ".go", ".swift", ".kt", ".java", ".dart",
          ".rs", ".py", ".rb", ".cs", ".html"}


class Gagal(Exception):
    pass


def tanpa_ganda(pasangan):
    d = {}
    for k, v in pasangan:
        if k in d:
            raise Gagal(f'errors.json memuat "{k}" dua kali')
        d[k] = v
    return d


def baca(root):
    p = root / "errors.json"
    if not p.exists():
        raise Gagal(f"{p} belum ada. Buat dengan: init --awalan XXX --nama \"Nama Aplikasi\"")
    try:
        k = json.loads(p.read_text(encoding="utf-8"), object_pairs_hook=tanpa_ganda)
    except json.JSONDecodeError as x:
        raise Gagal(f"errors.json bukan JSON yang benar: {x}")
    if not isinstance(k.get("kode"), dict) or not re.fullmatch(r"[A-Z][A-Z0-9]{1,5}", str(k.get("awalan", ""))):
        raise Gagal('errors.json harus punya "awalan" (2-6 huruf besar) dan "kode"')
    k.setdefault("pensiun", {})
    k.setdefault("keluaran", {})
    return k


def simpan(root, k):
    k["kode"] = dict(sorted(k["kode"].items()))
    k["pensiun"] = dict(sorted(k["pensiun"].items()))
    (root / "errors.json").write_text(json.dumps(k, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def pesan_id(d):
    p = d["pesan"]
    return p.get("id") or next(iter(p.values())) if isinstance(p, dict) else p


# ---------- keluaran ----------
def md(s):
    return str(s).replace("|", "\\|").replace("\n", " ")


def dokumen(k):
    a = k["awalan"]
    b = [f"# Kode error {k.get('aplikasi') or a}", "",
         "<!-- Dibuat otomatis dari errors.json oleh plugin kode-error. Jangan diedit langsung. -->", "",
         f"Format: `{a}-NNNN`. Angka pertama menunjukkan jenis masalahnya. Cari kodenya dengan Ctrl/⌘+F.", ""]
    for j, (nama, arti) in JENIS.items():
        isi = {n: d for n, d in sorted(k["kode"].items()) if n[0] == j}
        if not isi:
            continue
        http = any("http" in d for d in isi.values())
        b += [f"## {j}xxx · {nama}", "", arti + ".", "",
              "| Kode | Pesan ke pengguna | Penyebab | Cara mengatasi |" + (" HTTP |" if http else ""),
              "| :- | :- | :- | :- |" + (" :- |" if http else "")]
        for n, d in isi.items():
            b.append(f"| **{a}-{n}**<br>`{d['kunci']}` | {md(pesan_id(d))} | {md(d['penyebab'])} | {md(d['solusi'])} |"
                     + (f" {d.get('http', '-')} |" if http else ""))
        b.append("")
    if k["pensiun"]:
        b += ["## Kode yang sudah tidak dipakai", "", "Nomornya tidak boleh dipakai ulang.", "", "| Kode | Keterangan |", "| :- | :- |"]
        b += [f"| {a}-{n} | {md(t)} |" for n, t in sorted(k["pensiun"].items())] + [""]
    return "\n".join(b)


def unta(kunci, awal_besar):
    s = "".join(w.capitalize() for w in kunci.split("_"))
    return s if awal_besar else s[0].lower() + s[1:]


def kutip(s):  # sah untuk TypeScript dan Go
    return json.dumps(s, ensure_ascii=False)


def kutip_php(s):
    return "'" + s.replace("\\", "\\\\").replace("'", "\\'") + "'"


def kutip_swift(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


KEPALA = "Dibuat otomatis dari errors.json (plugin kode-error). Jangan diedit langsung."


def konstanta(k, bahasa, path):
    # "penyebab" sengaja tidak ikut: catatan teknis tidak perlu sampai ke browser atau binary.
    a, isi = k["awalan"], sorted(k["kode"].items())
    if bahasa == "ts":
        b = [f"// {KEPALA}", "export const KODE_ERROR = {"]
        for n, d in isi:
            h = f' http: {d["http"]},' if "http" in d else ""
            b.append(f'  {d["kunci"]}: {{ kode: "{a}-{n}",{h} pesan: {kutip(pesan_id(d))}, solusi: {kutip(d["solusi"])} }},')
        b += ["} as const;", "", "export type KunciError = keyof typeof KODE_ERROR;"]
    elif bahasa == "php":
        ns = "\\".join(x[0].upper() + x[1:] for x in Path(path).parent.parts if x not in (".", ""))
        b = ["<?php", "", f"// {KEPALA}", ""] + ([f"namespace {ns};", ""] if ns else [])
        b += [f"enum {Path(path).stem}: string", "{"]
        b += [f"    case {unta(d['kunci'], True)} = '{a}-{n}';" for n, d in isi]
        for f, tipe, nilai in (("http", "int", lambda d: str(d.get("http", 500))), ("pesan", "string", lambda d: kutip_php(pesan_id(d))),
                               ("solusi", "string", lambda d: kutip_php(d["solusi"]))):
            b += ["", f"    public function {f}(): {tipe}", "    {", "        return match ($this) {"]
            b += [f"            self::{unta(d['kunci'], True)} => {nilai(d)}," for _, d in isi]
            b += ["        };", "    }"]
        b.append("}")
    elif bahasa == "go":
        paket = re.sub(r"[^a-z0-9]", "", Path(path).resolve().parent.name.lower()) or "kodeerror"
        b = [f"// Code generated from errors.json by kode-error. DO NOT EDIT.", "", f"package {paket}", "",
             "// KodeError adalah satu entri katalog error.", "type KodeError struct {", "\tKode   string", "\tHTTP   int",
             "\tPesan  string", "\tSolusi string", "}", "",
             "// Error memenuhi interface error.", "func (k KodeError) Error() string { return k.Pesan + \" (\" + k.Kode + \")\" }", "", "var ("]
        nama = [("Err" + unta(d["kunci"], True), n, d) for n, d in isi]
        lebar = max(len(x[0]) for x in nama)
        b += [f'\t{x.ljust(lebar)} = KodeError{{"{a}-{n}", {d.get("http", 500)}, {kutip(pesan_id(d))}, {kutip(d["solusi"])}}}' for x, n, d in nama]
        b.append(")")
    elif bahasa == "swift":
        b = [f"// {KEPALA}", "import Foundation", "", f"nonisolated enum {Path(path).stem}: Int, LocalizedError, CaseIterable, Sendable {{"]
        b += [f"    case {unta(d['kunci'], False)} = {n}" for n, d in isi]
        b += ["", f'    var kode: String {{ "{a}-\\(rawValue)" }}', '    var errorDescription: String? { "\\(pesan) (\\(kode))" }',
              "    var recoverySuggestion: String? { solusi }"]
        for f, nilai in (("pesan", pesan_id), ("solusi", lambda d: d["solusi"])):
            b += ["", f"    var {f}: String {{", "        switch self {"]
            b += [f"        case .{unta(d['kunci'], False)}: {kutip_swift(nilai(d))}" for _, d in isi]
            b += ["        }", "    }"]
        b.append("}")
    else:
        raise Gagal(f"bahasa tidak didukung: {bahasa} (ts, php, go, swift)")
    return "\n".join(b) + "\n"


def berkas_dok(k):
    return k.get("dokumentasi", "docs/KODE-ERROR.md")


def hasil(root, k):
    yield root / berkas_dok(k), dokumen(k)
    for path, bahasa in k["keluaran"].items():
        yield root / path, konstanta(k, bahasa, path)


def sinkron(root, k):
    for p, isi in hasil(root, k):
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(isi, encoding="utf-8")
        print(f"Ditulis: {p.relative_to(root)}")


# ---------- pemeriksaan ----------
TEKNIS = re.compile(r"\b(SQL|SQLSTATE|exception|stack ?trace|undefined|null|NaN|errno|localhost|127\.0\.0\.1)\b|/(var|home|Users)/", re.I)


def periksa(root, k):
    salah, catatan = [], []
    a = k["awalan"]
    kunci = {}
    for n, d in k["kode"].items():
        if not re.fullmatch(r"[1-79]\d{3}", n):
            salah.append(f"{a}-{n}: harus 4 angka dan diawali {', '.join(JENIS)}")
        kosong = [f for f in ("kunci", "pesan", "penyebab", "solusi") if not d.get(f)]
        if kosong:
            salah.append(f"{a}-{n}: belum ada {', '.join(kosong)}")
            continue
        if not re.fullmatch(r"[A-Z][A-Z0-9]*(_[A-Z0-9]+)*", d["kunci"]):
            salah.append(f"{a}-{n}: kunci \"{d['kunci']}\" harus HURUF_BESAR")
        if d["kunci"] in kunci:
            salah.append(f"{a}-{n}: kunci {d['kunci']} sudah dipakai {a}-{kunci[d['kunci']]}")
        kunci[d["kunci"]] = n
        if n in k["pensiun"]:
            salah.append(f"{a}-{n}: nomor ini sudah pensiun, pakai nomor baru")
        if "http" in d and not (isinstance(d["http"], int) and 400 <= d["http"] <= 599):
            salah.append(f"{a}-{n}: http harus 400-599")
        if TEKNIS.search(pesan_id(d)):
            catatan.append(f"{a}-{n}: pesan ke pengguna memuat istilah teknis: \"{pesan_id(d)}\"")
    if "9000" not in k["kode"]:
        salah.append(f"{a}-9000 (tak terduga) wajib ada sebagai penampung")
    if salah:
        return salah, catatan

    buatan = {p.resolve() for p, _ in hasil(root, k)}
    pola, terpakai = re.compile(rf"\b{a}-(\d{{4}})\b"), set()
    nama = {n: re.compile(rf"\b({d['kunci']}|(Err)?{unta(d['kunci'], True)}|{unta(d['kunci'], False)})\b") for n, d in k["kode"].items()}
    for d, sub, files in os.walk(root):
        sub[:] = [s for s in sub if s not in LEWATI and not s.endswith(".app")]
        for f in files:
            p = Path(d) / f
            if p.suffix not in SUMBER or p.resolve() in buatan or p.stat().st_size > 1_000_000:
                continue
            teks = p.read_text(encoding="utf-8", errors="ignore")
            for m in pola.finditer(teks):
                n = m.group(1)
                terpakai.add(n)
                if n not in k["kode"]:
                    baris = teks.count("\n", 0, m.start()) + 1
                    sebab = "sudah pensiun" if n in k["pensiun"] else "tidak ada di errors.json"
                    salah.append(f"{p.relative_to(root)}:{baris}: {a}-{n} {sebab}")
            terpakai.update(n for n, r in nama.items() if n not in terpakai and r.search(teks))
    for p, isi in hasil(root, k):
        if not p.exists() or p.read_text(encoding="utf-8") != isi:
            salah.append(f"{p.relative_to(root)} belum sesuai errors.json. Jalankan: sinkron")
    sisa = [f"{a}-{n}" for n in sorted(k["kode"]) if n not in terpakai]
    if sisa:
        catatan.append(f"Belum dipakai di kode sumber: {', '.join(sisa)}")
    return salah, catatan


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", default=".")
    s = ap.add_subparsers(dest="cmd", required=True)
    p = s.add_parser("init")
    p.add_argument("--awalan", required=True)
    p.add_argument("--nama", default="")
    p.add_argument("--preset", choices=PRESET, default="web")
    p = s.add_parser("tambah")
    p.add_argument("kunci")
    p.add_argument("--jenis", required=True, choices=JENIS)
    for f in ("pesan", "penyebab", "solusi"):
        p.add_argument(f"--{f}", required=True)
    p.add_argument("--http", type=int)
    p = s.add_parser("pensiunkan")
    p.add_argument("nomor")
    p.add_argument("--alasan", required=True)
    p = s.add_parser("buat")
    p.add_argument("bahasa", choices=["ts", "php", "go", "swift"])
    p.add_argument("path")
    p = s.add_parser("cari")
    p.add_argument("nomor")
    s.add_parser("sinkron")
    s.add_parser("cek")
    o = ap.parse_args()
    root = Path(o.root).resolve()

    if o.cmd == "init":
        if (root / "errors.json").exists():
            raise Gagal("errors.json sudah ada. Pakai: tambah")
        if not re.fullmatch(r"[A-Z][A-Z0-9]{1,5}", o.awalan):
            raise Gagal("awalan harus 2-6 huruf besar/angka, misalnya KOS")
        simpan(root, {"aplikasi": o.nama, "awalan": o.awalan, "kode": dict(PRESET[o.preset]), "pensiun": {}, "keluaran": {}})
        print("Ditulis: errors.json")
        sinkron(root, baca(root))
        return 0
    k = baca(root)
    if o.cmd == "tambah":
        if any(d.get("kunci") == o.kunci for d in k["kode"].values()):
            raise Gagal(f"kunci {o.kunci} sudah ada")
        dipakai = {int(n) for n in [*k["kode"], *k["pensiun"]] if n[0] == o.jenis}
        n = next((str(i) for i in range(int(o.jenis) * 1000 + 1, int(o.jenis) * 1000 + 1000) if i not in dipakai), None)
        if n is None:
            raise Gagal(f"nomor {o.jenis}xxx sudah habis")
        k["kode"][n] = e(o.kunci, o.http, o.pesan, o.penyebab, o.solusi)
        simpan(root, k)
        print(f"{k['awalan']}-{n} {o.kunci}")
        sinkron(root, k)
    elif o.cmd == "pensiunkan":
        n = o.nomor.rpartition("-")[2]
        if n not in k["kode"] or n == "9000":
            raise Gagal(f"{n} tidak ada di katalog atau tidak boleh dipensiunkan")
        k["pensiun"][n] = f"{k['kode'].pop(n)['kunci']}: {o.alasan}"
        simpan(root, k)
        sinkron(root, k)
    elif o.cmd == "buat":
        if Path(o.path).is_absolute() or ".." in Path(o.path).parts:
            raise Gagal("path harus relatif terhadap root proyek")
        k["keluaran"][o.path] = o.bahasa
        konstanta(k, o.bahasa, o.path)
        simpan(root, k)
        sinkron(root, k)
    elif o.cmd == "sinkron":
        simpan(root, k)
        sinkron(root, k)
    elif o.cmd == "cari":
        n = o.nomor.rpartition("-")[2]
        if n in k["pensiun"]:
            print(f"{k['awalan']}-{n} sudah tidak dipakai. {k['pensiun'][n]}")
        elif n in k["kode"]:
            d = k["kode"][n]
            print(f"{k['awalan']}-{n} {d['kunci']}\nPesan   : {pesan_id(d)}\nPenyebab: {d['penyebab']}\nSolusi  : {d['solusi']}")
        else:
            raise Gagal(f"{o.nomor} tidak ada di katalog")
    else:
        salah, catatan = periksa(root, k)
        for x in salah:
            print(f"SALAH    {x}")
        for x in catatan:
            print(f"CATATAN  {x}")
        print(f"{len(k['kode'])} kode, {len(salah)} salah, {len(catatan)} catatan.")
        return 1 if salah else 0
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Gagal as x:
        print(f"GAGAL: {x}", file=sys.stderr)
        sys.exit(2)

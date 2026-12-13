// e2e-ego · harness skenario E2E untuk ego-browser (ego lite)
//
// Dimuat oleh run-e2e.sh di dalam satu round `ego-browser nodejs`:
//   const h = await import("file:///.../ego-e2e.mjs");
//   await h.runScenario({ scenarioPath, configPath, reportPath, shotDir, overrides });
//
// Runtime ego menaruh createTaskSpace, profiles, dll. di globalThis. Harness ini hanya
// memakai API resmi ego-browser (TaskSpace/Page), bukan Playwright.
//
// Catatan runtime ego-browser:
// - Script round tidak membaca environment variable shell, jadi data rahasia dibaca dari file
//   (envFile di config.json) dengan path absolut.
// - Kalau round melempar error, output console dibuang; karena itu hasil selalu ditulis ke file
//   laporan sebelum error dilempar.

const DEFAULTS = {
  baseUrl: "",
  profile: "",
  expectTimeout: 10000,
  stepTimeout: 30000,
  scenarioTimeout: 180000,
  screenshotOnFail: true,
  keepOnFail: false,
};

class AssertionError extends Error {
  constructor(message) {
    super(message);
    this.name = "AssertionError";
  }
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function withTimeout(promise, ms, label) {
  let timer;
  const t = new Promise((_, reject) => {
    timer = setTimeout(() => reject(new Error(`Waktu habis (${ms} ms): ${label}`)), ms);
  });
  return Promise.race([promise, t]).finally(() => clearTimeout(timer));
}

async function poll(check, { timeout, interval = 200, message }) {
  const end = Date.now() + timeout;
  let last;
  for (;;) {
    try {
      last = await check();
      if (last && last.ok) return last;
    } catch (e) {
      last = { ok: false, detail: e?.message || String(e) };
    }
    if (Date.now() >= end) {
      throw new AssertionError(message(last?.detail));
    }
    await sleep(interval);
  }
}

function matches(value, pattern) {
  if (pattern instanceof RegExp) return pattern.test(value);
  return String(value).includes(String(pattern));
}

function short(v, n = 120) {
  const s = typeof v === "string" ? v : JSON.stringify(v);
  return s && s.length > n ? s.slice(0, n) + "…" : s;
}

export function makeExpect(defaultTimeout) {
  const to = (o) => (o && o.timeout) || defaultTimeout;
  return {
    /** URL halaman memuat teks atau cocok dengan RegExp. */
    async url(page, pattern, opts) {
      await poll(async () => {
        const u = await page.url();
        return { ok: matches(u, pattern), detail: u };
      }, { timeout: to(opts), message: (d) => `URL tidak cocok ${pattern}. URL sekarang: ${d}` });
    },
    /** Judul tab memuat teks atau cocok dengan RegExp. */
    async title(page, pattern, opts) {
      await poll(async () => {
        const t = await page.title();
        return { ok: matches(t, pattern), detail: t };
      }, { timeout: to(opts), message: (d) => `Judul tidak cocok ${pattern}. Judul sekarang: ${d}` });
    },
    /** Elemen terlihat (selector ego: CSS, text=, loc=role:, xpath=). */
    async visible(page, selector, opts) {
      try {
        await page.waitForSelector(selector, { state: "visible", timeout: to(opts) });
      } catch (e) {
        throw new AssertionError(`Elemen tidak terlihat: ${selector} (${short(e?.message)})`);
      }
    },
    /** Elemen hilang / tidak terlihat. */
    async hidden(page, selector, opts) {
      try {
        await page.waitForSelector(selector, { state: "hidden", timeout: to(opts) });
      } catch (e) {
        throw new AssertionError(`Elemen masih terlihat: ${selector} (${short(e?.message)})`);
      }
    },
    /** Teks muncul di halaman (innerText body). */
    async text(page, pattern, opts) {
      await poll(async () => {
        const body = await page.evaluate(() => document.body ? document.body.innerText : "");
        return { ok: matches(body, pattern), detail: body };
      }, { timeout: to(opts), message: (d) => `Teks tidak ditemukan: ${pattern}. Awal halaman: ${short((d || "").replace(/\s+/g, " "))}` });
    },
    /** Teks TIDAK ada di halaman (dicek sekali, setelah halaman stabil). */
    async noText(page, pattern) {
      const body = await page.evaluate(() => document.body ? document.body.innerText : "");
      if (matches(body, pattern)) throw new AssertionError(`Teks seharusnya tidak ada: ${pattern}`);
    },
    /** Jumlah elemen yang cocok dengan selector CSS. */
    async count(page, css, expected, opts) {
      await poll(async () => {
        const n = await page.evaluate((s) => document.querySelectorAll(s).length, css);
        return { ok: n === expected, detail: n };
      }, { timeout: to(opts), message: (d) => `Jumlah ${css} = ${d}, seharusnya ${expected}` });
    },
    /** Nilai input (selector CSS). */
    async value(page, css, expected, opts) {
      await poll(async () => {
        const v = await page.evaluate((s) => { const el = document.querySelector(s); return el ? el.value : null; }, css);
        return { ok: v !== null && matches(v, expected), detail: v };
      }, { timeout: to(opts), message: (d) => `Nilai ${css} = ${short(d)}, seharusnya ${expected}` });
    },
    /** Status HTTP dari path/URL, memakai cookie halaman (cek API & akses tanpa izin). */
    async status(page, path, expected, init = {}) {
      const res = await page.fetch(path, { timeout: 10000, ...init });
      const ok = Array.isArray(expected) ? expected.includes(res.status) : res.status === expected;
      if (!ok) throw new AssertionError(`Status ${path} = ${res.status}, seharusnya ${expected}`);
      return res;
    },
    ok(condition, message = "Kondisi tidak terpenuhi") {
      if (!condition) throw new AssertionError(message);
    },
    equal(actual, expected, message) {
      if (actual !== expected) {
        throw new AssertionError(message || `Nilai ${short(actual)} tidak sama dengan ${short(expected)}`);
      }
    },
  };
}

function slug(s) {
  return String(s).toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "").slice(0, 50) || "x";
}

async function readEnvFile(fs, path) {
  const out = {};
  let text;
  try {
    text = await fs.readFile(path, "utf8");
  } catch {
    return out;
  }
  for (const line of text.split(/\r?\n/)) {
    const m = line.match(/^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\s*$/);
    if (!m) continue;
    let v = m[2];
    if ((v.startsWith('"') && v.endsWith('"')) || (v.startsWith("'") && v.endsWith("'"))) v = v.slice(1, -1);
    out[m[1]] = v;
  }
  return out;
}

function joinUrl(base, path) {
  if (!base || /^https?:\/\//.test(path)) return path;
  return base.replace(/\/+$/, "") + "/" + String(path).replace(/^\/+/, "");
}

export async function runScenario({ scenarioPath, configPath, reportPath, shotDir, overrides = {} }) {
  const fs = await import("node:fs/promises");
  const pathMod = await import("node:path");
  const { pathToFileURL } = await import("node:url");
  const g = globalThis;

  const started = Date.now();
  const report = {
    file: scenarioPath,
    name: pathMod.basename(scenarioPath),
    status: "passed",
    steps: [],
    error: null,
    screenshot: null,
    ms: 0,
  };

  let config = { ...DEFAULTS };
  let task = null;
  let page = null;

  const save = async () => {
    report.ms = Date.now() - started;
    await fs.mkdir(pathMod.dirname(reportPath), { recursive: true });
    await fs.writeFile(reportPath, JSON.stringify(report, null, 2));
    const failed = report.steps.find((s) => s.status === "failed");
    const line = report.status !== "failed"
      ? `${report.status.toUpperCase()}\t${report.name}\t${report.ms}`
      : `FAILED\t${report.name}\t${report.ms}\t${failed ? failed.name : "-"}\t${(report.error || "").replace(/\s+/g, " ").slice(0, 300)}`;
    await fs.writeFile(reportPath.replace(/\.json$/, ".txt"), line + "\n");
  };

  try {
    if (configPath) {
      try {
        config = { ...config, ...JSON.parse(await fs.readFile(configPath, "utf8")) };
      } catch (e) {
        if (e.code !== "ENOENT") throw new Error(`config.json tidak valid: ${e.message}`);
      }
    }
    config = { ...config, ...Object.fromEntries(Object.entries(overrides).filter(([, v]) => v !== "" && v !== undefined)) };
    const configDir = configPath ? pathMod.dirname(configPath) : pathMod.dirname(scenarioPath);
    const env = config.envFile ? await readEnvFile(fs, pathMod.resolve(configDir, config.envFile)) : {};

    let mod;
    try {
      mod = await import(pathToFileURL(scenarioPath).href + "?t=" + started);
    } catch (e) {
      throw new Error(`Gagal memuat ${pathMod.basename(scenarioPath)}: ${e?.message || e}`);
    }
    const scenario = mod.default;
    if (!scenario || typeof scenario.run !== "function") {
      throw new Error("Skenario wajib `export default { name, run }`");
    }
    report.name = scenario.name || report.name;
    if (scenario.skip) {
      report.status = "skipped";
      await save();
      return report;
    }

    if (typeof g.createTaskSpace !== "function") {
      throw new Error("Runtime ego-browser tidak ditemukan. Jalankan lewat `ego-browser nodejs` (run-e2e.sh).");
    }
    let profileId;
    if (config.profile) {
      const list = await g.profiles();
      const p = list.find((x) => x.id === config.profile || x.name === config.profile);
      if (!p) throw new Error(`Profil ego "${config.profile}" tidak ada. Profil tersedia: ${list.map((x) => x.name).join(", ")}`);
      profileId = p.id;
    }
    task = await g.createTaskSpace(`e2e ${report.name} ${started}`, profileId ? { profileId } : undefined);
    page = task.page("p1");

    // expect menunggu lebih singkat dari batas langkah, agar pesan gagalnya yang informatif muncul.
    const expect = makeExpect(Math.min(config.expectTimeout, Math.max(1000, config.stepTimeout - 1000)));
    let stepNo = 0;
    const step = async (name, fn) => {
      stepNo += 1;
      const s = { no: stepNo, name, status: "passed", ms: 0 };
      const t0 = Date.now();
      report.steps.push(s);
      try {
        await withTimeout(Promise.resolve().then(fn), config.stepTimeout, name);
        s.ms = Date.now() - t0;
      } catch (e) {
        s.ms = Date.now() - t0;
        s.status = "failed";
        s.error = e?.message || String(e);
        e.__stepFailed = true;
        throw e;
      }
    };

    const ctx = {
      page,
      task,
      step,
      expect,
      env,
      data: config.data || {},
      baseUrl: config.baseUrl,
      url: (p) => joinUrl(config.baseUrl, p),
      goto: (p) => page.goto(joinUrl(config.baseUrl, p)),
      log: (...a) => { (report.logs ||= []).push(a.map((x) => (typeof x === "string" ? x : JSON.stringify(x))).join(" ")); },
    };

    await withTimeout(Promise.resolve().then(() => scenario.run(ctx)), config.scenarioTimeout, `skenario ${report.name}`);
  } catch (e) {
    report.status = "failed";
    report.error = e?.message || String(e);
    if (page && config.screenshotOnFail && shotDir) {
      try {
        await fs.mkdir(shotDir, { recursive: true });
        const failed = report.steps.find((s) => s.status === "failed");
        const file = pathMod.join(shotDir, `${slug(report.name)}--${slug(failed ? failed.name : "gagal")}.png`);
        report.screenshot = await page.screenshot({ path: file });
      } catch (shotErr) {
        report.screenshotError = shotErr?.message || String(shotErr);
      }
    }
  } finally {
    if (task) {
      try {
        const keep = report.status === "failed" && config.keepOnFail ? ["p1"] : [];
        await task.finish({ keep });
      } catch (finishErr) {
        report.finishError = finishErr?.message || String(finishErr);
      }
    }
    await save();
  }

  if (report.status === "failed") {
    // Lempar agar exit code round menjadi gagal; detail lengkap sudah ada di file laporan.
    throw new Error(`E2E gagal: ${report.name}: ${report.error}`);
  }
  console.log(`E2E lulus: ${report.name} (${report.ms} ms)`);
  return report;
}

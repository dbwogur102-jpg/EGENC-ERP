// EG ERP desktop shell
// - Opens the ERP screen in its own window.
// - On every start: checks GitHub Releases for a newer program version and installs it silently (auto patch),
//   then loads the newest ERP screen (index.html) from GitHub / Supabase / local cache / bundled copy.
const { app, BrowserWindow, Menu, shell, dialog } = require("electron");
const path = require("path");
const fs = require("fs");

const GH_OWNER = "dbwogur102-jpg";
const GH_REPO = "EGENC-ERP";
const GH_RAW_HTML = `https://raw.githubusercontent.com/${GH_OWNER}/${GH_REPO}/main/app/index.html`;
const SB_URL = "https://vwxkqvamtdftxhebsxqg.supabase.co";
const SB_KEY = "sb_publishable_xXUm3k_mxtQ_b2mHvXqHqA_nX61OWwd";
const BUNDLED_DIR = path.join(__dirname, "app");

const verOf = (html) => { const m = /APP_VERSION="([^"]+)"/.exec(html || ""); return m ? m[1] : "0"; };
const newer = (a, b) => String(a).localeCompare(String(b), undefined, { numeric: true }) > 0;
const validHtml = (h) => typeof h === "string" && h.includes("ERP.ready") && h.includes("APP_VERSION");

function copyDir(src, dst) {
  fs.mkdirSync(dst, { recursive: true });
  for (const f of fs.readdirSync(src)) {
    const s = path.join(src, f), d = path.join(dst, f);
    if (fs.statSync(s).isDirectory()) copyDir(s, d); else fs.copyFileSync(s, d);
  }
}

/* ---------- splash ("업데이트 확인 중") ---------- */
let splash = null;
let starting = true;
function showSplash() {
  splash = new BrowserWindow({
    width: 440, height: 250, frame: false, resizable: false, center: true, show: false,
    backgroundColor: "#ffffff", icon: path.join(__dirname, "build", "icon.png"),
    webPreferences: { contextIsolation: true, sandbox: true },
  });
  const html = `<!DOCTYPE html><html><head><meta charset="utf-8"><style>
    body{margin:0;font-family:"Malgun Gothic",sans-serif;display:flex;flex-direction:column;align-items:center;justify-content:center;height:100vh;gap:14px;color:#1f2329;border:1px solid #d9dee6;box-sizing:border-box}
    b{font-size:22px;color:#13387a}#s{font-size:14px;color:#555}#v{font-size:11px;color:#999}
    .bar{width:260px;height:4px;background:#e8ecf3;border-radius:2px;overflow:hidden}.bar i{display:block;height:100%;width:30%;background:#2f62d0;animation:m 1.2s infinite ease-in-out}
    @keyframes m{0%{margin-left:-30%}100%{margin-left:100%}}</style></head>
    <body><b>EG ERP</b><div class="bar"><i></i></div><div id="s">업데이트 확인 중…</div><div id="v">현재 버전 ${app.getVersion()}</div></body></html>`;
  splash.loadURL("data:text/html;charset=utf-8," + encodeURIComponent(html));
  splash.once("ready-to-show", () => splash && splash.show());
}
function setStatus(t) {
  if (splash && !splash.isDestroyed()) splash.webContents.executeJavaScript(`document.getElementById("s").textContent=${JSON.stringify(t)}`).catch(() => {});
}

/* ---------- program (shell) update from GitHub Releases ---------- */
function checkShellUpdate() {
  return new Promise((resolve) => {
    if (!app.isPackaged) return resolve("dev");
    let autoUpdater;
    try { ({ autoUpdater } = require("electron-updater")); } catch (e) { return resolve("no-updater"); }
    let done = false;
    const finish = (v) => { if (!done) { done = true; clearTimeout(t1); clearTimeout(t2); resolve(v); } };
    const t1 = setTimeout(() => finish("timeout"), 12000);       // no answer from GitHub -> just start
    let t2 = null;
    autoUpdater.setFeedURL({ provider: "github", owner: GH_OWNER, repo: GH_REPO });
    autoUpdater.autoDownload = true;
    autoUpdater.autoInstallOnAppQuit = false;
    autoUpdater.allowDowngrade = false;
    autoUpdater.on("update-not-available", () => finish("none"));
    autoUpdater.on("error", () => finish("error"));
    autoUpdater.on("update-available", (info) => {
      clearTimeout(t1);
      t2 = setTimeout(() => finish("slow-download"), 15 * 60 * 1000);
      setStatus(`새 버전 ${info.version} 받는 중…`);
    });
    autoUpdater.on("download-progress", (p) => setStatus(`새 버전 받는 중… ${Math.round(p.percent || 0)}%`));
    autoUpdater.on("update-downloaded", () => {
      setStatus("설치 중… 잠시 후 자동으로 다시 열립니다");
      done = true; clearTimeout(t1); clearTimeout(t2);
      setTimeout(() => autoUpdater.quitAndInstall(true, true), 900);
      resolve("installing");
    });
    if (splash) splash.on("closed", () => finish("skipped"));
    autoUpdater.checkForUpdates().catch(() => finish("error"));
  });
}

/* ---------- screen (index.html) update ---------- */
async function fetchText(url, headers) {
  const r = await fetch(url, { headers, signal: AbortSignal.timeout(8000), cache: "no-store" });
  if (!r.ok) throw new Error("HTTP " + r.status);
  return r.text();
}
async function pickPage() {
  const cacheDir = path.join(app.getPath("userData"), "app-cache");
  const cacheHtml = path.join(cacheDir, "index.html");
  const bundledHtml = path.join(BUNDLED_DIR, "index.html");
  try { copyDir(path.join(BUNDLED_DIR, "vendor"), path.join(cacheDir, "vendor")); } catch (e) {}
  let best = { file: bundledHtml, ver: verOf(fs.readFileSync(bundledHtml, "utf8")) };
  if (fs.existsSync(cacheHtml)) {
    const v = verOf(fs.readFileSync(cacheHtml, "utf8"));
    if (newer(v, best.ver)) best = { file: cacheHtml, ver: v };
  }
  const candidates = await Promise.allSettled([
    fetchText(GH_RAW_HTML + "?t=" + Date.now()),
    fetchText(`${SB_URL}/rest/v1/erp_app?select=html&order=id.desc&limit=1`, { apikey: SB_KEY })
      .then((t) => { const rows = JSON.parse(t); return rows && rows[0] ? rows[0].html : ""; }),
  ]);
  for (const c of candidates) {
    if (c.status !== "fulfilled" || !validHtml(c.value)) continue;
    const v = verOf(c.value);
    if (newer(v, best.ver)) {
      fs.mkdirSync(cacheDir, { recursive: true });
      fs.writeFileSync(cacheHtml, c.value, "utf8");
      best = { file: cacheHtml, ver: v };
    }
  }
  return best;
}

/* ---------- main window ---------- */
async function createMainWindow() {
  const win = new BrowserWindow({
    width: 1400, height: 900, minWidth: 960, minHeight: 620,
    title: "EG ERP", backgroundColor: "#ffffff", show: false,
    icon: path.join(__dirname, "build", "icon.png"),
    webPreferences: { contextIsolation: true, nodeIntegration: false, sandbox: true },
  });
  Menu.setApplicationMenu(null);
  win.webContents.setWindowOpenHandler(({ url }) => {
    if (/^https:\/\//.test(url)) shell.openExternal(url);
    return { action: "deny" };
  });
  // The screen can tell which shell it runs in (live screen update needs 1.0.5+).
  win.webContents.setUserAgent(win.webContents.getUserAgent() + " EGERPShell/" + app.getVersion());
  // Fetch the newest screen again and show it without restarting the program.
  let reloading = false;
  const reloadLatest = async (hash) => {
    if (reloading) return;
    reloading = true;
    try {
      const page = await pickPage();
      // A changing query makes this a real navigation even when the file path and #page are unchanged
      // (otherwise Chromium treats it as a same-document jump and keeps the old screen).
      const opts = { query: { r: String(Date.now()) } };
      if (hash) opts.hash = hash;
      await win.loadFile(page.file, opts);
    } catch (e) {
      try { win.reload(); } catch (e2) {}
    }
    reloading = false;
  };
  win.webContents.on("will-navigate", (e, url) => {
    // The screen asks for a live update by navigating to file:///erp-update#<current page>
    let u = null;
    try { u = new URL(url); } catch (err) {}
    if (u && u.protocol === "file:" && /\/erp-update$/.test(u.pathname)) {
      e.preventDefault();
      reloadLatest(decodeURIComponent((u.hash || "").replace(/^#/, "")));
      return;
    }
    if (!url.startsWith("file://")) { e.preventDefault(); if (/^https:\/\//.test(url)) shell.openExternal(url); }
  });
  win.webContents.session.on("will-download", (e, item) => {
    item.setSaveDialogOptions({ title: "파일 저장", defaultPath: path.join(app.getPath("downloads"), item.getFilename()) });
  });
  win.webContents.on("before-input-event", (e, input) => {
    if (input.type === "keyDown" && (input.key === "F5" || (input.control && input.key.toLowerCase() === "r"))) {
      e.preventDefault();
      let hash = "";
      try { hash = decodeURIComponent(new URL(win.webContents.getURL()).hash.replace(/^#/, "")); } catch (err) {}
      reloadLatest(hash);
    }
  });
  win.once("ready-to-show", () => { win.show(); if (splash && !splash.isDestroyed()) splash.destroy(); splash = null; });
  setStatus("화면 불러오는 중…");
  const page = await pickPage();
  await win.loadFile(page.file);
}

async function start() {
  showSplash();
  const r = await checkShellUpdate();
  if (r === "installing") return; // installer will relaunch the app
  await createMainWindow();
  starting = false;
}

if (!app.requestSingleInstanceLock()) { app.quit(); }
else {
  app.on("second-instance", () => { const w = BrowserWindow.getAllWindows()[0]; if (w) { if (w.isMinimized()) w.restore(); w.focus(); } });
  app.whenReady().then(start).catch((e) => { dialog.showErrorBox("EG ERP", "프로그램을 시작하지 못했습니다.\n" + (e && e.message)); app.quit(); });
  app.on("window-all-closed", () => { if (!starting) app.quit(); });
}

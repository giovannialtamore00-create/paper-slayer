// Leaving the browser tab must not kick a player out. Two muted headless Edge windows play online (real room
// server); then one window is really hidden (minimized). Serves build/web itself.
// Usage: node tools/away_check.mjs [port] [awaySeconds] [old|once]     old = keep-alive off (shows the original bug), once = only the host leaves
import { spawn } from "node:child_process";
import { createServer } from "node:http";
import { mkdtempSync, readFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, extname } from "node:path";

const EDGE = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const WEB = Number(process.argv[2] || 5346), AWAY = Number(process.argv[3] || 20), MODE = process.argv[4] || "", OLD = MODE === "old";
const PORT = WEB + 4000;
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm" };
const root = new URL("../build/web/", import.meta.url);
createServer((q, s) => {
  try { const p = q.url.split("?")[0].slice(1); const b = readFileSync(new URL(p, root));
    s.writeHead(200, { "content-type": TYPES[extname(p)] || "application/octet-stream" }); s.end(b);
  } catch { s.writeHead(404); s.end(); }
}).listen(WEB, "127.0.0.1");
const letters = "ABCDEFGHJKLMNPQRSTUVWXYZ";
const code = "AW" + letters[Math.floor(Math.random() * 24)] + letters[Math.floor(Math.random() * 24)];
const sleep = ms => new Promise(r => setTimeout(r, ms));
const edge = spawn(EDGE, ["--headless=new", `--remote-debugging-port=${PORT}`, "--mute-audio",
  `--user-data-dir=${mkdtempSync(join(tmpdir(), "awayedge-"))}`, "--window-size=960,540", "about:blank"], { stdio: "ignore" });
let failed = 0;
const check = (ok, text) => { console.log(ok ? "ok  " : "FAIL", text); if (!ok) failed++; return ok; };

async function connect(url) {
  let id = 0; const pending = new Map();
  const ws = new WebSocket(url);
  await new Promise(r => ws.onopen = r);
  ws.onmessage = m => { const d = JSON.parse(m.data); if (pending.has(d.id)) { pending.get(d.id)(d); pending.delete(d.id); } };
  return (method, params = {}) => new Promise(res => { const i = ++id; pending.set(i, res); ws.send(JSON.stringify({ id: i, method, params })); });
}
async function newWindow(query) {
  const b = await connect((await (await fetch(`http://127.0.0.1:${PORT}/json/version`)).json()).webSocketDebuggerUrl);
  const { result: { targetId } } = await b("Target.createTarget", { url: `http://127.0.0.1:${WEB}/index.html?${query}`, newWindow: true });
  const t = (await (await fetch(`http://127.0.0.1:${PORT}/json`)).json()).find(x => x.id === targetId);
  const cdp = await connect(t.webSocketDebuggerUrl);
  const { result: { windowId } } = await b("Browser.getWindowForTarget", { targetId });
  const ev = async e => (await cdp("Runtime.evaluate", { expression: e, returnByValue: true })).result?.result?.value;
  return { cdp, ev, st: async () => JSON.parse(await ev("window.psState || 'null'")),
    size: s => b("Browser.setWindowBounds", { windowId, bounds: { windowState: s } }) };
}
let players = [];
async function until(cond, label, cap = 25) {
  for (let i = 0; i < cap * 4; i++) { if (await cond()) return check(true, label); await sleep(250); }
  for (const p of players) console.log("    ", JSON.stringify(await p.st()));
  return check(false, label);
}
async function hide(p, name) {
  await p.size("minimized"); await sleep(500);
  check(await p.ev("document.visibilityState") === "hidden", `${name}: page really hidden`);
  if (OLD) await p.ev("psKeepAlive(false)");
}

try {
  for (let i = 0; i < 40; i++) { await sleep(250); try { await fetch(`http://127.0.0.1:${PORT}/json`); break; } catch {} }
  const host = await newWindow(`host=fighter&code=${code}`);
  players = [host];
  await until(async () => (await host.st())?.lobby === 2, "host: room open");
  if (!OLD) await hide(host, "host in the lobby");         // e.g. off to send the code to a friend
  const guest = await newWindow(`join=${code}`);
  players = [host, guest];
  if (!await until(async () => (await host.st())?.partner && (await guest.st())?.partner, "guest joined" + (OLD ? "" : " while the host was away"))) throw 0;
  await host.size("normal");
  await host.ev("psStart()");
  if (!await until(async () => (await host.st())?.tick > 60 && (await guest.st())?.tick > 60, "match running")) throw 0;
  for (const [away, here, name] of [[host, guest, "host"], [guest, host, "guest"]]) {
    if (away === host) await away.cdp("Input.dispatchKeyEvent", { type: "keyDown", key: "d", code: "KeyD", windowsVirtualKeyCode: 68 });
    const x0 = (await away.st()).fx; await sleep(500);
    if (away === host) check((await away.st()).fx > x0 + 20, "fighter walking with D held");
    await hide(away, name + " mid-match");
    if (away === host && !OLD) { await sleep(500); const x1 = (await here.st()).fx; await sleep(1000);
      check(Math.abs((await here.st()).fx - x1) < 1, "left with D held: she stops walking"); }
    const a = await here.st(); const t0 = Date.now(); let left = false;
    while (Date.now() - t0 < AWAY * 1000) { await sleep(500); left ||= (await here.st()).left || (await away.st()).left; }
    const b = await here.st(), s = (Date.now() - t0) / 1000;
    check(!left, `${name} away ${s.toFixed(0)} s: nobody dropped`);
    check(b.tick - a.tick > s * 50, `the match went on at ${((b.tick - a.tick) / s).toFixed(0)} ticks/s (60 = full speed), waited ${b.stalled - a.stalled} frames`);
    await away.size("normal"); await sleep(2000);
    const c = await here.st(), d = await away.st();
    check(!c.left && !d.left && d.tick > b.tick && c.desyncs === 0 && d.desyncs === 0, `${name} back: still in the same match, in sync`);
    if (MODE) break;
  }
} catch (e) { if (e) { console.log("error", e); failed++; } } finally { edge.kill(); console.log(failed ? `${failed} FAILED` : "ALL OK"); process.exit(failed ? 1 : 0); }

// Online check with a REAL mouse: two muted Edge windows, host = cards, guest = fighter. The guest walks and cuts
// toward a moving cursor (hits trigger hit stop), fake internet lag on both sides. Serves build/web itself.
// Usage: node tools/mouse_sync_check.mjs [port] [lagMs one way] [jitterMs] [seconds] [lossPercent] [extra page options, e.g. relay=1 or drift=600]
import { spawn } from "node:child_process";
import { createServer } from "node:http";
import { mkdtempSync, readFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, extname } from "node:path";
const EDGE = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const [WEB = 5360, lag = 40, jitter = 20, secs = 20, loss = 0] = process.argv.slice(2).map(Number);
const PORT = WEB + 4000, TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm" };
const root = new URL("../build/web/", import.meta.url), sleep = ms => new Promise(r => setTimeout(r, ms));
createServer((q, s) => { try { const p = q.url.split("?")[0].slice(1), b = readFileSync(new URL(p, root));
  s.writeHead(200, { "content-type": TYPES[extname(p)] || "application/octet-stream" }); s.end(b); } catch { s.writeHead(404); s.end(); } }).listen(WEB, "127.0.0.1");
const L = "ABCDEFGHJKLMNPQRSTUVWXYZ", code = "M" + [0, 0, 0].map(() => L[Math.floor(Math.random() * 24)]).join("");
const edge = spawn(EDGE, ["--headless=new", `--remote-debugging-port=${PORT}`, "--mute-audio", "--disable-background-timer-throttling",
  "--disable-renderer-backgrounding", "--disable-backgrounding-occluded-windows",
  `--user-data-dir=${mkdtempSync(join(tmpdir(), "mouseedge-"))}`, "--window-size=960,540", "about:blank"], { stdio: "ignore" });
let bad = 0;
const check = (ok, t) => { console.log(ok ? "ok  " : "FAIL", t); if (!ok) bad++; return ok; };
async function connect(url) {
  let id = 0; const pend = new Map(), ws = new WebSocket(url); await new Promise(r => ws.onopen = r);
  ws.onmessage = m => { const d = JSON.parse(m.data); if (pend.has(d.id)) { pend.get(d.id)(d); pend.delete(d.id); } };
  return (method, params = {}) => new Promise(r => { pend.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
}
async function open(query) {
  const b = await connect((await (await fetch(`http://127.0.0.1:${PORT}/json/version`)).json()).webSocketDebuggerUrl);
  const { result: { targetId } } = await b("Target.createTarget", { url: `http://localhost:${WEB}/index.html?${query}&lag=${lag}&jitter=${jitter}&loss=${loss}&${process.argv[7] || ""}`, newWindow: true });
  const cdp = await connect((await (await fetch(`http://127.0.0.1:${PORT}/json`)).json()).find(x => x.id === targetId).webSocketDebuggerUrl);
  await cdp("Emulation.setFocusEmulationEnabled", { enabled: true });
  const ev = async e => (await cdp("Runtime.evaluate", { expression: e, returnByValue: true })).result?.result?.value;
  return { ev, st: async () => JSON.parse(await ev("window.psState || 'null'") || "null"),
    mouse: (type, x, y) => cdp("Input.dispatchMouseEvent", { type, x, y, button: type === "mouseMoved" ? "none" : "left", clickCount: 1 }) };
}
async function until(f, t, cap = 30) { for (let i = 0; i < cap * 5; i++) { if (await f()) return check(true, t); await sleep(200); } return check(false, t); }
try {
  for (let i = 0; i < 40; i++) { await sleep(200); try { await fetch(`http://127.0.0.1:${PORT}/json`); break; } catch {} }
  const host = await open(`host=cards&code=${code}`);
  await until(async () => (await host.st())?.lobby === 2, "room open");
  const guest = await open(`join=${code}`);
  if (!await until(async () => (await host.st())?.partner && (await guest.st())?.partner, "lobby")) throw 0;
  await host.ev("psStart()");
  if (!await until(async () => (await host.st())?.tick > 60 && (await guest.st())?.tick > 60, "both playing")) throw 0;
  const h0 = await host.st(), g0 = await guest.st(), t0 = Date.now();
  const dirs = ["fighter_right", "fighter_down", "fighter_left", "fighter_up"], delays = [];
  let maxMobGap = 0, lastBad = 0, seen = 0;
  for (let n = 0; Date.now() - t0 < secs * 1000; n++) {
    if (n % 20 === 0) for (const id of ["ember_imp", "frost_imp"]) await host.ev(`psCmd('${JSON.stringify({ debug: "spawn", id })}')`);
    const a = n * 0.7, x = 480 + 200 * Math.cos(a), y = 230 + 150 * Math.sin(a), d = dirs[(n >> 2) % 4];
    await guest.ev(`psPress('${d}')`);
    await guest.mouse("mouseMoved", x, y); await guest.mouse("mousePressed", x, y); await sleep(70); await guest.mouse("mouseReleased", x, y);
    await sleep(130); await guest.ev(`psRelease('${d}')`);
    if (n % 5 === 0) { const [h, g] = await Promise.all([host.st(), guest.st()]); if (g.desyncs > seen) { seen = g.desyncs; lastBad = g.tick; } delays.push(g.delay, h.delay); maxMobGap = Math.max(maxMobGap, Math.abs(h.mobs - g.mobs)); }
  }
  await sleep(1500);
  const [h, g] = await Promise.all([host.st(), guest.st()]), s = (Date.now() - t0) / 1000, wait = g.stalled - g0.stalled, ran = g.tick - g0.tick;
  console.log(`lag ${lag}+${jitter} loss ${loss}% | ${(ran / s).toFixed(1)} ticks/s, fps host ${h.fps} guest ${g.fps} | waiting: guest ${(100 * wait / (wait + ran)).toFixed(1)}% host ${h.stalled - h0.stalled} frames | input delay max ${Math.max(...delays)} end ${g.delay}/${h.delay} ticks | ping ${g.ping} | mobs ${h.mobs}/${g.mobs}, worst gap ${maxMobGap} | hp ${h.hp}/${g.hp}`);
  if (/drift=/.test(process.argv[7])) check(g.repairs > 0 && lastBad < g.tick - 180, `drift forced on purpose was repaired (${g.repairs} repairs, ${g.desyncs} bad checks, last at tick ${lastBad} of ${g.tick})`);
  else check(g.desyncs === 0 && h.desyncs === 0, `no desyncs (guest ${g.desyncs}, host ${h.desyncs}, of about ${Math.floor(ran / 30)} checks)`);
  // the two windows are never on the same tick at the same moment: note each tick's numbers, compare shared ticks
  const seenAt = [new Map(), new Map()];
  for (let i = 0; i < 300; i++) {
    const both = await Promise.all([host.st(), guest.st()]);
    both.forEach((r, k) => seenAt[k].set(r.tick, r.mobs + "/" + r.hp));
    await sleep(5);
  }
  let same = 0, differ = 0;
  for (const [t, v] of seenAt[0]) if (seenAt[1].has(t)) seenAt[1].get(t) === v ? same++ : differ++;
  check(same >= 20 && differ === 0, `same mobs and health at the same tick (${same} same, ${differ} different)`);
} catch (e) { if (e) console.log("error", e); bad++; } finally { edge.kill(); process.exit(bad ? 1 : 0); }

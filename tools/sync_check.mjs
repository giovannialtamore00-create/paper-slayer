// Online sync check in headless Edge (muted). duo.html, two game copies: host = Card player, guest = Fighter
// (the author's 2026-11-20 playtest). Fake internet lag on both (?lag=&jitter=). The guest walks and
// fights spawned mobs; we log waiting frames, state mismatches and mob counts on both games.
// Usage: serve build/web on PORT_WEB, then: node tools/sync_check.mjs [lagMs] [jitterMs] [seconds] [cpuSlowdown]
import { spawn } from "node:child_process";
import { mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const EDGE = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const PORT = 9351, WEB = 5345;
const [lag = 60, jitter = 40, secs = 40, slow = 1] = process.argv.slice(2).map(Number);
const code = "SY" + "ABCDEFGHJKLMNPQRSTUVWXYZ"[Math.floor(Math.random() * 24)] + "C";
const q = `lag=${lag}&jitter=${jitter}`;
const sleep = ms => new Promise(r => setTimeout(r, ms));
const edge = spawn(EDGE, ["--headless=new", `--remote-debugging-port=${PORT}`, "--mute-audio",
  "--disable-background-timer-throttling", "--disable-renderer-backgrounding", "--disable-backgrounding-occluded-windows",
  `--user-data-dir=${mkdtempSync(join(tmpdir(), "syncedge-"))}`, "--window-size=1280,720", "about:blank"], { stdio: "ignore" });

async function connect(url) {
  let id = 0; const pending = new Map();
  const ws = new WebSocket(url);
  await new Promise(r => ws.onopen = r);
  ws.onmessage = m => { const d = JSON.parse(m.data); if (pending.has(d.id)) { pending.get(d.id)(d); pending.delete(d.id); } };
  const cdp = (method, params = {}) => new Promise(res => { const i = ++id; pending.set(i, res); ws.send(JSON.stringify({ id: i, method, params })); });
  const ev = async e => (await cdp("Runtime.evaluate", { expression: e, returnByValue: true })).result?.result?.value;
  return { cdp, ev };
}
async function newPage(url) {
  const ver = await (await fetch(`http://127.0.0.1:${PORT}/json/version`)).json();
  const b = await connect(ver.webSocketDebuggerUrl);   // own window each: a background tab barely runs
  const r = await b.cdp("Target.createTarget", { url, newWindow: true });
  const t = (await (await fetch(`http://127.0.0.1:${PORT}/json`)).json()).find(x => x.id === r.result.targetId);
  const p = await connect(t.webSocketDebuggerUrl);
  await p.cdp("Emulation.setFocusEmulationEnabled", { enabled: true });
  return p;
}
const st = async p => { try { return JSON.parse(await p.ev("window.psState || 'null'")); } catch { return null; } };
let dbg = null;
async function until(cond, label, capS = 90) {
  for (let i = 0; i < capS * 2; i++) { if (await cond()) { console.log("ok  ", label); return true; } await sleep(500); }
  console.log("FAIL", label, JSON.stringify(dbg ? await dbg() : null)); return false;
}

try {
  for (let i = 0; i < 40; i++) { await sleep(300); try { await fetch(`http://127.0.0.1:${PORT}/json`); break; } catch {} }
  const page = await newPage(`http://localhost:${WEB}/duo.html?role=cards&code=${code}&${q}`);
  const frame = id => ({ ev: e => page.ev(`document.getElementById("${id}").contentWindow.eval(${JSON.stringify(e)})`) });
  const host = frame("host"), guest = frame("guest");
  if (slow > 1) await page.cdp("Emulation.setCPUThrottlingRate", { rate: slow });
  dbg = async () => [await st(host), await st(guest)];
  console.log("room", code, "lag", lag, "jitter", jitter, "guest cpu x", slow);
  if (!await until(async () => (await st(host))?.partner && (await st(guest))?.partner, "lobby")) throw 0;
  await host.ev("psStart()");
  if (!await until(async () => (await st(host))?.tick > 60 && (await st(guest))?.tick > 60, "both ticking")) throw 0;
  for (const id of ["ember_imp", "frost_imp", "ember_imp", "frost_imp"])
    await host.ev(`psCmd('${JSON.stringify({ debug: "spawn", id })}')`);
  const g0 = await st(guest), h0 = await st(host);
  const moves = ["fighter_right", "fighter_down", "fighter_left", "fighter_up"];
  const t0 = Date.now();
  let step = 0;
  while (Date.now() - t0 < secs * 1000) {
    const dir = moves[step % 4];
    await guest.ev(`psPress('${dir}')`);
    for (let k = 0; k < 4; k++) { await guest.ev("psPress('fighter_attack_1')"); await sleep(120); await guest.ev("psRelease('fighter_attack_1')"); await sleep(130); }
    await guest.ev(`psRelease('${dir}')`);
    if (step % 2 === 0) { const h = await st(host), g = await st(guest);
      console.log(`t=${((Date.now() - t0) / 1000).toFixed(0).padStart(3)}s host tick ${h.tick} mobs ${h.mobs} fps ${h.fps} | guest tick ${g.tick} mobs ${g.mobs} fps ${g.fps} hp ${g.hp} | ping ${g.ping} | desyncs ${g.desyncs} corrections ${g.corr}`); }
    step++;
  }
  await sleep(3000);
  const h = await st(host), g = await st(guest);
  const ticks = g.tick - g0.tick, waitG = g.stalled - g0.stalled, waitH = h.stalled - h0.stalled;
  console.log(`ticks run ${ticks}; waiting frames: guest ${waitG} (${(100 * waitG / (ticks + waitG)).toFixed(1)}%), host ${waitH}`);
  console.log(`desyncs ${g.desyncs}, corrections ${g.corr}; mobs host ${h.mobs} guest ${g.mobs}; fighter host (${h.fx?.toFixed(1)},${h.fy?.toFixed(1)}) guest (${g.fx?.toFixed(1)},${g.fy?.toFixed(1)})`);
  console.log(g.desyncs === 0 && h.mobs === g.mobs ? "ok   in sync" : "FAIL out of sync");
} catch (e) { if (e) console.log("error", e); } finally { edge.kill(); process.exit(0); }

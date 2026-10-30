// Bakes an animated sketch SVG into PNG frames with headless Chrome (no sound: SVGs have none).
// Usage: node tools/bake_svg_frames.mjs <in.svg> <out_dir> <times comma-separated, s> [hideSelectors] [cssExtra]
// Each frame: animations frozen at time T, transparent background, full 600x400 canvas.
import { readFileSync, writeFileSync, mkdirSync, rmSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { resolve, join } from "node:path";
import { tmpdir } from "node:os";

const CHROME = "C:/Program Files/Google/Chrome/Application/chrome.exe";
const [inSvg, outDir, timesArg, hide = "", cssExtra = ""] = process.argv.slice(2);
const times = timesArg.split(",").map(Number);
mkdirSync(outDir, { recursive: true });
let svg = readFileSync(inSvg, "utf8");
const w = +(svg.match(/width="(\d+)"/)?.[1] ?? 600), h = +(svg.match(/height="(\d+)"/)?.[1] ?? 400);
const hideCss = hide ? `${hide} { display: none !important; }` : "";
const inject = `<style>${hideCss}${cssExtra}</style><script>
const T = parseFloat(location.hash.slice(1) || "0");
document.getAnimations().forEach(a => { a.pause(); a.currentTime = T * 1000; });
document.documentElement.pauseAnimations(); document.documentElement.setCurrentTime(T);
</script></svg>`;
svg = svg.replace(/<\/svg>\s*$/, inject);
const tmp = join(tmpdir(), `bake_${process.pid}.svg`);
writeFileSync(tmp, svg);
times.forEach((t, i) => {
  const out = resolve(outDir, `frame_${String(i).padStart(2, "0")}.png`);
  execFileSync(CHROME, ["--headless=new", "--disable-gpu", "--mute-audio", "--hide-scrollbars",
    "--default-background-color=00000000", `--window-size=${w},${h}`,
    `--force-device-scale-factor=${process.env.BAKE_SCALE ?? 1}`, `--screenshot=${out}`,
    "--virtual-time-budget=300", `file:///${tmp.split("\\").join("/")}#${t}`], { stdio: "ignore" });
});
rmSync(tmp);
console.log(`${times.length} frames -> ${outDir}`);

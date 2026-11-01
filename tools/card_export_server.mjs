// Card art export helper. Serves sketches/ and saves POSTed PNG data URLs to assets/cards/<name>.png.
// Usage: node tools/card_export_server.mjs [port]   then open http://localhost:<port>/cards.html and run
//   exportCards('/save', ['stagista'])   in the page (no list = every card in GAME_IDS).
import { createServer } from "node:http";
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { join, resolve, extname, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const port = +(process.argv[2] ?? 5330);
const TYPES = { ".html": "text/html", ".svg": "image/svg+xml", ".png": "image/png", ".js": "text/javascript" };

createServer((req, res) => {
  const url = new URL(req.url, "http://x");
  if (req.method === "POST" && url.pathname === "/save") {
    const name = url.searchParams.get("name") ?? "";
    if (!/^[a-z_]+$/.test(name)) { res.writeHead(400).end("bad name"); return; }
    let body = "";
    req.on("data", (c) => (body += c));
    req.on("end", () => {
      writeFileSync(join(root, "assets/cards", name + ".png"), Buffer.from(body.split(",")[1], "base64"));
      console.log("saved", name);
      res.writeHead(200).end("ok");
    });
    return;
  }
  const file = join(root, "sketches", url.pathname === "/" ? "cards.html" : url.pathname);
  if (!file.startsWith(join(root, "sketches")) || !existsSync(file)) { res.writeHead(404).end(); return; }
  res.writeHead(200, { "Content-Type": TYPES[extname(file)] ?? "application/octet-stream" }).end(readFileSync(file));
}).listen(port, () => console.log(`card export on http://localhost:${port}`));

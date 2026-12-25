// Fails when a route handled in src/server/api.ts is missing from docs/api/openapi.yaml.
// Run: npm run docs:check
import { readFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const api = readFileSync(resolve(root, "src/server/api.ts"), "utf8");
const spec = readFileSync(resolve(root, "docs/api/openapi.yaml"), "utf8");

const routes = new Set();
for (const [, method, path] of api.matchAll(/request\.method === "(GET|POST|PUT|PATCH|DELETE)" && path === "([^"]+)"/g)) {
  routes.add(`${method} ${path}`);
}
// Routes matched by regex in api.ts: `const x = path.match(/^\/api\/...$/)` followed by `request.method === "M" && x`.
for (const [, name, pattern] of api.matchAll(/const (\w+) = path\.match\(\/\^(.+?)\$\/\)/g)) {
  const path = pattern.replace(/\\\//g, "/").replace(/\(\[\^\/\]\+\)/g, "{id}");
  for (const use of api.matchAll(new RegExp(`request\\.method === "(GET|POST|PUT|PATCH|DELETE)" && ${name}\\b`, "g"))) routes.add(`${use[1]} ${path}`);
}

const documented = new Set();
let current = "";
for (const line of spec.split(/\r?\n/)) {
  const pathLine = line.match(/^ {2}(\/api\/[^:]+):\s*$/);
  if (pathLine) { current = pathLine[1]; continue; }
  const methodLine = line.match(/^ {4}(get|post|put|patch|delete):\s*$/);
  if (methodLine && current) documented.add(`${methodLine[1].toUpperCase()} ${current}`);
  if (/^\S/.test(line)) current = "";
}

const missing = [...routes].filter((route) => !documented.has(route)).sort();
const stale = [...documented].filter((route) => !routes.has(route)).sort();
if (missing.length || stale.length) {
  if (missing.length) console.error(`Undocumented routes (${missing.length}):\n  ${missing.join("\n  ")}`);
  if (stale.length) console.error(`Documented but not in api.ts (${stale.length}):\n  ${stale.join("\n  ")}`);
  process.exit(1);
}
console.log(`docs:check ok — ${routes.size} routes documented`);

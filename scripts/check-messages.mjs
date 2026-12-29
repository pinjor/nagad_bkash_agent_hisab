// Fails when the message list (src/i18n/messages.json) is broken, HISAB360's copy or the English review sheet is out of
// date, code uses a key the list lacks, or Bangla text sits in screen code outside the list (ADR-0026).
// Run: npm run docs:check
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { relative, resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { dartSource, paths, readMessages, reviewSource, root } from "./gen-messages.mjs";

// Bangla letters; the taka sign ৳ and the digits ০-৯ are formatting, kept in every language.
const BANGLA = /[\u0980-\u09E5\u09F0-\u09F2\u09F4-\u09FF]/;

/** Same text, ignoring CRLF vs LF (git autocrlf rewrites the generated files on Windows checkouts). */
export const sameText = (a, b) => a.replace(/\r\n/g, "\n") === b.replace(/\r\n/g, "\n");
const placeholders = (value) => [...value.matchAll(/\{(\w+)\}/g)].map((m) => m[1]).sort().join(",");

/** Problems with the list itself: missing languages, mismatched placeholders, incomplete plurals. */
export function checkList(messages) {
  const problems = [];
  for (const [key, entry] of Object.entries(messages)) {
    if (key === "_about") continue;
    if (!/^[a-z][a-zA-Z0-9]*(\.[a-zA-Z0-9_]+)+$/.test(key)) problems.push(`${key}: keys are dotted names, like settings.language.title`);
    if (!entry || typeof entry.bn !== "string" || !entry.bn) { problems.push(`${key}: no bn`); continue; }
    const en = entry.en;
    const forms = typeof en === "string" ? [en] : en && typeof en === "object" ? [en.one, en.other] : [];
    if (!forms.length || forms.some((form) => typeof form !== "string" || !form)) { problems.push(`${key}: no en${typeof en === "object" ? " (a plural needs one and other)" : ""}`); continue; }
    if (forms.some((form) => form.includes("⟦TODO⟧"))) problems.push(`${key}: English not written yet`);
    const want = placeholders(entry.bn);
    for (const form of forms) if (placeholders(form) !== want) problems.push(`${key}: placeholders differ (bn {${want}}, en {${placeholders(form)}})`);
  }
  return problems;
}

/** Strips comments from one line, keeping string literals. */
function code(line) {
  const trimmed = line.trim();
  if (/^(\/\/|\*|\/\*)/.test(trimmed)) return "";
  let out = "", quote = "";
  for (let i = 0; i < line.length; i++) {
    const c = line[i];
    if (quote) { out += c; if (c === "\\") { out += line[++i] ?? ""; } else if (c === quote) quote = ""; continue; }
    if (c === "/" && line[i + 1] === "/") break;
    if (c === "/" && line[i + 1] === "*") { const end = line.indexOf("*/", i + 2); if (end < 0) break; i = end + 1; continue; }
    if (c === "'" || c === '"' || c === "`") quote = c;
    out += c;
  }
  return out;
}

/** 1-based line numbers that hold Bangla outside comments (string literals and JSX text alike). */
export function banglaIn(source) {
  return source.split(/\r?\n/).flatMap((line, index) => (BANGLA.test(code(line)) ? [index + 1] : []));
}

const OLD_FORMATS = /toLocale(?:String|DateString|TimeString)\(\s*['"]bn-BD['"]|\.name_bn\b|\bbn(?:Stamp|LongStamp|Time|DayTitle)\(|\.nameBn\b/;
// Where the old Bangla-only helpers are defined (they stay for Bangla inside src/i18n/formats.ts and core/l10n).
const OLD_FORMAT_HOMES = ["src/features/foundations/db.ts", "mobile/lib/core/dates.dart", "mobile/lib/core/pockets.dart"];

/** 1-based lines that show a date or a pocket name the Bangla-only way, instead of formatDate / pocketName. */
export function oldFormatsIn(source) {
  // pocketName(lang, id, stored) takes the stored Bangla name as its fallback, so its arguments don't count.
  const outside = (line) => code(line).replace(/\bpocketName\((?:[^()]|\([^()]*\))*\)/g, '');
  return source.split(/\r?\n/).flatMap((line, index) => (OLD_FORMATS.test(outside(line)) ? [index + 1] : []));
}

/** Keys that code asks for: t('a.b'), context.t('a.b'), text(lang, 'a.b'). */
export function keysIn(source) {
  const keys = new Set();
  for (const m of source.matchAll(/(?:\bt|\btext)\(\s*(?:[\w.]+\s*,\s*)?['"]([a-z][a-zA-Z0-9]*(?:\.[a-zA-Z0-9_]+)+)['"]/g)) keys.add(m[1]);
  return [...keys];
}

const SCAN = ["src/features", "src/routes", "src/components", "mobile/lib"];
const EXEMPT = [/\.test\.tsx?$/, /_test\.dart$/, /\.g\.dart$/, /^src\/i18n\//, /^mobile\/lib\/core\/l10n\//, /(^|\/)test\//];

function walk(dir) {
  if (!existsSync(dir)) return [];
  return readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
    const path = resolve(dir, entry.name);
    return entry.isDirectory() ? walk(path) : /\.(tsx?|dart)$/.test(entry.name) ? [path] : [];
  });
}

/** Every allow-list entry is permanent: it gives a reason, and the reason isn't that the move is still to come. */
export function allowProblems(allow) {
  return Object.entries(allow).flatMap(([rel, why]) => {
    if (typeof why !== "string" || !why.trim()) return [`scripts/bangla-allow.json: ${rel} has no reason`];
    if (/not moved yet/i.test(why)) return [`scripts/bangla-allow.json: ${rel} is not a permanent entry (its reason says not moved yet)`];
    return [];
  });
}

export function run() {
  const messages = readMessages();
  const problems = checkList(messages);
  const allow = JSON.parse(readFileSync(resolve(root, "scripts/bangla-allow.json"), "utf8"));
  if (!existsSync(paths.dart) || !sameText(readFileSync(paths.dart, "utf8"), dartSource(messages))) problems.push("mobile/lib/core/l10n/messages.g.dart is out of date: run npm run messages");
  if (!existsSync(paths.review) || !sameText(readFileSync(paths.review, "utf8"), reviewSource(messages))) problems.push("docs/reference/copy/english-review.md is out of date: run npm run messages");
  const files = [...SCAN.flatMap((dir) => walk(resolve(root, dir))), ...walk(resolve(root, "src/i18n")), ...walk(resolve(root, "src/server"))];
  for (const path of files) {
    const rel = relative(root, path).replace(/\\/g, "/");
    const source = readFileSync(path, "utf8");
    for (const key of keysIn(source)) if (!(key in messages)) problems.push(`${rel}: unknown message key ${key}`);
    if (rel.startsWith("src/server/") || rel.startsWith("src/i18n/") || EXEMPT.some((re) => re.test(rel))) continue;
    const lines = banglaIn(source);
    if (lines.length && !(rel in allow)) problems.push(`${rel}: Bangla text outside src/i18n/messages.json (lines ${lines.slice(0, 8).join(", ")}${lines.length > 8 ? ", …" : ""})`);
    const old = OLD_FORMAT_HOMES.includes(rel) ? [] : oldFormatsIn(source);
    if (!lines.length && !old.length && rel in allow) problems.push(`${rel}: nothing left to move; remove it from scripts/bangla-allow.json`);
    if (rel in allow) continue;
    if (old.length) problems.push(`${rel}: dates or pocket names shown the Bangla-only way; use formatDate / dayTitle / pocketName (lines ${old.slice(0, 8).join(", ")})`);
  }
  problems.push(...allowProblems(allow));
  for (const rel of Object.keys(allow)) if (!existsSync(resolve(root, rel))) problems.push(`scripts/bangla-allow.json: ${rel} does not exist`);
  return problems;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const problems = run();
  if (problems.length) {
    console.error(`messages:check failed (${problems.length}):\n- ${problems.join("\n- ")}`);
    process.exit(1);
  }
  console.log(`messages:check ok — ${Object.keys(readMessages()).length - 1} texts`);
}

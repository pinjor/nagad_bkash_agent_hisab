// Writes HISAB360's copy of the message list and the English review sheet from src/i18n/messages.json (ADR-0026).
// Run: npm run messages
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

export const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
export const paths = {
  json: resolve(root, "src/i18n/messages.json"),
  dart: resolve(root, "mobile/lib/core/l10n/messages.g.dart"),
  review: resolve(root, "docs/reference/copy/english-review.md"),
};

export const readMessages = () => JSON.parse(readFileSync(paths.json, "utf8"));
const entries = (messages) => Object.entries(messages).filter(([key]) => key !== "_about").sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0));

const dartString = (value) => `'${value.replace(/\\/g, "\\\\").replace(/'/g, "\\'").replace(/\$/g, "\\$").replace(/\n/g, "\\n")}'`;
const dartValue = (value) =>
  typeof value === "string" ? dartString(value) : `{${Object.entries(value).map(([k, v]) => `${dartString(k)}: ${dartString(v)}`).join(", ")}}`;

export function dartSource(messages) {
  const lines = entries(messages).map(([key, entry]) => `  ${dartString(key)}: {'bn': ${dartValue(entry.bn)}, 'en': ${dartValue(entry.en)}},`);
  return [
    "// GENERATED from src/i18n/messages.json by scripts/gen-messages.mjs. Do not edit; run `npm run messages`.",
    "// ignore_for_file: lines_longer_than_80_chars",
    "",
    "/// Every text a person reads, in `bn` and `en` (ADR-0026). An `en` value may be `{'one': …, 'other': …}`.",
    "const Map<String, Map<String, Object>> messages = {",
    ...lines,
    "};",
    "",
  ].join("\n");
}

const cell = (value) => (typeof value === "string" ? value : `one: ${value.one}<br>other: ${value.other}`).replace(/\|/g, "\\|").replace(/\n/g, "<br>");

export function reviewSource(messages) {
  const out = [
    "# English review",
    "",
    "Generated from `src/i18n/messages.json` by `npm run messages` (ADR-0026). Each row is one text: its key, today's Bangla, and the English.",
    "English goes live only after the owner and the CEO approve this sheet. To change a text, edit `messages.json` (not this file) and run `npm run messages`.",
  ];
  let group = "";
  for (const [key, entry] of entries(messages)) {
    const prefix = key.split(".")[0];
    if (prefix !== group) {
      group = prefix;
      out.push("", `## ${prefix}`, "", "| Key | বাংলা | English |", "|---|---|---|");
    }
    out.push(`| \`${key}\` | ${cell(entry.bn)} | ${cell(entry.en)} |`);
  }
  return out.join("\n") + "\n";
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const messages = readMessages();
  for (const [path, source] of [[paths.dart, dartSource(messages)], [paths.review, reviewSource(messages)]]) {
    mkdirSync(dirname(path), { recursive: true });
    writeFileSync(path, source);
  }
  console.log(`messages: ${entries(messages).length} texts → messages.g.dart, english-review.md`);
}

// Exports the lucide icons the web's screens use as SVG files for HISAB360,
// so the app shows the same icons. Run from the repo root: node scripts/export-ui-icons.mjs
import { mkdirSync, writeFileSync } from 'node:fs';
import { createElement } from 'react';
import { renderToStaticMarkup } from 'react-dom/server';
import * as lucide from 'lucide-react';

const names = [
  'ArrowDownLeft', 'ArrowUpRight', 'ArrowRight', 'Plus', 'HandCoins', 'LockKeyhole', 'Check', 'Undo2', 'Pencil',
  'ChevronDown', 'ChevronRight', 'Search', 'SlidersHorizontal', 'X', 'User', 'Phone', 'Lock', 'Eye', 'EyeOff',
  'Store', 'Languages', 'UserPlus', 'LogOut', 'Smartphone', 'House', 'Users', 'ChartNoAxesCombined', 'Settings',
];
const kebab = (s) => s.replace(/([a-z0-9])([A-Z])/g, '$1-$2').replace(/([a-zA-Z])([0-9])/g, '$1-$2').toLowerCase();
const out = 'mobile/assets/icons';
mkdirSync(out, { recursive: true });
for (const name of names) {
  const Icon = lucide[name];
  if (!Icon) throw new Error(`lucide-react has no ${name}`);
  let svg = renderToStaticMarkup(createElement(Icon, { size: 24 }));
  // flutter_svg tints with a colour filter; keep currentColor strokes black.
  svg = svg.replaceAll('currentColor', '#000');
  writeFileSync(`${out}/${kebab(name)}.svg`, svg);
}
console.log(`${names.length} icons -> ${out}`);

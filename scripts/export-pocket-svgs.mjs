// Exports the web's own pocket marks as SVG files for HISAB360.
// The same components the web renders in PocketMark.tsx, so the logos are identical.
// Run from the repo root: node scripts/export-pocket-svgs.mjs
import { mkdirSync, writeFileSync } from 'node:fs';
import { createElement } from 'react';
import { renderToStaticMarkup } from 'react-dom/server';
import { Bkash, Nagad, Rocket } from 'react-bangla-pay-icons';
import { Banknote, Pill, Smartphone } from 'lucide-react';

// flutter_svg ignores <style>; turn simple `.cls{fill:#hex}` rules into attributes.
function inlineClassStyles(svg) {
  const rules = {};
  svg = svg.replace(/<style[^>]*>([\s\S]*?)<\/style>/g, (_, css) => {
    for (const m of css.matchAll(/\.([\w-]+)\s*\{([^}]*)\}/g)) {
      rules[m[1]] = m[2].split(';').filter(Boolean).map((d) => d.split(':').map((s) => s.trim())).map(([k, v]) => `${k}="${v}"`).join(' ');
    }
    return '';
  });
  return svg.replace(/class="([\w-]+)"/g, (whole, cls) => rules[cls] ?? whole);
}

const out = 'mobile/assets/pockets';
mkdirSync(out, { recursive: true });
const marks = { cash: Banknote, bkash: Bkash, nagad: Nagad, rocket: Rocket, flexi: Smartphone, pharma: Pill, mobile: Smartphone };
for (const [name, Mark] of Object.entries(marks)) {
  let svg = renderToStaticMarkup(createElement(Mark));
  // flutter_svg sizes from viewBox; "1em" sizes are dropped.
  svg = svg.replace(' width="1em"', '').replace(' height="1em"', '');
  svg = inlineClassStyles(svg);
  if (!svg.includes('xmlns=')) svg = svg.replace('<svg', '<svg xmlns="http://www.w3.org/2000/svg"');
  writeFileSync(`${out}/${name}.svg`, svg);
  console.log(`${out}/${name}.svg ${svg.length} bytes`);
}

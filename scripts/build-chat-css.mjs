import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const dir = dirname(dirname(fileURLToPath(import.meta.url)));

function svgUrl(name, fill) {
  const raw = readFileSync(join(dir, 'icons', name + '.svg'), 'utf8');
  const styleTag = '<style>path,circle,rect,polygon,polyline,ellipse{fill:' + fill + ';}</style>';
  let out = raw.replace(/<style>[\s\S]*?<\/style>/, styleTag);
  if (out === raw) out = raw.replace(/currentColor/g, fill);
  return 'url("data:image/svg+xml;base64,' + Buffer.from(out, 'utf8').toString('base64') + '")';
}

const DARK_MONO = '#e9e9f0';
const LIGHT_MONO = '#1f2328';

const MODELS = [
  { icon: 'gpt', color: null, titles: ['GPT', 'gpt', 'OpenAI', 'openai', 'o1', 'o3', 'o4', 'Codex', 'codex'] },
  { icon: 'claude', color: '#d97757', titles: ['Claude', 'claude', 'haiku', 'sonnet', 'opus', 'fable'] },
  { icon: 'gemini', color: '#4285f4', titles: ['Gemini', 'gemini'] },
  { icon: 'deepseek', color: '#4d6bfe', titles: ['DeepSeek', 'deepseek'] },
  { icon: 'kimi', color: '#1783ff', titles: ['Kimi', 'kimi'] },
  { icon: 'qwen', color: '#7b76f5', titles: ['Qwen', 'qwen'] },
  { icon: 'grok', color: null, titles: ['Grok', 'grok'] },
];

// Built-in Tern data-program keys for remote/mobile tab & header icons.
// 'agent' covers custom ACP agents (Pi by default; desktop window.luau still overrides per-tab).
const PROGRAMS = [
  { program: 'omp', icon: 'omp', color: null },
  { program: 'pi', icon: 'pi', color: null },
  { program: 'agent', icon: 'pi', color: null },
  { program: 'claude', icon: 'claude', color: '#d97757' },
  { program: 'codex', icon: 'codex', color: null },
  { program: 'opencode', icon: 'opencode', color: null },
  { program: 'gemini', icon: 'gemini', color: '#4285f4' },
  { program: 'copilot', icon: 'droid', color: '#ef6a37' },
  { program: 'cursor-agent', icon: 'cursor', color: null },
];

const parts = [];
parts.push('/* Manifest CSS travels to remote clients (mobile/web). Artwork is inline because remote sync sends CSS, not icon files. */');

parts.push([
  '.sf-dock.sf-chat-reader[data-surface="omp.session"] [data-role="omp.composer.mode"] {',
  '\talign-self: flex-start !important;',
  '\theight: 28px !important;',
  '\tmargin-top: 0 !important;',
  '\tpadding: 0 10px !important;',
  '}',
  '',
  '.sf-dock.sf-folded [data-role="agent.composer.effort"],',
  '.sf-dock.sf-folded [data-role="agent.composer.folder"],',
  '.sf-folded [data-role="agent.composer.effort"],',
  '.sf-folded [data-role="agent.composer.folder"] { display: none !important; }',
  '.sf-row[data-role="omp.composer.bar"] > [data-role="omp.composer.model"] > .sf-text { line-height: 1.35 !important; padding: 2px 0; }',
  '',
  '/* Use Tern 0.9.52+ native clickable .sf-place folder pill inside omp composer bar, placed right next to model/effort */',
  '.sf-dock[data-surface="omp.session"] [data-role="agent.omp.folder-bar"] {',
  '\tdisplay: none !important;',
  '}',
  '.sf-dock[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"] > .sf-place {',
  '\tdisplay: inline-flex !important;',
  '\talign-items: center !important;',
  '\tflex: 0 1 auto !important;',
  '\theight: 28px !important;',
  '\tpadding: 0 10px !important;',
  '\tborder-radius: 999px !important;',
  '\tborder: 1px solid var(--l2) !important;',
  '\tcolor: var(--t2) !important;',
  '\tfont-size: 12px !important;',
  '\torder: 0 !important;',
  '}',
  '.sf-dock[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"] > .sf-place > :is(.sf-place-dir, .sf-place-sep) {',
  '\tdisplay: none !important;',
  '}',
  '.sf-dock[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"]:has(> [data-role="agent.composer.folder"]) > .sf-place {',
  '\tdisplay: none !important;',
  '}',
  '.sf-dock[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"] > .sf-place:hover {',
  '\tbackground: var(--l1) !important;',
  '\tcolor: var(--t1) !important;',
  '}',
  '.sf-dock[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"] > [data-role="omp.composer.model"] { order: -2 !important; }',
  '.sf-dock[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"] > [data-role="omp.composer.mode"] { order: -1 !important; }',
  '.sf-dock[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"] > .sf-status { order: 1 !important; margin-left: auto !important; }',
  '.sf-dock[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"] > [data-role="omp.composer.usage"] { order: 2 !important; }',
  '.sf-dock[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"] > :is([data-role="omp.composer.send"], [data-role="omp.composer.stop"]) { order: 3 !important; }',
  '.sf-dock.sf-folded[data-surface="omp.session"] .sf-row[data-role="omp.composer.bar"] > .sf-place {',
  '\tdisplay: none !important;',
  '}',
    '/* Frosted glass look for OMP /resume and /model picker sheets matching Tern sidebar */',
  '.sf-picker .pk-sheet {',
  '	background: var(--pop-bg) !important;',
  '	-webkit-backdrop-filter: var(--pop-filter) !important;',
  '	backdrop-filter: var(--pop-filter) !important;',
  '	box-shadow: 0 0 0 0.5px var(--pop-edge), 0 18px 48px -16px light-dark(rgb(0 0 0/22%), rgb(0 0 0/55%)) !important;',
  '}',
  '',
  '/* Prevent effort sparkle ui.Image from intercepting clicks and opening Tern Image zoom modal */',
  '[data-role="agent.composer.effort"] [data-role="agent.composer.effort.icon"],',
  '[data-role="agent.composer.effort"] [data-role="agent.composer.effort.icon"] * {',
  '\tpointer-events: none !important;',
  '}',
].join('\n'));

// Work-fold & intermediate progress lifecycle (shared across omp and Tagents):
// 1. Live turn ("Working >"): keep all intermediate progress notes (omp.assistant.progress.live)
//    visible inside the single Working run so "+N" never swallows them mid-turn.
// 2. Finished turn ("Worked for ... >"):
//    - Closed (:not(.open)): fold ALL steps (.sf-work-more, .sf-work-line, .sf-work-open, and
//      settled omp.assistant.progress notes) cleanly into the single "Worked for ... >" header.
//    - Open (.open): expand all steps AND settled omp.assistant.progress notes in chronological order.
{
  const W_STEP = ':is(.sf-work-shots,.sf-work-more,.sf-work-line,.sf-work:not(.sf-work-now):not([data-role="omp.assistant.progress.live"]))';
  const MAX_TAIL_HOPS = 12;
  const H_CLOSED = '.sf-region.sf-main > .sf-work-head:not(.open):not(:has(.sf-fx-shimmer:not(.sf-hidden)))';
  let nestedFold = '';
  for (let k = MAX_TAIL_HOPS - 1; k >= 0; k--) {
    nestedFold = '& + ' + W_STEP + ' {\n\tdisplay: none !important;\n' + (nestedFold ? nestedFold + '\n' : '') + '}';
  }
  parts.push([
    '/* Suppress repeated spine avatar badges on intermediate progress notes inside a work run */',
    '.sf-chat-spine.sf-main > [data-role^="omp.assistant.progress"] > .sf-md::before,',
    '.sf-chat-spine.sf-main > [data-role^="omp.assistant.progress"] > .sf-md::after {',
    '\tcontent: none !important;',
    '\tdisplay: none !important;',
    '}',
    '',
    '/* Collapsed finished turn (.sf-work-head:not(.open)): fold all tool/thought lines and settled progress notes under "Worked for ... >" */',
    H_CLOSED + ' {\n' + nestedFold + '\n}',
    '',
    '/* Live turn: keep intermediate progress notes permanently visible inside "Working >" even across >12 tool calls or thinking pauses */',
    '.sf-region.sf-main > [data-role="omp.assistant.progress.live"],',
    '.sf-region.sf-main > .sf-folded[data-role="omp.assistant.progress.live"] {',
    '\tdisplay: flex !important;',
    '\tmargin-top: calc(4px - var(--sf-work-gap)) !important;',
    '\tmargin-bottom: 2px !important;',
    '}',
    '',
    '/* Expanded finished turn (.sf-work-head.open): unfold settled intermediate progress notes */',
    '.sf-region.sf-main > .sf-work-line + .sf-work + .sf-folded[data-role="omp.assistant.progress"],',
    '.sf-region.sf-main > .sf-work-line + .sf-work + [data-role="omp.assistant.progress"] + .sf-folded[data-role="omp.assistant.progress"],',
    '.sf-region.sf-main > .sf-work-line + .sf-work + [data-role="omp.assistant.progress"] + [data-role="omp.assistant.progress"] + .sf-folded[data-role="omp.assistant.progress"] {',
    '\tdisplay: flex !important;',
    '\tmargin-top: calc(4px - var(--sf-work-gap)) !important;',
    '\tmargin-bottom: 2px !important;',
    '}',
  ].join('\n'));
}

const progList = PROGRAMS.map((p) => '[data-program="' + p.program + '"]').join(',\n\t');
parts.push([
  '/* Tab and mobile header agent icons (syncs to remote/mobile clients where window.luau does not run) */',
  ':is(.tn-dk-c, .tn-face):is(',
  '\t' + progList,
  ') {',
  '\tbackground-color: transparent !important;',
  '\tbackground-size: 86% 86% !important;',
  '\tbackground-position: center !important;',
  '\tbackground-repeat: no-repeat !important;',
  '\tbox-shadow: none !important;',
  '\tborder-radius: 0 !important;',
  '}',
  '',
  '.tn-dk-c:is(',
  '\t' + progList,
  ') {',
  '\tleft: 0 !important;',
  '\ttop: 0 !important;',
  '\twidth: 100% !important;',
  '\theight: 100% !important;',
  '}',
  '',
  '.tn-dk-c:is(.d1, .d2):is(',
  '\t' + progList,
  ') {',
  '\tdisplay: none !important;',
  '}',
  '',
  ':is(.tn-dk-c, .tn-face):is(',
  '\t' + progList,
  ') > .tn-dk-g,',
  ':is(.tn-dk-c, .tn-face):is(',
  '\t' + progList,
  ') > svg {',
  '\topacity: 0 !important;',
  '}',
].join('\n'));

for (const p of PROGRAMS) {
  if (p.color) {
    parts.push(':is(.tn-dk-c, .tn-face)[data-program="' + p.program + '"] {\n\tbackground-image: ' + svgUrl(p.icon, p.color) + ' !important;\n}');
  } else {
    parts.push(':is(.tn-dk-c, .tn-face)[data-program="' + p.program + '"] {\n\tbackground-image: ' + svgUrl(p.icon, DARK_MONO) + ' !important;\n}');
    parts.push(':root:not([data-theme="dark"]) :is(.tn-dk-c, .tn-face)[data-program="' + p.program + '"] {\n\tbackground-image: ' + svgUrl(p.icon, LIGHT_MONO) + ' !important;\n}');
  }
}

// Distinguish tdroid vs tpi on remote/mobile via settings.json program_icons data-icon tag
parts.push([
  ':is(.tn-dk-c, .tn-face)[data-program="agent"][data-icon="cpu"] {',
  '\tbackground-image: ' + svgUrl('droid', '#ef6a37') + ' !important;',
  '}',
  ':is(.tn-dk-c, .tn-face)[data-program="agent"][data-icon="sparkle"] {',
  '\tbackground-image: ' + svgUrl('pi', DARK_MONO) + ' !important;',
  '}',
  ':root:not([data-theme="dark"]) :is(.tn-dk-c, .tn-face)[data-program="agent"][data-icon="sparkle"] {',
  '\tbackground-image: ' + svgUrl('pi', LIGHT_MONO) + ' !important;',
  '}',
].join('\n'));

const allTitleSels = MODELS.flatMap((m) => m.titles.flatMap((t) => ['[title^="Model: ' + t + '"]', '[title^="Model: www/' + t + '"]']));
parts.push([
  '/* Composer model button icons */',
  '.sf-dock[data-surface="omp.session"] [data-role="omp.composer.model"]:is(',
  '\t' + allTitleSels.join(',\n\t'),
  ') > .sf-icon:first-child {',
  '\tbackground-size: contain !important;',
  '\tbackground-position: center !important;',
  '\tbackground-repeat: no-repeat !important;',
  '\tcolor: transparent !important;',
  '}',
  '.sf-dock[data-surface="omp.session"] [data-role="omp.composer.model"]:is(',
  '\t' + allTitleSels.join(',\n\t'),
  ') > .sf-icon:first-child > svg { opacity: 0 !important; }',
].join('\n'));

for (const m of MODELS) {
  const sels = m.titles.flatMap((t) => ['[title^="Model: ' + t + '"]', '[title^="Model: www/' + t + '"]']).join(', ');
  if (m.color) {
    parts.push('.sf-dock[data-surface="omp.session"] [data-role="omp.composer.model"]:is(' + sels + ') > .sf-icon:first-child {\n\tbackground-image: ' + svgUrl(m.icon, m.color) + ' !important;\n}');
  } else {
    parts.push('.sf-dock[data-surface="omp.session"] [data-role="omp.composer.model"]:is(' + sels + ') > .sf-icon:first-child {\n\tbackground-image: ' + svgUrl(m.icon, DARK_MONO) + ' !important;\n}');
    parts.push(':root:not([data-theme="dark"]) .sf-dock[data-surface="omp.session"] [data-role="omp.composer.model"]:is(' + sels + ') > .sf-icon:first-child {\n\tbackground-image: ' + svgUrl(m.icon, LIGHT_MONO) + ' !important;\n}');
  }
}

parts.push([
  '/* 38px agent welcome logos (manifest CSS supports inline SVG data URLs) */',
  '[data-role^="agent.welcome.logo-"] {',
  '\twidth: 56px !important;',
  '\theight: 56px !important;',
  '\tmin-width: 56px !important;',
  '\tdisplay: inline-block !important;',
  '\tbackground-size: contain !important;',
  '\tbackground-position: center !important;',
  '\tbackground-repeat: no-repeat !important;',
  '\tcolor: transparent !important;',
  '}',
  '[data-role^="agent.welcome.logo-"] > svg { opacity: 0 !important; }',
  '[data-role="agent.welcome.logo-pi"] { background-image: ' + svgUrl('pi', DARK_MONO) + ' !important; }',
  '[data-theme="light"] [data-role="agent.welcome.logo-pi"] { background-image: ' + svgUrl('pi', LIGHT_MONO) + ' !important; }',
  '[data-role="agent.welcome.logo-codex"] { background-image: ' + svgUrl('codex', DARK_MONO) + ' !important; }',
  '[data-theme="light"] [data-role="agent.welcome.logo-codex"] { background-image: ' + svgUrl('codex', LIGHT_MONO) + ' !important; }',
  '[data-role="agent.welcome.logo-claude"] { background-image: ' + svgUrl('claude', '#d97757') + ' !important; }',
  '[data-role="agent.welcome.logo-droid"] { background-image: ' + svgUrl('droid', '#ef6a37') + ' !important; }',
].join('\n'));

// update_topic progress commentary: show summary (.sf-work-cmd) cleanly inside Working without splitting turns
parts.push([
  "/* update_topic progress commentary */",
  ".sf-region [data-role=\"omp.tool.update_topic\"] .sf-work-row {",
  "\talign-items: flex-start !important;",
  "\tpadding: 5px 10px !important;",
  "\tmargin: 3px 0 !important;",
  "\tborder-left: 2px solid var(--sf-c-accent, var(--accent)) !important;",
  "\tborder-radius: 0 6px 6px 0 !important;",
  "\tbackground: color-mix(in srgb, var(--sf-c-accent, var(--accent)) 6%, transparent) !important;",
  "}",
  ".sf-region [data-role=\"omp.tool.update_topic\"] .sf-work-row > .sf-work-ic,",
  ".sf-region [data-role=\"omp.tool.update_topic\"] .sf-work-row > .sf-work-text,",
  ".sf-region [data-role=\"omp.tool.update_topic\"] .sf-work-row > .sf-work-time {",
  "\tdisplay: none !important;",
  "}",
  ".sf-region [data-role=\"omp.tool.update_topic\"] .sf-work-row > .sf-work-cmd {",
  "\tdisplay: block !important;",
  "\tflex: 1 1 auto !important;",
  "\tmin-width: 0 !important;",
  "\tfont: 13px/1.5 var(--ui-font, var(--sans)) !important;",
  "\tcolor: var(--t1) !important;",
  "\topacity: 1 !important;",
  "\twhite-space: normal !important;",
  "\toverflow: visible !important;",
  "\ttext-overflow: clip !important;",
  "\tuser-select: text !important;",
  "\t-webkit-user-select: text !important;",
  "}",
].join("\n"));
const out = parts.join('\n\n') + '\n';
writeFileSync(join(dir, 'chat.css'), out, 'utf8');
console.log('Generated chat.css:', out.length, 'bytes');

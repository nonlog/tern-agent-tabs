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
  { program: 'copilot', icon: 'pi', color: null },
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
  '.sf-dock.sf-folded [data-role="agent.composer.effort"] { display: none !important; }',
  '',
  '.sf-main[data-surface="omp.session"] .sf-tool.collapsed > .sf-tool-body,',
  '.sf-main[data-surface="omp.session"] .sf-tool.collapsed > .sf-tool-more,',
  '.sf-main[data-surface="omp.session"] .sf-tool:not([data-role="agent.step-group"]).collapsed > .sf-tool-head .sf-tool-target {',
  '\tdisplay: none !important;',
  '}',
  '/* Monocode-inspired subtle tree indentation and single-line Thought preview */',
  '.sf-main[data-surface="omp.session"] [data-role="agent.turn-work"] > .sf-section-body,',
  '.sf-main[data-surface="omp.session"] [data-role="agent.turn-work.live"] > .sf-section-body {',
  '\tmargin-left: 7px !important;',
  '\tpadding-left: 14px !important;',
  '\tborder-left: 1px solid var(--l2) !important;',
  '}',
  '.sf-main[data-surface="omp.session"] .sf-tool[data-role="agent.step-group"] > .sf-tool-body {',
  '\tmargin-left: 7px !important;',
  '\tpadding-left: 12px !important;',
  '\tborder-left: 1px solid var(--l2) !important;',
  '}',
  '.sf-main[data-surface="omp.session"] [data-role="omp.thinking"] > .sf-section-head {',
  '\toverflow: hidden;',
  '\ttext-overflow: ellipsis;',
  '\twhite-space: nowrap;',
  '}',
  '.sf-main[data-surface="omp.session"] .sf-tool[data-role="agent.step-group"] .sf-tool.collapsed > .sf-tool-head .sf-tool-target {',
  '\tdisplay: inline !important;',
  '\toverflow: hidden;',
  '\ttext-overflow: ellipsis;',
  '\twhite-space: nowrap;',
  '}',
  '/* Inline workspace folder pill inside omp composer bar (from ~/.omp/agent/extensions/workspace-folder.ts) */',
  '.sf-dock[data-surface="omp.session"] [data-role="agent.omp.folder-bar"] {',
  '\tposition: relative;',
  '\tz-index: 2;',
  '\tbox-sizing: border-box;',
  '\twidth: calc(100% - 24px);',
  '\tmax-width: var(--rd-composer, 736px);',
  '\theight: 28px;',
  '\tmargin: -47px auto 19px !important;',
  '\tpadding: 0 54px 0 14px !important;',
  '\tjustify-content: flex-end !important;',
  '\tpointer-events: none !important;',
  '}',
  '.sf-dock[data-surface="omp.session"] [data-role="agent.omp.folder"] {',
  '\tpointer-events: auto !important;',
  '\tdisplay: inline-flex;',
  '\talign-items: center;',
  '\tflex: none;',
  '\tgap: 6px;',
  '\theight: 28px;',
  '\tpadding: 0 10px;',
  '\tborder-radius: 999px;',
  '\tbackground: none;',
  '\tbox-shadow: inset 0 0 0 1px var(--l2);',
  '\tfont: 500 12px/1 var(--sans);',
  '\tcolor: var(--t2);',
  '\twhite-space: nowrap;',
  '\tcursor: pointer;',
  '\ttransition: background-color 0.14s var(--ease), box-shadow 0.14s var(--ease), color 0.14s var(--ease);',
  '}',
  '.sf-dock[data-surface="omp.session"] [data-role="agent.omp.folder"]:hover {',
  '\tbackground: var(--l1);',
  '\tbox-shadow: inset 0 0 0 1px var(--l3);',
  '\tcolor: var(--t1);',
  '}',
  '.sf-dock[data-surface="omp.session"] [data-role="agent.omp.folder"] .ico {',
  '\twidth: 13px;',
  '\theight: 13px;',
  '}',
  '.sf-dock.sf-folded[data-surface="omp.session"] [data-role="agent.omp.folder-bar"] {',
  '\tdisplay: none !important;',
  '}',
  '@media (max-width: 640px) {',
  '\t.sf-dock[data-surface="omp.session"] [data-role="agent.omp.folder-bar"] {',
  '\t\theight: auto !important;',
  '\t\tmargin: 4px auto 4px !important;',
  '\t\tpadding: 0 14px !important;',
  '\t\tjustify-content: flex-start !important;',
  '\t\tpointer-events: auto !important;',
  '\t}',
  '}',
  '',
].join('\n'));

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
const out = parts.join('\n\n') + '\n';
writeFileSync(join(dir, 'chat.css'), out, 'utf8');
console.log('Generated chat.css:', out.length, 'bytes');

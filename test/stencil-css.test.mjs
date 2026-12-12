import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const rootDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");

function findNestedHas(source) {
	const hits = [];
	const needle = ":has(";
	let idx = source.indexOf(needle);
	while (idx !== -1) {
		let depth = 1;
		let i = idx + needle.length;
		while (i < source.length && depth > 0) {
			if (source.startsWith(needle, i)) {
				hits.push(source.slice(idx, Math.min(source.length, i + 40)));
				break;
			}
			if (source[i] === "(") depth += 1;
			else if (source[i] === ")") depth -= 1;
			i += 1;
		}
		idx = source.indexOf(needle, idx + needle.length);
	}
	return hits;
}

test("Stencil CSS sheets avoid nested :has(), root html/body :has(), and color-mix currentColor", () => {
	const luau = fs.readFileSync(path.join(rootDir, "window.luau"), "utf8");
	const chatCss = fs.readFileSync(path.join(rootDir, "chat.css"), "utf8");
	const railMatch = luau.match(/local SIDEBAR_RAIL_CSS = \[\[\r?\n([\s\S]*?)\r?\n\]\]/);
	assert.ok(railMatch, "SIDEBAR_RAIL_CSS block must exist in window.luau");
	const railCss = railMatch[1];

	assert.deepEqual(findNestedHas(railCss), [], "Stencil rejects :has() inside :has() and drops the whole rule");
	assert.deepEqual(findNestedHas(chatCss), [], "chat.css must not nest :has() inside :has()");

	assert.equal(/html[^\s,{]*:has\(/i.test(railCss), false, "must not attach :has() to html root");
	assert.equal(/body[^\s,{]*:has\(/i.test(railCss), false, "must not attach :has() to body root");

	assert.equal(/color-mix\([^;{}]*currentColor/i.test(chatCss), false, "Stencil rejects currentColor inside color-mix()");
	assert.equal(/color-mix\([^;{}]*currentColor/i.test(railCss), false, "Stencil rejects currentColor inside color-mix()");
	assert.ok(Buffer.byteLength(chatCss, "utf8") < 256 * 1024, "chat.css must stay under Tern 256 KiB manifest style limit");
	const selectorHeaders = chatCss.replace(/\/\*[\s\S]*?\*\//g, "").replace(/\{[^{}]*\}/g, "{}");
	assert.equal(/\s~\s/.test(selectorHeaders), false, "Stencil rejects subsequent-sibling ~ combinator");
	assert.equal(/\[class[*^$|~]?=/.test(chatCss), false, "Stencil stores classes in a typed list, not an HTML class string attribute");

	assert.match(railCss, /html\.tabs-v\.tabs-auto\.tn-vt-out #sidebar/);
	assert.match(railCss, /html\.tabs-v\.tabs-auto #sidebar:is\(:hover, :focus-within\)/);
	assert.match(railCss, /\.tb-in > \.tb-lead\s*\{\s*display:\s*contents !important;/);
	assert.match(railCss, /\.tb-in > :not\(\.tn-peers\):not\(\.tb-lead\)/);
	assert.equal(/\.tb-in > \.tn-session-tab/.test(railCss), false, "must match .tn-session-tab inside .tb-lead wrapper");
});

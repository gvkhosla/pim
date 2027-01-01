// The page of Pim's diagram renderer: Pele draws a ```mermaid block's source to SVG, the way Pi Roam's page draws it,
// and answers an error (so the app keeps the source as code) for what it can't draw or won't show.

import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { it } from "node:test";
import { createContext, runInContext } from "node:vm";

const dir = new URL("../app/Sources/Diagrams/", import.meta.url);

/** The renderer page's scripts, run as WKWebView runs them: Pele, then the page's own `pimDiagram`. */
function page(): { pimDiagram(source: string, maxWidth?: number): string } {
	const context = createContext({ console });
	runInContext(readFileSync(new URL("pele.global.js", dir), "utf8"), context);
	runInContext(readFileSync(new URL("diagram-renderer.js", dir), "utf8"), context);
	return context as unknown as { pimDiagram(source: string, maxWidth?: number): string };
}

const renderer = page();
type Drawn = { svg: string; width: number; height: number; type: string; error?: undefined };
type Refused = { error: string; svg?: undefined };

function draw(source: string, maxWidth = 0): Drawn | Refused {
	return JSON.parse(renderer.pimDiagram(source, maxWidth));
}

it("draws the kinds of Mermaid Pi Roam's page draws", () => {
	const flow = draw("flowchart TD\n  A[Start] --> B{Ok?}");
	assert.equal(flow.type, "flowchart");
	assert.match(flow.svg, /^<svg xmlns="http:\/\/www.w3.org\/2000\/svg" class="pele pele-flowchart"/);
	assert.ok(flow.width > 0 && flow.height > 0);
	assert.doesNotMatch(flow.svg, /<script/i);

	const sequence = draw("sequenceDiagram\n  Alice->>Bob: Hi");
	assert.equal(sequence.type, "sequence");
	assert.match(sequence.svg, /Hi/);

	const pie = draw('pie title Pets\n  "Dogs": 386\n  "Cats": 85');
	assert.equal(pie.type, "pie");
});

it("draws a drawing wider than its column again to fit it", () => {
	const wide = "flowchart LR\n  A[Start] --> B[Middle] --> C[Finish] --> D[Later]";
	const natural = draw(wide);
	const fitted = draw(wide, 300);
	assert.ok(natural.width > 300, `natural width ${natural.width} should be wider than the column`);
	assert.ok(fitted.width <= 300, `fitted width ${fitted.width} should fit the column`);
	assert.ok(fitted.svg.startsWith("<svg "));
});

it("retries once with the repairs Pi Roam makes for model-written Mermaid", () => {
	// No `graph TD` line: the arrows make it a flowchart.
	const bare = draw("A[Start] --> B[End]");
	assert.equal(bare.type, "flowchart");

	// A pipe edge label with brackets in it: quoted, it parses.
	const pipe = draw("flowchart TD\n  A -->|open [Details]| B");
	assert.equal(pipe.type, "flowchart");
	assert.match(pipe.svg, /open \[Details\]/);
});

it("refuses what it can't draw or shouldn't show, so the source stays as code", () => {
	const plain = draw("not a diagram");
	assert.equal(typeof plain.error, "string");

	const empty = draw("");
	assert.equal(typeof empty.error, "string");

	// Whatever Pele made of a label with a script in it, no script reaches the app.
	const script = draw('graph TD\n  A["<script>alert(1)</script>"] --> B');
	assert.doesNotMatch(script.svg ?? "", /<script/i);
});

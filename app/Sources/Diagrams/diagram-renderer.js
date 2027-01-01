// The script inside Pim's diagram renderer: Pele (`pele.global.js`, the Mermaid-to-SVG renderer Pi Roam's own page
// draws with) turns the source of a ```mermaid block into SVG, which the app shows in a web view of its own. It runs in
// the app's JavaScriptCore context, with no page and no network.
//
// It does what Pi Roam's page does with a diagram, no more: a source that is not a diagram (or that draws something
// unsafe) is answered with `{ error }` so the app shows the source as code, and a source that fails is tried once more
// with the same two repairs Pi Roam's genui plugin makes for model-written Mermaid (a missing `graph TD` line, a pipe
// edge label with brackets in it).
(function (root) {
	"use strict";

	// As `@earendil-works/elanor-markdown` draws Mermaid for Pi Roam's page: 14px, links to the web, no pictures.
	var OPTIONS = {
		fontSize: 14,
		linkSchemes: ["http", "https", "mailto"],
		images: false,
		fontFamily: "-apple-system",
		fontFamilyMono: "ui-monospace",
	};

	// An SVG the renderer should never have made: Pele escapes labels and links, and this checks after it.
	var UNSAFE = /<script|<foreignObject|<iframe|[\s"']on[a-z]+\s*=|javascript:/i;

	// Flowchart arrows. The lookahead keeps a sequence diagram's `-->>` message from passing as one.
	var ARROW = /-->(?!>)|==>|-\.->/;

	/**
	 * A source that omits its type line (`A --> B` alone) has no kind for Pele to detect. The commonest such source is
	 * a flowchart without `graph TD`: give it that line; anything else is left alone rather than guessed at.
	 */
	function ensureFlowchartKind(source) {
		var trimmed = source.trim();
		var kind = /^[A-Za-z]+/.exec(trimmed);
		if (kind && (kind[0] === "graph" || kind[0] === "flowchart")) return source;
		return ARROW.test(trimmed) ? "graph TD\n" + trimmed : source;
	}

	/**
	 * A pipe edge label that holds a bracket or an @ (as in `A -->|open [Details]| B`) is read as node syntax and fails
	 * to parse; quoting the label draws it as written.
	 */
	function repairPipeLabels(source) {
		return source.replace(/\|([^|\n"]*[\[\]@][^|\n"]*)\|/g, function (_, label) {
			return '|"' + label.trim() + '"|';
		});
	}

	/** One draw of `source`, fitted to `maxWidth` points when it is wider than that column; `{ error }` when it fails. */
	function draw(source, maxWidth) {
		try {
			var drawn = root.pele.render(source, OPTIONS);
			if (maxWidth > 0 && drawn.width > maxWidth) {
				drawn = root.pele.render(source, Object.assign({}, OPTIONS, { maxWidth: Math.floor(maxWidth) }));
			}
			if (typeof drawn.svg !== "string" || drawn.svg === "") return { error: "Pele drew nothing" };
			if (UNSAFE.test(drawn.svg)) return { error: "The drawing was refused" };
			return { svg: drawn.svg, width: drawn.width, height: drawn.height, type: drawn.type };
		} catch (error) {
			return { error: String(error && error.message ? error.message : error) };
		}
	}

	/**
	 * The source drawn as SVG, or why it could not be: `{ svg, width, height, type }` or `{ error }` as JSON, which is
	 * what the app reads back from `callAsyncJavaScript`.
	 */
	function pimDiagram(source, maxWidth) {
		var text = typeof source === "string" ? source : "";
		var declared = ensureFlowchartKind(text);
		var drawn = draw(declared, maxWidth);
		if (drawn.error) {
			var repaired = repairPipeLabels(declared);
			if (repaired !== declared) drawn = draw(repaired, maxWidth);
		}
		return JSON.stringify(drawn);
	}

	root.pimDiagram = pimDiagram;
})(typeof globalThis !== "undefined" ? globalThis : this);

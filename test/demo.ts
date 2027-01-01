// A throwaway Pi with sample sessions and a scripted model, for the app in the simulator. It writes a one-time sign-in
// link to the file named by its argument, and a fresh one at each SIGUSR2. SIGTERM ends it.
import { cp, mkdtemp, readdir, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { BACKGROUND_CONTEXT as context, until, Workspace, type WorkspaceId, withTicks } from "@earendil-works/pi-roam/v1";
import { Project } from "@earendil-works/pi-roam/v1/coding";
import { makeWorkspace, OneThing, Things } from "@earendil-works/pi-roam/v1/server";
import { DocumentKind } from "@earendil-works/pi-roam/v1/markdown-documents";
import { SessionDefaultsKind } from "@earendil-works/pi-roam/v1/sessions";
import { MySignIns } from "@earendil-works/pi-roam/v1/sign-in";
import { callAnswer, ids, owner as machineOwner, TEST_MODEL_PROVIDER, testModelProvider, testServer, within } from "@earendil-works/pi-roam/v1/testing";
const src = fileURLToPath(new URL("../", import.meta.url));
const linkFile = process.argv[2] ?? "link.txt";
const plugin = await mkdtemp(join(tmpdir(), "ios-demo-"));
for (const n of await readdir(src)) if (/\.(ts|json)$/.test(n)) await cp(join(src, n), join(plugin, n));
const t = await testServer({ plugins: [plugin, TEST_MODEL_PROVIDER] }, context);
const owner = await machineOwner(t, context);
const client = await t.client(owner, context);
const pi = await t.host.root(async (ctx) => (await ctx.get(Things, {})).pi({}, ctx), context);
const md = "The bed plan is ready. Three beds fit along the south wall, with a path between them.\n\n## Order of work\n\n1. **Dig the edges** before the frost\n2. Fill with compost\n3. Plant garlic, then `mulch` it\n\n```sh\nls beds/ && cat plan.md\n```\n\nThe spacing is in the plan. Shall I order the timber?\n\n```mermaid\nflowchart LR\n  Dig[Dig the edges] --> Compost[Fill with compost] --> Plant[Plant garlic] --> Mulch[Mulch it]\n```";
/** Sessions made from now on run on a model answering `answers`, one per request, the last again and again. */
async function script(answers: readonly string[]) {
	const provider = await testModelProvider(t, { workspace: pi, by: owner, script: answers }, context);
	const one = await t.host.get(OneThing, { kind: SessionDefaultsKind.name }, context);
	const defaults = await until(one.thing, (id) => id !== "", within("defaults", context));
	await client.root(async (ctx) => {
		const ref = await ctx.get(SessionDefaultsKind.contract, { workspace: pi, thing: ids.thing(defaults, SessionDefaultsKind) });
		await withTicks(ref, "edit")!.setFields({ model: { provider, model: ids.model("faux-1"), thinking: "off" } }, ctx);
	}, context);
}
const plain = [callAnswer("bash", { command: "ls -la ~/garden" }), callAnswer("bash", { command: "echo 'three beds' > plan.md" }), md];
await script(plain);
const token = t.token(owner);
const post = async (path: string, body: unknown) => { const r = await fetch(`http://127.0.0.1:${t.port}/x/khosla.ios/${path}`, { method: "POST", headers: { authorization: `Bearer ${token}`, "content-type": "application/json" }, body: JSON.stringify(body) }); if (!r.ok) console.log(path, r.status, await r.text()); return r.json(); };
const project = (name: string) => t.host.root(async (ctx) => (await makeWorkspace(await ctx.get(Things, {}), Project, { workspace: pi, name, input: { folder: ids.folder(plugin) }, by: { kind: "person", person: owner.person } }, ctx)).workspace, context);
const [garden, , site] = [await project("Garden"), await project("Family"), await project("Website")];
let n = 0;
const ask = async (place: string | undefined, text: string) => (await post("sessions", { ...(place ? { place } : {}), text, requestId: `d${n++}` })).id;
const first = await ask(garden, "Plan the raised beds");
await ask(garden, "Order seeds for spring");
await ask(site, "Fix the header on small phones");
await ask(undefined, "Should the shed have a window, and which way should it face?");
await ask(site, "Write the launch note");
await new Promise((r) => setTimeout(r, 5000));
await post(`sessions/${first}/read`, { at: 1 });
const document = (workspace: string, name: string, markdown: string) =>
	client.root(async (ctx) => {
		const make = withTicks(await ctx.get(Workspace, { workspace: workspace as WorkspaceId }), "make")!;
		await make.makeThing({ kind: DocumentKind.name, name, input: { markdown } }, ctx);
	}, context);
await document(
	first,
	"Raised beds",
	"Three beds along the south wall, planted by **April**.\n\n## Steps\n\n- [x] Measure the wall\n- [ ] Order the timber\n  - [ ] Pick larch or oak\n- [ ] Fill with compost\n\n## Cost\n\n| Item | Amount | Price |\n| --- | --- | --- |\n| Larch boards | 12 | 180 € |\n| Compost | 1.5 m³ | 95 € |\n",
);
await document(garden, "What grows where", "Garlic by the wall, beans on the fence.");
// A question, a session at work with subagents, and last the plain script again for what the tests start.
const question = 'return await tools.pi__things__workspace__ask({ question: "Which hotel should I hold?", choices: ["Hotel Altstadt, 140 € (recommended)", "Pension Nossek, 95 €"], why: "Both are free on those dates." });';
await script([callAnswer("codemode", { code: question }), "I found two hotels and asked you which to hold.", "Held until tomorrow."]);
await ask(undefined, "A weekend in Vienna");
const spawn = ["Prices", "Reviews", "Test runs"]
	.map((name) => `await tools.pi__subagents__tools__spawn({ name: "${name}", task: "Look at the ${name}" });`)
	.join("\n");
await script([callAnswer("codemode", { code: spawn }), callAnswer("bash", { command: "sleep 900" })]);
// A project keeps the model it was made with: this one is made now.
await ask(await project("Shop"), "Compare three shop systems");
await new Promise((r) => setTimeout(r, 4000));
await script(plain);
const link = async () => (await client.root(async (ctx) => (await ctx.get(MySignIns, {})).linkDevice({ origin: `http://127.0.0.1:${t.port}` }, ctx), context)).url;
await writeFile(linkFile, await link());
console.log("ready", t.port, first, t.errors);
process.on("SIGUSR2", async () => { await writeFile(linkFile, await link()); });
process.on("SIGTERM", async () => { await t.close(context); process.exit(0); });
setInterval(() => {}, 1e6);

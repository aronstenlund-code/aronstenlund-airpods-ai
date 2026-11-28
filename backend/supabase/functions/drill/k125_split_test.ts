// K125 (2) (D276): notes are split into parts in code, the same way as the app (A171, testdata/notes/k125-split-cases.json).
// An edited part changes only its own text, so only its audio is made again (one file per part, hashed, D144/D213).
import { assertEquals } from "jsr:@std/assert@1.0.8";
import { notesParts } from "./notes.ts";

const fixture = JSON.parse(Deno.readTextFileSync(new URL("../../../../testdata/notes/k125-split-cases.json", import.meta.url))) as {
  cases: { id: string; why: string; text: string; parts: { kind: string; text: string }[] }[];
};

for (const c of fixture.cases) {
  Deno.test(`K125 split ${c.id}: ${c.why}`, () => assertEquals(notesParts(c.text).parts, c.parts));
}

Deno.test("K125 split: editing one paragraph leaves every other part exactly as it was", () => {
  const a = "Cellen\nCellkärnan styr cellen.\n\nMitokondrien gör energi.\n\nVäxter har cellvägg.";
  const b = a.replace("Mitokondrien gör energi.", "Mitokondrien gör energi åt cellen (ATP).");
  const pa = notesParts(a).parts, pb = notesParts(b).parts;
  assertEquals(pa.length, pb.length);
  assertEquals(pa.filter((p, i) => p.text !== pb[i].text).map((p) => p.text), ["Mitokondrien gör energi."]);
});

Deno.test("K125 split: a long paragraph is split at sentence ends; the limits hold", () => {
  const s = "Det här är en mening om celler som är ganska lång för att fylla ut stycket ordentligt. ";
  const { parts, chars, truncated } = notesParts(s.repeat(40));
  assertEquals(parts.every((p) => p.text.length <= 1500 && /\.$/.test(p.text)), true);
  assertEquals(parts.length > 1, true);
  assertEquals(truncated, false);
  assertEquals(chars, parts.reduce((n, p) => n + p.text.length, 0));
  assertEquals(notesParts("Ord. ".repeat(10_000)).truncated, true);
});

Deno.test("K125 split: POST /drill split_text answers the parts without a model call or credits", async () => {
  const { createDrillHandler } = await import("./handler.ts");
  const h = createDrillHandler({ authenticate: () => Promise.resolve({ id: "u-split", isAnonymous: false }) } as never);
  const r = await h(new Request("http://x/drill", { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ action: "split_text", text: "Cellen\n- Kärnan styr\n- Mitokondrien gör energi" }) }));
  assertEquals(r.status, 200);
  const j = await r.json();
  assertEquals(j.parts, [{ kind: "heading", text: "Cellen" }, { kind: "para", text: "Kärnan styr. Mitokondrien gör energi." }]);
  assertEquals([j.chars, j.truncated, j.rules], [43, false, 1]);
});

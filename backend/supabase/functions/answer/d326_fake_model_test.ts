// D326 (2), Oscar's D323 H2: test traffic (`x-earmind-test`) gets a fake model, as D180 does for ElevenLabs: fixed
// answers in each caller's format, so the app's flows still work in tests, and NEVER a call to Anthropic. A guard
// logs an alarm and refuses if a test request still reaches the real provider. Kevin's at most 3 control calls
// (D300) carry their own tag (`kevin-d300-real`) and run by hand only. Fake Anthropic only (injected fetch).
import { assert, assertEquals, assertRejects } from "jsr:@std/assert@1.0.8";
import { AnthropicProvider } from "./llm/anthropic.ts";
import { FakeTestModel, realModelAllowed, TestAwareProvider, TestModelError } from "./llm/fake.ts";
import { runWithTest, testTag } from "../_shared/testmode.ts";
import { withCors } from "../_shared/cors.ts";
import { currentTest } from "../_shared/testmode.ts";
import { createExamHandler } from "../exam/handler.ts";
import { MemoryRateLimiter } from "../_shared/ratelimit.ts";
import type { LLMProvider, LLMRequest } from "./llm/types.ts";

const cfg = { apiKey: "sk-test", model: "claude-haiku-5-5", effort: "low" as const, disableThinking: true };
function countingFetch() {
  const seen: string[] = [];
  const f = ((u: string) => {
    seen.push(String(u));
    const sse = [{ type: "message_start", message: { usage: { input_tokens: 1, output_tokens: 1 } } },
      { type: "content_block_start", index: 0, content_block: { type: "text", text: "" } },
      { type: "content_block_delta", index: 0, delta: { type: "text_delta", text: "riktigt" } }, { type: "message_stop" }];
    return Promise.resolve(new Response(sse.map((e) => `event: x\ndata: ${JSON.stringify(e)}\n\n`).join(""),
      { status: 200, headers: { "content-type": "text/event-stream" } }));
  }) as typeof fetch;
  return { f, seen };
}
const header = (h: string) => ({ test: true, reason: "header" as const, userId: "u", tag: testTag(h), header: h });
async function text(p: LLMProvider, req: LLMRequest): Promise<string> {
  let t = "";
  for await (const c of p.stream(req)) if (c.type === "text") t += c.text;
  return t;
}

Deno.test("D326: a test request gets the fake model; Anthropic is never called", async () => {
  const { f, seen } = countingFetch();
  const p = new TestAwareProvider(new AnthropicProvider(cfg, f));
  const t = await runWithTest(header("toby-t24"), () => text(p, { system: "S", user: "U", maxTokens: 50 }));
  assert(t.length > 0);
  assertEquals(seen, []);
  // no test: the real provider as before
  assertEquals(await text(p, { system: "S", user: "U", maxTokens: 50 }), "riktigt");
  assertEquals(seen.length, 1);
});

Deno.test("D326: only Kevin's D300 tag reaches the real model from a test request", async () => {
  const { f, seen } = countingFetch();
  const p = new TestAwareProvider(new AnthropicProvider(cfg, f));
  assertEquals(realModelAllowed("kevin-d300-real"), true);
  assertEquals(realModelAllowed("toby-t24 real"), false);
  assertEquals(realModelAllowed("live-eval live-eval-real"), true, "D327: the hand-run eval");
  assertEquals(realModelAllowed("live-eval"), false);
  assertEquals(await runWithTest(header("kevin-d300-real"), () => text(p, { system: "S", user: "U", maxTokens: 5 })), "riktigt");
  assertEquals(seen.length, 1);
});

Deno.test("D326 guard: a test request that reaches the real provider directly is refused and logged as an alarm", async () => {
  const { f, seen } = countingFetch();
  const logs: string[] = [];
  const orig = console.error;
  console.error = (...a: unknown[]) => logs.push(a.join(" "));
  try {
    await assertRejects(() => runWithTest(header("oscar-qa"), () => text(new AnthropicProvider(cfg, f), { system: "S", user: "U", maxTokens: 5 })), TestModelError);
  } finally {
    console.error = orig;
  }
  assertEquals(seen, [], "nothing left the server");
  assert(logs.some((l) => l.includes("ALARM anthropic_blocked_test")), logs.join("|"));
});

Deno.test("D326: withCors carries the test header into the request's context (every function that calls the model)", async () => {
  const h = withCors(() => Promise.resolve(new Response(JSON.stringify(currentTest() ?? null))));
  const on = await (await h(new Request("http://x/help", { method: "POST", headers: { "x-earmind-test": "toby-t24" } }))).json();
  assertEquals([on.test, on.reason, on.tag], [true, "header", "toby-t24"]);
  assertEquals(await (await h(new Request("http://x/help", { method: "POST" }))).json(), null, "no header: no context");
});

Deno.test("D326 fake formats: crisis check 'nej', help JSON, the exam's JSON steps", async () => {
  const m = new FakeTestModel();
  const { CRISIS_CHECK_PROMPT } = await import("./crisis.ts");
  assertEquals(await text(m, { system: CRISIS_CHECK_PROMPT, user: "<utterance>x</utterance>", maxTokens: 5 }), "nej");
  const { SYSTEM_PROMPT_HELP } = await import("../help/handler.ts");
  const { parseHelp } = await import("../help/handler.ts");
  const help = await text(m, { system: SYSTEM_PROMPT_HELP, user: "<fråga>Hur delar jag ett prov med en kompis?</fråga>", maxTokens: 500 });
  assertEquals(JSON.parse(help).in_scope, true);
  // scripts/d326-live.py looks for exactly this answer after the deploy
  assertEquals(parseHelp(help, "sv"), { in_scope: true, answer: "Det här är ett testsvar från hjälpen." });
  const qs = JSON.stringify([{ id: "q1", question: "Vad är A?" }, { id: "q2", question: "Varför B?" }]);
  const { SYSTEM_PROMPT_DRILL_ANSWERS, SYSTEM_PROMPT_DRILL_SHORTEN, SYSTEM_PROMPT_DRILL_REFILL } = await import("../exam/drill.ts");
  const a = JSON.parse(await text(m, { system: SYSTEM_PROMPT_DRILL_ANSWERS, user: `<questions>${qs}</questions>`, maxTokens: 900 }));
  assertEquals(a.answers.map((x: { id: string }) => x.id), ["q1", "q2"]);
  const s = JSON.parse(await text(m, { system: SYSTEM_PROMPT_DRILL_SHORTEN, user: `<questions>${JSON.stringify([{ i: 0, q: "Vad är A?" }])}</questions>`, maxTokens: 300 }));
  assertEquals(s.questions, [{ i: 0, q: "Vad är A?" }], "the questions as they were");
  assertEquals(JSON.parse(await text(m, { system: SYSTEM_PROMPT_DRILL_REFILL, user: "<count>2</count>", maxTokens: 300 })).questions.length, 2);
  assertEquals(await text(m, { system: "Something else", user: "x", maxTokens: 50 }), "Det här är ett testsvar.");
});

Deno.test("D326: Nytt prov from a text works end to end on the fake model, with zero Anthropic calls", async () => {
  const { f, seen } = countingFetch();
  const h = createExamHandler({
    authenticate: () => Promise.resolve({ id: "u1", isAnonymous: true }),
    rateLimiter: new MemoryRateLimiter(),
    provider: new TestAwareProvider(new AnthropicProvider(cfg, f)),
  });
  const r = await runWithTest(header("toby-t24"), () =>
    h(new Request("http://x/exam", { method: "POST", headers: { "content-type": "application/json", "x-forwarded-for": "1.2.3.4", "x-earmind-test": "toby-t24" },
      body: JSON.stringify({ action: "drill", text: "Fotosyntes sker i kloroplasterna. Klorofyll fångar ljusenergi. (testmaterial)", grade: "åk 8", long_words: 70 }) })));
  assertEquals(r.status, 200);
  const j = await r.json();
  assert(j.items.length >= 3, `items: ${j.items?.length}`);
  for (const it of j.items) assert(it.short && it.long.startsWith(it.short), it.id);
  assertEquals(seen, [], "no request to Anthropic");
});

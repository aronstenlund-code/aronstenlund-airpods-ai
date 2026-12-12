// Oscar 2026-12-12 18:38 (reports/qa/2026-12-12-1838-oscar-d326-d327.md), fynd 1 and 2, before the new Anthropic key:
// (1) help, my-answers, study-cards, study-profile and memory run inside withTestMode (`withModelTest`, the same
//     composition their index.ts uses), and a test request never reaches Anthropic in any of them;
// (2) a test account (D308: app_metadata.test, the "account" reason) without the header gets the fake model too,
//     in these five and, through withCors, in answer and exam.
// Fake Anthropic only (injected fetch): no request leaves the test.
import { assert, assertEquals } from "jsr:@std/assert@1.0.8";
import { withCors, withModelTest } from "./cors.ts";
import { currentTest, setCiRangesForTest } from "./testmode.ts";
import { MemoryRateLimiter } from "./ratelimit.ts";
import { AnthropicProvider } from "../answer/llm/anthropic.ts";
import { TestAwareProvider } from "../answer/llm/fake.ts";
import { createHelpHandler } from "../help/handler.ts";
import { createMyAnswersHandler } from "../my-answers/handler.ts";
import { createCardsHandler } from "../study-cards/handler.ts";
import { createProfileHandler } from "../study-profile/handler.ts";
import { createMemoryHandler } from "../memory/handler.ts";

setCiRangesForTest(["10.0.0.0/8"]); // no request to api.github.com from withTestMode

function anthropic() {
  const seen: string[] = [];
  const f = ((u: string) => {
    seen.push(String(u));
    const sse = [{ type: "message_start", message: { usage: { input_tokens: 1, output_tokens: 1 } } },
      { type: "content_block_start", index: 0, content_block: { type: "text", text: "" } },
      { type: "content_block_delta", index: 0, delta: { type: "text_delta", text: "{}" } }, { type: "message_stop" }];
    return Promise.resolve(new Response(sse.map((e) => `event: x\ndata: ${JSON.stringify(e)}\n\n`).join(""),
      { status: 200, headers: { "content-type": "text/event-stream" } }));
  }) as typeof fetch;
  const provider = new TestAwareProvider(new AnthropicProvider({ apiKey: "sk-test", model: "claude-haiku-5-5", effort: "low", disableThinking: true }, f));
  return { provider, seen };
}
const base = () => ({ authenticate: () => Promise.resolve({ id: "u1", isAnonymous: true }), rateLimiter: new MemoryRateLimiter() });
const b64 = (o: unknown) => btoa(JSON.stringify(o)).replace(/=+$/, "");
const testAccountJwt = `Bearer x.${b64({ sub: "u1", app_metadata: { test: true } })}.sig`;
const userJwt = `Bearer x.${b64({ sub: "u1" })}.sig`;
const APP_UA = "EarMind/1.0 CFNetwork/3826 Darwin/25.0.0"; // not a script: a real user unless the header or the account says test

const FIVE: { fn: string; make: (p: TestAwareProvider) => (req: Request) => Promise<Response>; body: unknown }[] = [
  { fn: "help", body: { question: "Hur delar jag ett prov med en kompis?" },
    make: (provider) => createHelpHandler({ ...base(), provider, useQuota: () => Promise.resolve({ ok: true, used: 0, lim: 1500 }) }) },
  { fn: "my-answers", body: { action: "suggest", q: "vad är fotosyntes" }, make: (provider) => createMyAnswersHandler({ ...base(), provider }) },
  { fn: "study-cards", body: { summary: "Vi gick igenom fotosyntesen i kloroplasterna.", cards: 2 }, make: (provider) => createCardsHandler({ ...base(), provider }) },
  { fn: "study-profile", body: { text: "jag går i åk 9 och ska ha prov i biologi på fredag" }, make: (provider) => createProfileHandler({ ...base(), provider }) },
  { fn: "memory", body: { turn: { q: "jag har kemiprov på fredag", a: "Lycka till!" }, memories: [] }, make: (provider) => createMemoryHandler({ ...base(), provider }) },
];

for (const { fn, make, body } of FIVE) {
  const call = async (headers: Record<string, string>) => {
    const { provider, seen } = anthropic();
    const h = withModelTest(fn, make(provider));
    const r = await h(new Request(`http://x/${fn}`, { method: "POST", headers: { "content-type": "application/json", "x-forwarded-for": "1.2.3.4", "user-agent": APP_UA, ...headers }, body: JSON.stringify(body) }));
    const text = await r.text();
    if (Deno.env.get("SHOW")) console.log(fn, r.status, text.slice(0, 200));
    return { status: r.status, seen, text };
  };
  Deno.test(`Oscar fynd 1: ${fn} – a request with x-earmind-test never reaches Anthropic`, async () => {
    const r = await call({ authorization: userJwt, "x-earmind-test": "oscar-qa" });
    assertEquals(r.seen, [], `${fn}: status ${r.status}`);
    assertEquals(r.status, 200, `${fn}: the fake model's answer works (scripts/d326-live.py checks the same live): ${r.text.slice(0, 160)}`);
  });
  Deno.test(`Oscar fynd 2: ${fn} – a test account (D308) without the header never reaches Anthropic`, async () => {
    const r = await call({ authorization: testAccountJwt });
    assertEquals(r.seen, [], `${fn}: status ${r.status}`);
  });
  Deno.test(`${fn} – a real user still reaches the model (the wiring is live)`, async () => {
    const r = await call({ authorization: userJwt });
    assertEquals(r.seen.length >= 1, true, `${fn}: status ${r.status}`);
  });
}

Deno.test("Oscar fynd 2: withCors gives a test account (no header) the account context (answer and exam)", async () => {
  const h = withCors(() => Promise.resolve(new Response(JSON.stringify(currentTest() ?? null))));
  const on = await (await h(new Request("http://x/answer", { method: "POST", headers: { authorization: testAccountJwt } }))).json();
  assertEquals([on.test, on.reason, on.userId], [true, "account", "u1"]);
  assert((await (await h(new Request("http://x/answer", { method: "POST", headers: { authorization: userJwt } }))).json()) === null);
});

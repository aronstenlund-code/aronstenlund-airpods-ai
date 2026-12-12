// D323 (Aron saves API credits): a hard ceiling in the provider itself, so a bug in any caller's max_tokens sum (or a
// longer input than its own limit expected) can never send a large request. Fake Anthropic only (injected fetch).
import { assertEquals } from "jsr:@std/assert@1.0.8";
import { AnthropicProvider, MAX_OUTPUT_TOKENS, THINK_EXTRA_TOKENS } from "./llm/anthropic.ts";

const cfg = { apiKey: "sk-test", model: "claude-haiku-5-5", effort: "low" as const, disableThinking: true };
const sse = () => new Response(
  [{ type: "message_start", message: { usage: { input_tokens: 1, output_tokens: 1 } } }, { type: "message_stop" }]
    .map((e) => `event: x\ndata: ${JSON.stringify(e)}\n\n`).join(""),
  { status: 200, headers: { "content-type": "text/event-stream" } },
);
async function sent(req: { maxTokens: number; think?: boolean }): Promise<number> {
  let body: { max_tokens: number } | undefined;
  const f = ((_u: string, init: RequestInit) => (body = JSON.parse(init.body as string), Promise.resolve(sse()))) as typeof fetch;
  for await (const _ of new AnthropicProvider(cfg, f).stream({ system: "S", user: "U", ...req })) { /* drain */ }
  return body!.max_tokens;
}

Deno.test("D323: max_tokens is sent as asked up to the ceiling (8 000, the largest any caller uses)", async () => {
  assertEquals(MAX_OUTPUT_TOKENS, 8000);
  assertEquals(await sent({ maxTokens: 256 }), 256);
  assertEquals(await sent({ maxTokens: 8000 }), 8000);
});

Deno.test("D323: a bug asking for more is cut to the ceiling; thinking keeps its fixed room on top", async () => {
  assertEquals(await sent({ maxTokens: 120_000 }), MAX_OUTPUT_TOKENS);
  assertEquals(await sent({ maxTokens: 120_000, think: true }), MAX_OUTPUT_TOKENS + THINK_EXTRA_TOKENS);
  assertEquals(await sent({ maxTokens: 800, think: true }), 800 + THINK_EXTRA_TOKENS);
  assertEquals(await sent({ maxTokens: Number.NaN }), MAX_OUTPUT_TOKENS, "a broken sum is not sent as NaN");
  assertEquals(await sent({ maxTokens: -5 }), 1, "never below 1");
});

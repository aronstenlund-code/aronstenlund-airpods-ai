import { currentTest } from "../../_shared/testmode.ts";
import { MockProvider } from "./mock.ts";
import type { LLMChunk, LLMProvider, LLMRequest } from "./types.ts";

/**
 * D326 (2), Oscar's D323 H2: test traffic (`x-earmind-test`) never reaches Anthropic, as D180 does for ElevenLabs.
 * `TestAwareProvider` answers a test request with `FakeTestModel`; `AnthropicProvider.stream` refuses one that still
 * gets there (`blockTestCall`: logs `ALARM anthropic_blocked_test`, throws `TestModelError`, no request leaves).
 *
 * The fake answers each caller in the format it parses, so the app's flows still work in tests (Toby's T24 "Nytt
 * prov", the help, the crisis check); every other prompt gets the fixed "Det här är ett testsvar.". Prompts are matched
 * on their own wording (no imports: the functions' prompt files import this provider).
 *
 * Kevin's at most 3 control calls (D300) carry the word `kevin-d300-real` in x-earmind-test and are run by hand only:
 * no script, workflow or test sends that word. D327: the live eval's `live-eval-real` likewise, sent only by
 * nightly-eval.yml, which runs by hand with Aron's yes.
 */
export const REAL_MODEL_TAG = "kevin-d300-real";
/** D327 (2): the live eval against the real model, by hand with Aron's yes only (nightly-eval.yml sends it). */
export const REAL_EVAL_TAG = "live-eval-real";
export const FIXED_TEST_ANSWER = "Det här är ett testsvar.";

export function realModelAllowed(header: string | null | undefined): boolean {
  const words = (header ?? "").toLowerCase().split(/\s+/);
  return words.includes(REAL_MODEL_TAG) || words.includes(REAL_EVAL_TAG);
}

/** A request whose x-earmind-test header the model must not see (header tests only; the D300 tag excepted). */
export function blockedTest(): boolean {
  const t = currentTest();
  return t?.reason === "header" && !realModelAllowed(t.header);
}

export class TestModelError extends Error {
  constructor() {
    super("test request blocked from the real model (D326)");
    this.name = "TestModelError";
  }
}

/** The guard: called by the real provider before any request leaves the server. */
export function blockTestCall(provider: string, req: LLMRequest): void {
  if (!blockedTest()) return;
  const t = currentTest();
  console.error("ALARM anthropic_blocked_test", JSON.stringify({ provider, tag: t?.tag ?? null, system: req.system.slice(0, 60) }));
  throw new TestModelError();
}

export class TestAwareProvider implements LLMProvider {
  readonly name: string;
  readonly model: string;
  private fake = new FakeTestModel();
  constructor(readonly real: LLMProvider) {
    this.name = real.name;
    this.model = (real as { model?: string }).model ?? real.name;
  }
  stream(req: LLMRequest): AsyncIterable<LLMChunk> {
    return blockedTest() ? this.fake.stream(req) : this.real.stream(req);
  }
}

const tag = (s: string, n: string) => new RegExp(`<${n}>([\\s\\S]*?)</${n}>`).exec(s)?.[1]?.trim() ?? "";
function jsonIn(s: string, n: string): unknown[] {
  try {
    const j = JSON.parse(tag(s, n));
    return Array.isArray(j) ? j : [];
  } catch {
    return [];
  }
}
const count = (s: string, dflt: number) => Math.max(1, Math.min(40, Number(tag(s, "count")) || dflt));
const question = (n: number) => `Vad är testbegrepp ${n}?`;

export class FakeTestModel implements LLMProvider {
  readonly name = "fake-test";
  readonly model = "fake-test-1";
  private mock = new MockProvider();

  reply(req: LLMRequest): string {
    const sys = req.system;
    const u = req.user;
    if (sys.startsWith("You check ONE utterance that a young person")) return "nej";
    if (sys.startsWith("You are the help inside the Swedish app EarMind")) {
      return JSON.stringify({ in_scope: true, answer: "Det här är ett testsvar från hjälpen." });
    }
    if (sys.includes("revision list")) {
      if (u.includes("<part>notes</part>")) return JSON.stringify({ notes: tag(u, "material").slice(0, 2000) || "Testanteckningar." });
      const from = jsonIn(u, "already_asked").length + 1;
      const n = count(u, 5);
      return JSON.stringify({
        summary: { subject: "Testämne", grade: "åk 8", covers: "Testmaterial." },
        questions_possible: n,
        questions: Array.from({ length: n }, (_, k) => question(from + k)),
      });
    }
    if (sys.startsWith("You write the answers")) {
      const answers = (jsonIn(u, "questions") as { id?: unknown }[]).map((q) => ({
        id: String(q?.id ?? ""),
        short: "Det är ett påhittat begrepp för tester.",
        rest: "Svaret kommer från låtsasmodellen.",
      }));
      return JSON.stringify({ answers });
    }
    if (sys.startsWith("You check the finished list of questions")) return JSON.stringify({ questions: [], sources: [] });
    if (sys.startsWith("You check exam questions")) return JSON.stringify({ questions: jsonIn(u, "questions") });
    if (sys.startsWith("You write extra questions")) {
      const from = 100 + jsonIn(u, "kept").length;
      return JSON.stringify({ questions: Array.from({ length: count(u, 1) }, (_, k) => question(from + k)) });
    }
    return FIXED_TEST_ANSWER;
  }

  async *stream(req: LLMRequest): AsyncIterable<LLMChunk> {
    // /answer's own wire protocol (JSON header, then the answer) when the prompt has <mode>
    if (req.user.includes("<mode>")) {
      yield* this.mock.stream(req);
      return;
    }
    const text = this.reply(req);
    yield { type: "usage", inputTokens: 0, outputTokens: 0 };
    yield { type: "text", text };
    yield { type: "usage", outputTokens: 0, stopReason: "end_turn" };
  }
}

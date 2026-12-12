// Toby 2 dec 19:30 / Deangelo D308 (2): T24's first exam needs more than a new account's 1 500 credits. The word
// "credits" in x-earmind-test gives a test account TEST_CREDITS for the wallet, on the server, without a purchase –
// but ONLY from GitHub Actions (the platform's x-forwarded-for, O100 S1b): anyone can send the header, nobody can
// fake the address. Without the word (T55 checks the exact credits) nothing changes. Nothing is charged.
import { assertEquals } from "jsr:@std/assert@1.0.8";
import { detectTest, resetCiRangesForTest, runWithTest, setCiRangesForTest, testTag, withTestMode, currentTest } from "./testmode.ts";
import { makeUseQuota, TEST_CREDITS, withTestCredits, type WalletStore } from "./wallet.ts";

const req = (h: Record<string, string>) => new Request("http://x/drill", { method: "POST", headers: { "user-agent": "Lumen/1 CFNetwork", ...h } });
const CI = "4.148.1.1", HOME = "203.0.113.7";

Deno.test("K138 detectTest: credits only with the word AND a GitHub Actions address", () => {
  setCiRangesForTest(["4.148.0.0/16"]);
  try {
    assertEquals(detectTest(req({ "x-earmind-test": "credits", "x-forwarded-for": CI })).credits, true);
    assertEquals(detectTest(req({ "x-earmind-test": "credits", "x-forwarded-for": HOME })).credits, false, "a phone sending the header gets nothing");
    assertEquals(detectTest(req({ "x-earmind-test": "1", "x-forwarded-for": CI })).credits, false, "T55: the header alone changes nothing");
    assertEquals(detectTest(req({ "x-forwarded-for": CI })).credits ?? false, false, "CI without the header: no");
    assertEquals(testTag("credits"), "x", "the word is not a tester's tag");
    assertEquals(testTag("toby-t24 credits"), "toby-t24");
  } finally {
    resetCiRangesForTest();
  }
});

Deno.test("K138 withTestMode waits for the ranges when the header asks for credits (a cold start must not miss CI)", async () => {
  setCiRangesForTest(["4.148.0.0/16"]);
  try {
    const h = withTestMode("drill", () => Promise.resolve(new Response(JSON.stringify({ credits: currentTest()?.credits ?? false }))));
    assertEquals((await (await h(req({ "x-earmind-test": "credits", "x-forwarded-for": CI }))).json()).credits, true);
    assertEquals((await (await h(req({ "x-earmind-test": "credits", "x-forwarded-for": HOME }))).json()).credits, false);
  } finally {
    resetCiRangesForTest();
  }
});

function store(calls: string[]): WalletStore {
  return {
    isAdmin: () => Promise.resolve(false),
    monthly: (_u, n) => (calls.push(`monthly ${n}`), Promise.resolve({ ok: n <= 1500, used: n, lim: 1500 })),
    refundMonthly: () => Promise.resolve(),
    purchased: () => Promise.resolve(0),
    usePurchased: (_u, n) => (calls.push(`purchased ${n}`), Promise.resolve(false)),
    subscriptionUntil: () => Promise.resolve(null),
    week: () => Promise.resolve({ ok: true, used: 0 }),
    weekLimit: () => Promise.resolve(20_000),
  };
}

Deno.test("K138 wallet: a test with credits sees TEST_CREDITS, a 1 600-credit exam is enough, nothing is charged", async () => {
  const calls: string[] = [];
  const q = withTestCredits(makeUseQuota(store(calls)), () => currentTest()?.credits === true);
  const on = { test: true, reason: "header" as const, userId: "u", credits: true };
  const read = await runWithTest(on, () => q("u", 0));
  assertEquals([read.ok, read.lim - read.used, read.wallet?.monthly_free, read.unlimited ?? false], [true, TEST_CREDITS, TEST_CREDITS, false]);
  const pay = await runWithTest(on, () => q("u", 1600));
  assertEquals([pay.ok, pay.testCredits], [true, true], "marked, so /drill books no charged_chars to refund");
  assertEquals(calls, [], "the real wallet is never touched");
  assertEquals((await runWithTest(on, () => q("u", TEST_CREDITS + 1))).ok, false, "still a limit");
});

Deno.test("K138 wallet: without the credits flag (T55, users) the real wallet answers as before", async () => {
  const calls: string[] = [];
  const q = withTestCredits(makeUseQuota(store(calls)), () => currentTest()?.credits === true);
  const t55 = await runWithTest({ test: true, reason: "header", userId: "u" }, () => q("u", 1600));
  assertEquals(t55.ok, false, "1 600 > 1 500: T55 still sees the real limit");
  const user = await q("u", 0);
  assertEquals(user.lim - user.used, 1500);
  assertEquals(calls.includes("monthly 0"), true);
});

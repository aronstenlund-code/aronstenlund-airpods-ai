// K140 (D320, Oscar's H1): an account marked as Apple's reviewer (public.review_accounts, service role only, added by an
// agent) sees its credits (20 000) in the wallet and is charged nothing, like K138's CI test accounts. Purchases are
// NOT blocked (the review must be able to try them). Other accounts, an admin and a missing RPC are unchanged.
import { assertEquals } from "jsr:@std/assert@1.0.8";
import { makeUseQuota, REVIEW_CREDITS, type WalletStore } from "./wallet.ts";

function store(o: { admin?: boolean; review?: number | null; reviewThrows?: boolean }, calls: string[]): WalletStore {
  return {
    isAdmin: () => Promise.resolve(!!o.admin),
    monthly: (_u, n) => (calls.push(`monthly ${n}`), Promise.resolve({ ok: n <= 1500, used: n, lim: 1500 })),
    refundMonthly: () => Promise.resolve(),
    purchased: () => Promise.resolve(0),
    usePurchased: (_u, n) => (calls.push(`purchased ${n}`), Promise.resolve(false)),
    subscriptionUntil: () => Promise.resolve(null),
    week: () => Promise.resolve({ ok: true, used: 0 }),
    weekLimit: () => Promise.resolve(20_000),
    reviewCredits: () => o.reviewThrows ? Promise.reject(new Error("no rpc")) : Promise.resolve(o.review ?? null),
  };
}

Deno.test("K140: the reviewer's account sees 20 000, a 1 926-credit exam is enough, nothing is charged", async () => {
  const calls: string[] = [];
  const q = makeUseQuota(store({ review: REVIEW_CREDITS }, calls));
  const read = await q("rev", 0);
  assertEquals([read.ok, read.lim - read.used, read.wallet?.monthly_free, read.unlimited ?? false], [true, 20_000, 20_000, false]);
  const pay = await q("rev", 1926);
  assertEquals([pay.ok, pay.testCredits], [true, true], "marked, so /drill books no charged_chars");
  assertEquals((await q("rev", 20_001)).ok, false, "still a limit");
  assertEquals(calls.filter((c) => c !== "monthly 0"), [], "the real wallet is never charged");
});

Deno.test("K140: an ordinary account, a missing RPC and an admin are unchanged", async () => {
  const calls: string[] = [];
  assertEquals((await makeUseQuota(store({}, calls))("u", 1600)).ok, false, "1 600 > 1 500 as before");
  assertEquals((await makeUseQuota(store({ reviewThrows: true }, calls))("u", 0)).lim, 1500, "a missing RPC is 'not a reviewer'");
  assertEquals((await makeUseQuota(store({ admin: true, review: REVIEW_CREDITS }, calls))("a", 0)).unlimited, true, "admin wins");
});

Deno.test("K140 migration: review_accounts is service-role only and review_credits is not callable by clients", async () => {
  const sql = await Deno.readTextFile(new URL("../../migrations/20261212150000_k140_review_accounts.sql", import.meta.url));
  for (const s of [
    "create table if not exists public.review_accounts",
    "enable row level security",
    "revoke all on public.review_accounts from public, anon, authenticated",
    "revoke all on function public.review_credits(uuid) from public, anon, authenticated",
    "grant execute on function public.review_credits(uuid) to service_role",
    "default 20000",
  ]) assertEquals(sql.includes(s), true, s);
  assertEquals(/password|passwd|secret/i.test(sql), false, "no credentials in the repo");
});

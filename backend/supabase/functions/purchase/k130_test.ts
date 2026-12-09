// K130 (launch plan): when the Team ID comes, the ONLY thing to set is the secret APPLE_TEAM_ID. This test proves the
// path with a fake Apple (test PKI): the setting -> App Attest's app id -> welcome credits; a malformed Team ID is
// refused loudly (never a silent "wrong app"); /purchase status says what is on, without secrets.
import { assertEquals } from "jsr:@std/assert@1.0.8";
import { MemoryRateLimiter } from "../_shared/ratelimit.ts";
import { purchaseConfigFromEnv } from "./config.ts";
import { createPurchaseHandler } from "./handler.ts";
import { testAttest } from "./testpki.ts";

const env = (o: Record<string, string>) => (k: string) => o[k];

// K137 (D312): the default bundle id is now se.earmind.app; the old one is still accepted until TestFlight (k137_test.ts)
Deno.test("K130 config: no Team ID = App Attest off; a good one = '<TEAMID>.se.earmind.app'; a bad one is named", () => {
  assertEquals(purchaseConfigFromEnv(env({})),
    { bundleId: "se.earmind.app", bundleIds: ["se.earmind.app", "com.rsolutions.lumen"], appId: null, appIds: [], allowDevelopment: false, problems: [] });
  assertEquals(purchaseConfigFromEnv(env({ APPLE_TEAM_ID: " ab12cd34ef " })).appId, "AB12CD34EF.se.earmind.app", "trimmed, upper case");
  const bad = purchaseConfigFromEnv(env({ APPLE_TEAM_ID: "Rothman Solutions" }));
  assertEquals([bad.appId, bad.problems.length], [null, 1]);
  assertEquals(purchaseConfigFromEnv(env({ APPLE_TEAM_ID: "AB12CD34EF", APP_BUNDLE_ID: "com.other.app", APP_LEGACY_BUNDLE_IDS: "none", APP_ATTEST_DEVELOPMENT: "1" })),
    { bundleId: "com.other.app", bundleIds: ["com.other.app"], appId: "AB12CD34EF.com.other.app", appIds: ["AB12CD34EF.com.other.app"], allowDevelopment: true, problems: [] });
});

async function world(teamId?: string) {
  const a = await testAttest();
  const cfg = purchaseConfigFromEnv(env(teamId ? { APPLE_TEAM_ID: teamId } : {}));
  const ledger: { user_id: string; kind: string; credits: number }[] = [];
  const keys = new Map<string, string>();
  const challenges = new Map<string, string>();
  const h = createPurchaseHandler({
    authenticate: () => Promise.resolve({ id: "u-k130", isAnonymous: true }),
    rateLimiter: new MemoryRateLimiter(),
    roots: [],
    bundleId: cfg.bundleId,
    bundleIds: cfg.bundleIds,
    store: { product: () => Promise.resolve(null), ledger: () => Promise.resolve(null), addLedger: () => Promise.resolve(true), subByOriginal: () => Promise.resolve(null), upsertSub: () => Promise.resolve() },
    rewards: {
      settings: () => Promise.resolve({}), credit: (r) => (ledger.push(r), Promise.resolve(true)), keyOwner: (k) => Promise.resolve(keys.get(k) ?? null),
      registerKey: (k, u) => (keys.set(k, u), Promise.resolve(true)), keysOf: (u) => Promise.resolve([...keys].filter(([, v]) => v === u).map(([k]) => k)),
      inviteCode: () => Promise.resolve(null), createInviteCode: () => Promise.resolve(true), codeOwner: () => Promise.resolve(null), claim: () => Promise.resolve(null),
      addClaim: () => Promise.resolve(true), markRewarded: () => Promise.resolve(true), invitesThisMonth: () => Promise.resolve(0), inviteRewards: () => Promise.resolve([]),
    },
    attest: {
      appId: cfg.appId, appIds: cfg.appIds, allowDevelopment: cfg.allowDevelopment, rootDer: a.rootDer, roots: [a.rootSha],
      newChallenge: (u) => {
        const c = crypto.randomUUID();
        challenges.set(c, u);
        return Promise.resolve(c);
      },
      useChallenge: (u, c) => Promise.resolve(challenges.get(c) === u && challenges.delete(c)),
    },
  });
  const call = async (body: unknown) => {
    const r = await h(new Request("http://x/purchase", { method: "POST", body: JSON.stringify(body) }));
    return { status: r.status, body: await r.json() };
  };
  const welcomeFor = async (appIdOfTheApp: string) => {
    const { body } = await call({ action: "attest_challenge" });
    const att = await a.attest(new TextEncoder().encode(body.challenge), appIdOfTheApp);
    return await call({ action: "welcome", key_id: att.keyId, challenge: body.challenge, attestation: btoa(String.fromCharCode(...att.attestation)) });
  };
  return { call, welcomeFor, ledger };
}

Deno.test("K130: with only APPLE_TEAM_ID set, the challenge, the attestation and the welcome credits work end to end (fake Apple)", async () => {
  const w = await world("AB12CD34EF");
  const r = await w.welcomeFor("AB12CD34EF.se.earmind.app");
  assertEquals([r.status, r.body.added], [200, 5000]);
  assertEquals(w.ledger.filter((x) => x.kind === "welcome" && x.credits > 0).length, 1, "one credit row (plus the key marker with 0)");
});

Deno.test("K130: an attestation from another team's app is refused; without a Team ID welcome is 503 attest_unconfigured", async () => {
  const w = await world("AB12CD34EF");
  const other = await w.welcomeFor("ZZ99ZZ99ZZ.se.earmind.app");
  assertEquals(other.status, 422, "the app id in the attestation is not this app's");
  const off = await world();
  const r = await off.call({ action: "attest_challenge" });
  assertEquals([r.status, r.body.error.code], [503, "attest_unconfigured"]);
});

Deno.test("K130: /purchase status says what is on (app id, bundle id, development, purchase root), never a secret", async () => {
  const on = await (await world("AB12CD34EF")).call({ action: "status" });
  assertEquals(on.status, 200);
  assertEquals(on.body.attest, { configured: true, app_id: "AB12CD34EF.se.earmind.app", app_ids: ["AB12CD34EF.se.earmind.app", "AB12CD34EF.com.rsolutions.lumen"], development: false });
  assertEquals(on.body.bundle_id, "se.earmind.app");
  const off = await (await world()).call({ action: "status" });
  assertEquals(off.body.attest, { configured: false, app_id: null, app_ids: [], development: false });
});

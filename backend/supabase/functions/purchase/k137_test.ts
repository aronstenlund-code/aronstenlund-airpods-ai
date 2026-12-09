// K137 (D312): the new ids without the company. The server reads se.earmind.app (App Attest "<TEAMID>.se.earmind.app",
// the purchase's bundleId) and the products se.earmind.<name>; the old com.rsolutions.lumen ids stay allowed until
// TestFlight (APP_LEGACY_BUNDLE_IDS, default the old bundle id; "none" turns them off). Fake Apple only.
import { assert, assertEquals } from "jsr:@std/assert@1.0.8";
import { MemoryRateLimiter } from "../_shared/ratelimit.ts";
import { purchaseConfigFromEnv } from "./config.ts";
import { createPurchaseHandler, type LedgerRow, type Product } from "./handler.ts";
import { testAttest, testPki } from "./testpki.ts";

const env = (o: Record<string, string>) => (k: string) => o[k];
const NEW = "se.earmind.app", OLD = "com.rsolutions.lumen";

Deno.test("K137 config: se.earmind.app by default, the old id allowed until TestFlight, 'none' turns it off", () => {
  const c = purchaseConfigFromEnv(env({ APPLE_TEAM_ID: "AB12CD34EF" }));
  assertEquals([c.bundleId, c.bundleIds, c.appId, c.appIds], [NEW, [NEW, OLD], `AB12CD34EF.${NEW}`, [`AB12CD34EF.${NEW}`, `AB12CD34EF.${OLD}`]]);
  const off = purchaseConfigFromEnv(env({ APPLE_TEAM_ID: "AB12CD34EF", APP_LEGACY_BUNDLE_IDS: "none" }));
  assertEquals([off.bundleIds, off.appIds], [[NEW], [`AB12CD34EF.${NEW}`]]);
  assertEquals(purchaseConfigFromEnv(env({})).appIds, [], "no Team ID = no app id at all");
  assertEquals(purchaseConfigFromEnv(env({ APP_LEGACY_BUNDLE_IDS: " com.a.b , se.earmind.app ,bad id" })).bundleIds, [NEW, "com.a.b"], "trimmed, no duplicate, malformed dropped");
});

// the products as the migration adds them next to the old ones
const PRODUCTS: Product[] = [
  { product_id: "se.earmind.credits.500", kind: "credits", credits: 500 },
  { product_id: "se.earmind.sub.week", kind: "subscription", credits: 0 },
  { product_id: "com.rsolutions.lumen.credits.500", kind: "credits", credits: 500 },
];

async function world(o: Record<string, string> = {}) {
  const pki = await testPki();
  const a = await testAttest();
  const cfg = purchaseConfigFromEnv(env({ APPLE_TEAM_ID: "AB12CD34EF", ...o }));
  const ledger: LedgerRow[] = [];
  const welcome: unknown[] = [];
  const keys = new Map<string, string>();
  const challenges = new Map<string, string>();
  let n = 0;
  const h = createPurchaseHandler({
    authenticate: () => Promise.resolve({ id: "u-k137", isAnonymous: true }),
    rateLimiter: new MemoryRateLimiter(),
    roots: [pki.rootSha],
    bundleId: cfg.bundleId,
    bundleIds: cfg.bundleIds,
    launchOffer: () => Promise.resolve({ startsAt: Date.now() - 864e5, endsAt: Date.now() + 864e5, percent: 65 }), // K119: a launch week is on
    store: {
      product: (id) => Promise.resolve(PRODUCTS.find((p) => p.product_id === id) ?? null),
      ledger: () => Promise.resolve(null),
      addLedger: (r) => (ledger.push(r), Promise.resolve(true)),
      subByOriginal: () => Promise.resolve(null),
      upsertSub: () => Promise.resolve(),
    },
    rewards: {
      settings: () => Promise.resolve({}), credit: (r) => (welcome.push(r), Promise.resolve(true)), keyOwner: (k) => Promise.resolve(keys.get(k) ?? null),
      registerKey: (k, u) => (keys.set(k, u), Promise.resolve(true)), keysOf: () => Promise.resolve([]),
      inviteCode: () => Promise.resolve(null), createInviteCode: () => Promise.resolve(true), codeOwner: () => Promise.resolve(null), claim: () => Promise.resolve(null),
      addClaim: () => Promise.resolve(true), markRewarded: () => Promise.resolve(true), invitesThisMonth: () => Promise.resolve(0), inviteRewards: () => Promise.resolve([]),
    },
    attest: {
      appId: cfg.appId, appIds: cfg.appIds, allowDevelopment: false, rootDer: a.rootDer, roots: [a.rootSha],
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
  const buy = async (bundleId: string, productId: string) =>
    await call({ action: "verify", jws: await pki.sign({
      transactionId: String(1000000100 + ++n), originalTransactionId: String(1000000100 + n), bundleId, productId,
      purchaseDate: Date.now(), type: "Consumable", environment: "Sandbox", signedDate: Date.now(),
    }) });
  const notify = async (bundleId: string) =>
    await call({ signedPayload: await pki.sign({ notificationType: "TEST", data: { bundleId }, signedDate: Date.now() }) });
  const welcomeFor = async (appIdOfTheApp: string) => {
    const { body } = await call({ action: "attest_challenge" });
    const att = await a.attest(new TextEncoder().encode(body.challenge), appIdOfTheApp);
    return await call({ action: "welcome", key_id: att.keyId, challenge: body.challenge, attestation: btoa(String.fromCharCode(...att.attestation)) });
  };
  return { call, buy, notify, welcomeFor, ledger };
}

Deno.test("K137 purchases: se.earmind.app with se.earmind.credits.500 (and its launch pack) counts; the old ids still do; another app is refused", async () => {
  const w = await world();
  const a = await w.buy(NEW, "se.earmind.credits.500");
  assertEquals([a.status, a.body.kind, a.body.added], [200, "credits", 500]);
  const l = await w.buy(NEW, "se.earmind.credits.500.launch");
  assertEquals([l.status, l.body.added], [200, 500]);
  const old = await w.buy(OLD, "com.rsolutions.lumen.credits.500");
  assertEquals([old.status, old.body.added], [200, 500], "allowed until TestFlight");
  const other = await w.buy("com.other.app", "se.earmind.credits.500");
  assertEquals(other.status, 422, "another app's purchase");
  assertEquals(w.ledger.map((r) => r.product_id), ["se.earmind.credits.500", "se.earmind.credits.500.launch", "com.rsolutions.lumen.credits.500"]);
});

Deno.test("K137 purchases: with APP_LEGACY_BUNDLE_IDS=none the old bundle id is refused", async () => {
  const w = await world({ APP_LEGACY_BUNDLE_IDS: "none" });
  assertEquals((await w.buy(OLD, "com.rsolutions.lumen.credits.500")).status, 422);
  assertEquals((await w.buy(NEW, "se.earmind.credits.500")).status, 200);
});

Deno.test("K137 App Store notifications: the new and the old bundle id are read, another app's is ignored", async () => {
  const w = await world();
  // no transaction inside: read past the bundle check ("no_transaction"), never ignored for the bundle
  assertEquals((await w.notify(NEW)).body.ignored, "no_transaction");
  assertEquals((await w.notify(OLD)).body.ignored, "no_transaction");
  assertEquals((await w.notify("com.other.app")).body.ignored, "bundle");
});

Deno.test("K137 App Attest: '<TEAMID>.se.earmind.app' gets the welcome credits; the old app id until TestFlight; another team is refused", async () => {
  const w = await world();
  assertEquals((await w.welcomeFor(`AB12CD34EF.${NEW}`)).body.added, 5000);
  const old = await (await world()).welcomeFor(`AB12CD34EF.${OLD}`);
  assertEquals([old.status, old.body.added], [200, 5000]);
  assertEquals((await (await world()).welcomeFor(`ZZ99ZZ99ZZ.${NEW}`)).status, 422);
  assertEquals((await (await world({ APP_LEGACY_BUNDLE_IDS: "none" })).welcomeFor(`AB12CD34EF.${OLD}`)).status, 422);
});

Deno.test("K137 /purchase status names the new ids and the old ones still allowed", async () => {
  const s = (await (await world()).call({ action: "status" })).body;
  assertEquals([s.bundle_id, s.bundle_ids, s.attest.app_id, s.attest.app_ids],
    [NEW, [NEW, OLD], `AB12CD34EF.${NEW}`, [`AB12CD34EF.${NEW}`, `AB12CD34EF.${OLD}`]]);
});

Deno.test("K137 migration: every old product gets its se.earmind twin with the same kind and credits", async () => {
  const sql = await Deno.readTextFile(new URL("../../migrations/20261209190000_k137_earmind_products.sql", import.meta.url));
  for (const [id, kind, credits] of <[string, string, number][]> [["credits.100", "credits", 100], ["credits.500", "credits", 500], ["credits.2000", "credits", 2000], ["sub.week", "subscription", 0]]) {
    assert(sql.includes(`('se.earmind.${id}', '${kind}', ${credits})`), id);
  }
  assert(!/delete|drop|truncate/i.test(sql), "the old rows stay (allowed until TestFlight, D178-style: nothing deleted)");
});

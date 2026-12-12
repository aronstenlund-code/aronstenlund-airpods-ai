// POST /functions/v1/help - K57 (D166): the help AI ("Fråga om EarMind"). See handler.ts.
import { extraOriginsFromEnv, withModelTest } from "../_shared/cors.ts";
import { createJwtAuthenticator } from "../_shared/auth.ts";
import { SupabaseRateLimiter } from "../_shared/ratelimit.ts";
import { useQuotaFromDb } from "../_shared/wallet_db.ts";
import { restDbFromEnv } from "../_shared/restdb.ts";
import { supabaseUsageSink } from "../_shared/usage.ts";
import { providerFromEnv } from "../answer/llm/factory.ts";
import { createHelpHandler } from "./handler.ts";

const env = Deno.env;
const db = restDbFromEnv();

// Oscar 18:38 fynd 1: withTestMode, so a test request gets the fake model (answer/llm/fake.ts)
Deno.serve(withModelTest(
  "help",
  createHelpHandler({
    authenticate: createJwtAuthenticator({ supabaseUrl: env.get("SUPABASE_URL")!, hs256Secret: env.get("SUPABASE_JWT_SECRET") }),
    rateLimiter: new SupabaseRateLimiter(db),
    provider: providerFromEnv(env),
    recordUsage: supabaseUsageSink(db),
    useQuota: useQuotaFromDb(db), // K94: the same wallet as /drill
    addTryCredits: async (u, keys) => {
      for (const k of keys) await db.upsert("drill_try_credits", { user_id: u, question_key: k }, "user_id,question_key");
    },
  }),
  extraOriginsFromEnv(),
));

// POST /functions/v1/contact - K136 (D305): the contact form on earmind.vercel.app/support, into the feedback table.
// Public: deploy with verify_jwt=false. CORS is the handler's own (only https://earmind.vercel.app), not withCors.
import { SupabaseRateLimiter } from "../_shared/ratelimit.ts";
import { restDbFromEnv } from "../_shared/restdb.ts";
import { createContactHandler } from "./handler.ts";

const db = restDbFromEnv();
Deno.serve(createContactHandler({
  rateLimiter: new SupabaseRateLimiter(db),
  insert: (row) => db.insert("feedback", row),
}));

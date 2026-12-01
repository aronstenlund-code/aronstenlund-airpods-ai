/**
 * K129 (D286): writes backend/supabase/functions/_shared/crisis-v1.json from the server's code (the crisis layer and the write/summarize rules).
 *   cd backend && deno run --allow-read --allow-write --allow-env scripts/export-phone-rules.ts
 */
import { PHONE_RULES_VERSION, phoneRulesJson } from "../supabase/functions/exam/phone_rules.ts";
// not shared/ in the repo root: on macOS it is the same folder as the app's Shared/ (Angela Schrute, A175)
const out = new URL(`../supabase/functions/_shared/crisis-v${PHONE_RULES_VERSION}.json`, import.meta.url);
await Deno.writeTextFile(out, phoneRulesJson());
console.log("wrote", out.pathname);

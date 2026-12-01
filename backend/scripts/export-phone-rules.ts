/**
 * K129 (D286): writes shared/crisis-v1.json from the server's code (the crisis layer and the write/summarize rules).
 *   cd backend && deno run --allow-read --allow-write --allow-env scripts/export-phone-rules.ts
 */
import { PHONE_RULES_VERSION, phoneRulesJson } from "../supabase/functions/exam/phone_rules.ts";
const out = new URL(`../../shared/crisis-v${PHONE_RULES_VERSION}.json`, import.meta.url);
await Deno.mkdir(new URL("../../shared/", import.meta.url), { recursive: true });
await Deno.writeTextFile(out, phoneRulesJson());
console.log("wrote", out.pathname);

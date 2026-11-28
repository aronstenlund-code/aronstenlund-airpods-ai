// O110 (Oscar moln, 2026-11-28): Säg-textens talformat (voiceText, gällande regler) för 30 skolanteckningar (D276).
// Ingen modell, inga nätanrop. Kör: cd backend && deno run --no-lock --no-check --allow-read --allow-env ../scripts/qa/o110/voice.ts
import { voiceText } from "../../../backend/supabase/functions/drill/handler.ts";
import { VOICE_RULES_VERSION } from "../../../backend/supabase/functions/drill/voicerules.ts";
const notes = JSON.parse(await Deno.readTextFile(new URL("./notes.json", import.meta.url))) as { id: string; lang: string; text: string }[];
const out = notes.map((n) => ({ id: "V" + n.id, lang: n.lang, rules: VOICE_RULES_VERSION, spoken: voiceText(n.text, n.lang === "en" ? "en" : "", VOICE_RULES_VERSION) }));
console.log(JSON.stringify({ out }, null, 1));

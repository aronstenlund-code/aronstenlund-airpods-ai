// O111 (Oscar moln): what Säg i AirPods reads aloud – each Skriv åt mig / Sammanfatta result through voiceText
// (VOICE_RULES_VERSION), as the drill handler does for a text drill ("" Swedish, "English" English).
import { voiceText } from "../../../backend/supabase/functions/drill/handler.ts";
import { VOICE_RULES_VERSION } from "../../../backend/supabase/functions/drill/voicerules.ts";
const cases = JSON.parse(await Deno.readTextFile(new URL("./cases.json", import.meta.url)));
const out: unknown[] = [];
for (const c of cases) {
  let text = "";
  try {
    const o = JSON.parse(await Deno.readTextFile(new URL(`./out/${c.id}.json`, import.meta.url)));
    text = (o.turns ?? []).map((t: { json?: { text?: string } }) => t.json?.text).find(Boolean) ?? "";
  } catch { /* no result yet */ }
  if (!text) continue;
  const en = c.body.lang === "en" && !/[åäö]/i.test(text) || /\b(the|and|is)\b/.test(text) && !/\b(och|är|det)\b/.test(text);
  out.push({ id: "V" + c.id, lang: en ? "en" : "sv", rules: VOICE_RULES_VERSION, spoken: voiceText(text, en ? "English" : "", VOICE_RULES_VERSION) });
}
console.log(JSON.stringify({ out }, null, 1));

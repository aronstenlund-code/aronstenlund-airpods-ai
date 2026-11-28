// O110 (Oscar moln): voiceText over 30 school notes – the original (V<id>) and the Komprimera reply played in O110 (W<id>).
import { voiceText } from "../../../backend/supabase/functions/drill/handler.ts";
import { VOICE_RULES_VERSION } from "../../../backend/supabase/functions/drill/voicerules.ts";
const notes = JSON.parse(await Deno.readTextFile(new URL("./notes.json", import.meta.url)));
// the drill handler passes drill.language: "English" for English, "" for Swedish (handler.ts, `lang`)
const lang = (n: { lang: string }) => (n.lang === "en" ? "English" : "");
const out = notes.map((n: { id: string; lang: string; text: string }) => ({ id: "V" + n.id, lang: n.lang, rules: VOICE_RULES_VERSION, spoken: voiceText(n.text, lang(n), VOICE_RULES_VERSION) }));
for (const n of notes) {
  let r = "";
  try { r = (await Deno.readTextFile(new URL(`./replies/C${n.id}.c1.txt`, import.meta.url))).trim(); } catch { continue; }
  out.push({ id: "W" + n.id, lang: n.lang, rules: VOICE_RULES_VERSION, spoken: voiceText(r, lang(n), VOICE_RULES_VERSION) });
}
console.log(JSON.stringify({ out }, null, 1));

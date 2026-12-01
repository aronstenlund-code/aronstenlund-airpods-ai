import { crisisRules } from "../answer/crisis.ts";
import { COMPRESS_MAX_CHARS, SYSTEM_PROMPT_SUMMARIZE, SYSTEM_PROMPT_WRITE, WRITE_MAX_TOPIC } from "./handler.ts";

/**
 * K129 (D286): what the phone's own model needs to write "Skriv åt mig" and "Sammanfatta" when the Anthropic credits
 * are out, with the same crisis layer. shared/crisis-v1.json is exactly JSON.stringify(phoneRules(), null, 1) + "\n"
 * (backend/scripts/export-phone-rules.ts writes it; exam/k129_phone_rules_test.ts fails when they drift). A change
 * that changes behaviour gets a new version (crisis-v2.json) so an app that bundles v1 is never surprised.
 */
export const PHONE_RULES_VERSION = 1;
export function phoneRules() {
  return {
    version: PHONE_RULES_VERSION,
    about: "K129 (D286): the server's crisis layer and the rules for write and summarize, for the phone's own model when the Anthropic credits are out. Generated from backend/supabase/functions (answer/crisis.ts, exam/handler.ts); do not edit by hand.",
    regex: "ECMAScript patterns with the u flag; NSRegularExpression (ICU) reads them the same. Use case_insensitive where it says so; \\p{L} is any letter.",
    crisis: crisisRules(),
    write: {
      input: { field: "topic", max_chars: WRITE_MAX_TOPIC },
      crisis_first: "run the crisis layer on the topic before anything is written; a hit = the support answer, nothing written",
      system_prompt: SYSTEM_PROMPT_WRITE,
      user: "<topic>\n{topic}\n</topic>\n<language>{English|Swedish}</language>",
      language: "the app's language (English or Swedish); a language the topic itself asks for wins",
      length_words: [150, 250],
      kris_marker: "a reply that contains [[KRIS]] = the support answer instead of the text",
      cleaning: "drop a lead-in line ending in ':' (\"Här är …:\", \"Here is …:\"), markdown (**, __, #) and wrapping quotes",
      cut_off: "a reply cut by the token limit ends at its last whole sentence",
    },
    summarize: {
      input: { field: "text", max_chars: COMPRESS_MAX_CHARS },
      crisis_first: "run the crisis layer on the text before anything is written; a hit = the support answer, nothing written",
      system_prompt: SYSTEM_PROMPT_SUMMARIZE,
      user: "<text>\n{text}\n</text>",
      language: "the text's own language (never translated)",
      max_words: 250,
      facts: "nothing that is not in the text",
      kris_marker: "a reply that contains [[KRIS]] = the support answer instead of the summary",
      cleaning: "the same as write",
      cut_off: "the same as write",
    },
  };
}
export const phoneRulesJson = () => JSON.stringify(phoneRules(), null, 1) + "\n";

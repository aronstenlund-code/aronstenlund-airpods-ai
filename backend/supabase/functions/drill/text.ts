import { sentences } from "../exam/read.ts";

/**
 * K70 (D185): a text drill's part (heading or paragraph) as the voice reads it. Each sentence is voiced on its own and
 * joined with a space, so the spoken text has exactly as many sentences as the displayed one, and the character where
 * each spoken sentence ends is known (the sentence times come from ElevenLabs' character times, as D145).
 */
export const TEXT_LIMITS = { parts: 150, part: 1500, heading: 300, chars: 40_000 };

export function voicedPart(
  text: string,
  kind: "heading" | "para",
  voice: (s: string) => string,
): { spoken: string; display: string[]; ends: number[] } {
  const display = kind === "heading" ? [text.replace(/\s+/g, " ").trim()] : sentences(text);
  let spoken = "";
  const ends: number[] = [];
  const shown: string[] = [];
  for (const s of display) {
    let v = voice(s);
    if (!v) continue;
    // a heading is said as a sentence of its own (a short pause after it)
    // K72 (O67 fynd 2): every sentence ends with a stop, so the voice pauses ("och så vidare." before the next)
    if (!/[.!?…]["”»)]*$/.test(v)) v += ".";
    spoken = spoken ? `${spoken} ${v}` : v;
    ends.push(spoken.length);
    shown.push(s);
  }
  return { spoken, display: shown, ends };
}

/** [[start_ms, end_ms], ...] per sentence, from the character times and the characters where sentences end. */
export function sentenceTimes(starts: number[], ends: number[], sentenceEnds: number[] | null | undefined): number[][] | null {
  if (!sentenceEnds?.length || !ends.length) return null;
  const out: number[][] = [];
  let from = 0;
  for (const e of sentenceEnds) {
    const a = starts[Math.min(from, starts.length - 1)], b = ends[Math.min(e, ends.length) - 1];
    out.push([Math.round((Number.isFinite(a) ? a : 0) * 1000), Math.round((Number.isFinite(b) ? b : 0) * 1000)]);
    from = e + 1; // the space between sentences
  }
  return out;
}

/** D341: the first paragraph is split when it is at least `min` characters; its first part is whole sentences, `head`. */
export const SPLIT_FIRST = { min: 300, headMin: 60, headMax: 220, contextMax: 220 };

/**
 * D341: a long paragraph as its first sentences (60-220 characters, whole sentences) and the rest, so the first sound
 * comes after a short file. Null when it cannot be split that way (short, one long first sentence, or the sentence
 * split would differ): the paragraph stays one part. The two parts' sentences are exactly the paragraph's.
 */
export function splitFirst(text: string, kind: "heading" | "para"): { head: string; rest: string } | null {
  if (kind !== "para" || text.length < SPLIT_FIRST.min) return null;
  const all = sentences(text);
  if (all.length < 2) return null;
  let cursor = 0;
  for (let k = 0; k < all.length - 1; k++) {
    const at = text.indexOf(all[k], cursor);
    if (at < 0) return null;
    cursor = at + all[k].length;
    const head = text.slice(0, cursor).trim();
    if (head.length > SPLIT_FIRST.headMax) return null;
    if (head.length < SPLIT_FIRST.headMin) continue;
    const rest = text.slice(cursor).trim();
    if (!rest) return null;
    const again = [...sentences(head), ...sentences(rest)];
    return again.length === all.length && again.every((x, i) => x === all[i]) ? { head, rest } : null;
  }
  return null;
}

import { sentences } from "../exam/read.ts";
import { TEXT_LIMITS } from "./text.ts";

/**
 * K125 (2) (D276): notes split into parts in code, with no model call, the same way as the app (A171). The rules are
 * shared through testdata/notes/k125-split-cases.json; change them in both places or neither.
 * Each part gets its own audio file named by its hash (D144), and only new files cost credits (D213). An edit
 * changes the text of the part it is in and nothing else, so only that part is read again.
 * Rules, in order, line by line:
 *  1. Windows line ends, tabs and runs of spaces are plain spaces; a line is trimmed.
 *  2. A blank line ends a paragraph. A rule line (---, ***, ===, ___) is dropped and ends the paragraph.
 *  3. "# …" (1-6 #) is a heading without the marks.
 *  4. A list item ("- ", "• ", "* ", "– ", "1. ", "2) ", "a) ") is a sentence of the paragraph it is in: a bullet or a
 *     letter loses its mark, a number is written "N. " (the voice says it, voice rules 6); a stop is added at its end.
 *  5. A line just before a list item that ends in ":" is a heading (without the colon).
 *  6. A line that starts a block, is shorter than 60 characters and does not end in . ! ? : ; , is a heading when the
 *     next line is blank, the end, a list item, a rule or starts with a capital letter or a digit (a line that goes on
 *     in lower case is a sentence broken by the photo's line end).
 *  7. A line with a spaced dash ("abundant – riklig") or "=" ("n = m / M") is a sentence of its own (a stop added), so
 *     the voice pauses after it (rules 2); such a next line also opens a block for rule 6.
 *  7b. Any other line joins the paragraph with a space; a word broken by a hyphen at a line end, followed by a lower
 *     case line, is mended ("kol-" + "dioxid" = "koldioxid").
 *  8. The same heading twice in a row counts once. A paragraph longer than 1 500 characters is split at sentence ends.
 *  9. At most 150 parts and 40 000 characters; the rest is cut (truncated: true).
 */
export const NOTES_SPLIT_RULES = 2; // 2: glossary and formula lines stand alone (Oscar O110 omtest (2), S10–S11)

export interface NotesPart {
  kind: "heading" | "para";
  text: string;
}

const RULE_LINE = /^([-*_=])(?:\s*\1){2,}$/;
const ITEM = /^(?:([-•*–▪◦])|(\d{1,2})[.)]|([a-zA-Z])[)])\s+(.+)$/u;
const END = /[.!?…]["”»)]*$/u;
/** Rules 2: a glossary pair or a formula line stands alone. */
const OWN = (l: string) => /\s[–—-]\s|=/.test(l);

export function notesParts(text: string): { parts: NotesPart[]; chars: number; truncated: boolean } {
  const lines = text.replace(/\r\n?/g, "\n").split("\n").map((l) => l.replace(/[\t ]/g, " ").replace(/ {2,}/g, " ").trim());
  const parts: NotesPart[] = [];
  let para: string[] = [];
  const flush = () => {
    const p = para.join(" ").replace(/\s+/g, " ").trim();
    para = [];
    if (!p) return;
    let cur = "";
    for (const s of sentences(p)) {
      if (cur && cur.length + 1 + s.length > TEXT_LIMITS.part) {
        parts.push({ kind: "para", text: cur });
        cur = s;
      } else cur = cur ? `${cur} ${s}` : s;
    }
    while (cur.length > TEXT_LIMITS.part) {
      const cut = cur.lastIndexOf(" ", TEXT_LIMITS.part);
      parts.push({ kind: "para", text: cur.slice(0, cut > 0 ? cut : TEXT_LIMITS.part) });
      cur = cur.slice(cut > 0 ? cut + 1 : TEXT_LIMITS.part);
    }
    if (cur) parts.push({ kind: "para", text: cur });
  };
  const heading = (t: string) => {
    flush();
    const h = t.replace(/[#*_]+/g, "").replace(/:$/, "").trim().slice(0, TEXT_LIMITS.heading);
    if (h && !(parts.at(-1)?.kind === "heading" && parts.at(-1)!.text === h)) parts.push({ kind: "heading", text: h });
  };
  const opensBlock = (next: string | undefined) =>
    next === undefined || !next || ITEM.test(next) || RULE_LINE.test(next) || /^#{1,6}\s/.test(next) || OWN(next) || /^[\p{Lu}\p{N}"“«(]/u.test(next);
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i], next = lines[i + 1];
    if (!line) {
      flush();
      continue;
    }
    if (RULE_LINE.test(line)) {
      flush();
      continue;
    }
    const md = /^#{1,6}\s+(.+)$/.exec(line);
    if (md) {
      heading(md[1]);
      continue;
    }
    const item = ITEM.exec(line);
    if (item) {
      const body = item[4].trim();
      const said = item[2] ? `${Number(item[2])}. ${body}` : body;
      para.push(END.test(said) ? said : `${said}.`);
      continue;
    }
    // rule 7: a glossary pair or a formula line is never a heading; it stands alone
    if (OWN(line)) {
      para.push(END.test(line) ? line : `${line}.`);
      continue;
    }
    if (line.endsWith(":") && next && ITEM.test(next) && line.length <= TEXT_LIMITS.heading) {
      heading(line);
      continue;
    }
    if (!para.length && line.length < 60 && !/[.!?…:;,]["”»)]*$/u.test(line) && opensBlock(next)) {
      heading(line);
      continue;
    }
    const last = para.at(-1);
    if (last && /\p{L}-$/u.test(last) && /^\p{Ll}/u.test(line)) para[para.length - 1] = last.slice(0, -1) + line;
    else para.push(line);
  }
  flush();
  // the limits: at most TEXT_LIMITS.parts parts and TEXT_LIMITS.chars characters
  const out: NotesPart[] = [];
  let chars = 0, truncated = false;
  for (const p of parts) {
    if (out.length >= TEXT_LIMITS.parts || chars + p.text.length > TEXT_LIMITS.chars) {
      truncated = true;
      break;
    }
    out.push(p);
    chars += p.text.length;
  }
  return { parts: out, chars, truncated };
}

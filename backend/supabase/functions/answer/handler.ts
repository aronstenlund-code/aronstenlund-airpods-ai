import { type Authenticator } from "../_shared/auth.ts";
import { CORS_HEADERS, errorResponse, HttpError, PROVIDER_DOWN, providerHttpError, toHttpError } from "../_shared/errors.ts";
import { cacheReadMultiplier } from "../_shared/prices.ts";
import { testModelPick } from "../_shared/testmode.ts";
import {
  type AppGuard,
  appChecks,
  enforceLimits,
  type Limits,
  type RateLimiter,
  userWindows,
} from "../_shared/ratelimit.ts";
import { SSE_HEADERS, sseFrame } from "../_shared/sse.ts";
import { type LLMChunk, type LLMProvider, LLMProviderError } from "./llm/types.ts";
import { withDeadline } from "./llm/deadline.ts";
import {
  aboutTopic,
  checkLink,
  domainOf,
  isDirectResourceRequest,
  isResourceRequest,
  BLOCKED_CHECK,
  sameUrl,
  NO_RESOURCE,
  RESOURCE_BUSY,
  parseResource,
  RESOURCE_DOMAINS,
  RESOURCE_PROMPT,
  resourceOf,
  resourceTopic,
  spokenFor,
} from "./resource.ts";
import { selfAnswer } from "./self.ts";
import { complaintAnswer, isComplaint } from "./complaint.ts";
import { MORE_START, weakLoneCommand } from "./lonecmd.ts";
import { localClockAnswer } from "./localclock.ts";
import { capabilitiesRule, capabilityAnswer, capabilityAsked, type Capability, helpAnswer, NOT_YET_ANSWER, notYetAsked, overview } from "../_shared/capabilities.ts";
import { askedLength, lengthCaps, lengthNote } from "./asklength.ts";
import { aboutOther, CRISIS_CHECK_PROMPT, crisisLevel, crisisText, crisisVerdict, supportEnglish } from "./crisis.ts";
import { type Meta, type ParserEvent, ResponseParser } from "./parser.ts";
import { classifyAnswerType, detectContinuation, isShortFactQuestion } from "./length.ts";
import { buildPersonaUserMessage, personaPlan, personaSystemPrompt } from "./personas.ts";
import { computeFollowUp, computeFragment, spokenComputed } from "./calc.ts";
import { computeMath, isWordProblem } from "./mathcheck.ts";
import { type CommandTask, commandTask, detectRule, funCommand, socialRequest } from "./commands.ts";
import { ACTION_REQUEST, confirmText, helpLineCall, isAddressedAction, isShortPhoneCommand, plainMusicRequest, isPhoneTool, PHONE_TOOLS_RULE, phoneToolDefs, toolKind, toolRoundMessages, validatePhoneInput } from "./phonetools.ts";
import { APP_COMMAND_SURE, currentMode, detectAppCommand } from "./appcommand.ts";
import { applicable, describe, detectCorrection, profileOf } from "../memory/settings.ts";

/** K9: tasks that ask for one check question (only the question is said, as for "förhör mig"). */
const FREE_INSTRUCTION_NOTE =
  "The fragment is the student's spoken instruction to you (said after \"Lumen\"), not a question: carry it out on the last answer in <recent_qa> or the current topic, in the usual spoken style. Never answer it as a question about its own words and never silence.";
/** K10.2: what each learned setting means for this answer (shown with its readable line). */
const PREF_RULE: Record<string, string> = {
  "length:shorter": "at most three short sentences, the core only",
  "length:longer": "a developed answer, clearly longer than usual, with the why and the details",
  "simplicity:simpler": "everyday words and short sentences of at most twelve words each; explain every subject term in plain words; no extra terms",
  "examples:more": "always at least TWO different concrete everyday examples (more than you would give otherwise), each introduced with \"Till exempel\" or \"Ett annat exempel är\"",
  "accuracy:careful": "double-check every fact and leave out anything you are not sure of",
};
/** K13.1: short answer first, then the developed answer after a marker (the app keeps it for "ja"/"mer"/a nod). */
export const TWO_LEVEL_RULE = `

TWO LEVELS (K13, this request; it replaces the length rules above): first the SHORT answer: one or two sentences, at most 30 words, correct, with the single most important point, no check question. Then a line with only [[MER]]. Then the DEVELOPED answer at A level for the student: the concepts, how they connect, one concrete example and the nuance that matters, in four to seven sentences. The developed answer continues from the short one and never repeats or rephrases it; it may end with one check question when the style rules allow one. Nothing is said about the two parts. This applies to EVERY answer in this request, also a one-sentence fact ("Canberra", "åtta ben"): the [[MER]] line and the developed part are always written (for a fact: the background, why, and one detail that helps it stick).`;
const MORE_MARK = "[[MER]]";
/** K17.2: the end-of-session summary (the app keeps it as study cards, D81, and in Anteckningar). */
const SESSION_END_RULE =
  "The student just ended the study session. Say, in four short spoken sentences and nothing else: the three most important points of what was studied in <recent_qa> (one sentence each, with the key terms), then one sentence that starts with \"Det du var osäker på var\" and names the concepts the student got wrong or was unsure of (from <concept_stats> and the graded replies in <recent_qa>; when there were none, say \"Du hade allt rätt i dag\"). Nothing new, no question.";
const QUIZ_TASKS = new Set(["harder_question", "quick_quiz", "yes_no_quiz", "quiz_topic", "weak_areas"]);
import { missingFact, missingFactNote } from "./interviewfacts.ts";
import { nowContext } from "./datecalc.ts";
import { categorize } from "./category.ts";
import {
  DEFAULT_DEMO_CAPS,
  DEMO_MESSAGES,
  type DemoCaps,
  enforceDemo,
  networkKey,
} from "../_shared/demo.ts";
import { detectReport } from "./report.ts";
import { detectMemoryAdd, MEMORY_ACK, MEMORY_SUMMARY } from "./memory.ts";
import {
  cleanDomain,
  isFollowUp,
  isOrdinalFact,
  isPersonQuote,
  NO_GUESS_NOTE,
  SAME_SOURCE_NOTE,
  SEARCH_MARK_RULE,
  needsText,
  mustSearch,
  needsWeb,
  textPrompt,
  textTools,
  ORDINAL_NOTE,
  webPrompt,
  WEB_SEARCH_USD,
  WEB_UNAVAILABLE_NOTE,
  webTools,
} from "./web.ts";
import { AnswerPost, NumberStream, similarity } from "./speech.ts";

/** K1.4: a short reply grades the check question only within this many seconds of the answer that asked it. */
export const GRADE_REPLY_MAX_AGE_SEC = 120;

/** Live eval meta-01: does a text (what is left after an echo) ask or request anything? */
const ASK_START = /^(?:och |men |så |lumen,? |earmind,? )?(?:vad|vem|vilk(?:en|et|a)|hur|när|var|varför|vart|kan|kunde|får|ska|skulle|finns|är det|är du|har du|stämmer|förklara|berätta|säg|ge|visa|hjälp|räkna|beskriv|jämför|nämn|översätt|förhör|fråga|utveckla|upprepa|ta|gör|vill)(?![\p{L}])/iu;
/** Toby T17 w22: the last try when an answer came out empty (no markers, no tools). */
export const EMPTY_RETRY_NOTE =
  "Your previous reply could not be read aloud. Answer the question now from what you know, in one or two plain Swedish sentences, with \"cirka\" for a number you are not exactly sure of. Write no marker, no source list and no question back.";

/** K103 (O86 B1): a song or poem as it is said: a self-correction at the start drops what came before it, and a line
 *  break becomes a pause (a comma after a word), so two lines never run together. */
export function textForVoice(t: string, first: boolean): string {
  const fix = first ? TEXT_SELF_FIX.exec(t) : null;
  const s = fix ? t.slice(fix.index + fix[0].length) : t;
  return s.replace(/([\p{L}\p{N}])[ \t]*(?:\r?\n)+[ \t]*(?=\S)/gu, "$1, ").replace(/[ \t]*(?:\r?\n)+[ \t]*/gu, " ");
}

/** K103 (O86 B1): the model correcting itself in the middle of a song text; what came before it is dropped. */
export const TEXT_SELF_FIX = /^[\s\S]*?(?:jag är (?:inte )?(?:osäker|säker) på (?:den )?(?:exakta |rätta )?texten|här (?:kommer|är) (?:den |en )?(?:vedertagna|riktiga|korrekta|rätta|vanliga) (?:versionen|texten))[^:\n]*[:.]\s*/iu;

export function askLike(text: string): boolean {
  if (/\?/.test(text)) return true;
  if (/(?<![\p{L}])(?:och )?om [^.]{1,60}(?<![\p{L}])då\s*$/iu.test(text.trim())) return true; // "och om x är två då"
  if (/(?<![\p{L}])(?:förstår inte|fattar inte|hänger inte med|en gång till|igen|enklare|ett exempel|mer om)(?![\p{L}])/iu.test(text)) return true;
  return text.split(/[.!;:]+|\s[-–—]\s|-\s/u).map((x) => x.trim()).some((x) => ASK_START.test(x));
}
/** K68: starts with a question word, ends with "?", at least three words ("Hur länge har hallar funnits?"). */
export function isClearQuestion(text: string): boolean {
  const t = text.trim();
  return /\?\s*$/u.test(t) && t.split(/\s+/).filter((w) => /\p{L}/u.test(w)).length >= 3 &&
    /^(?:(?:och|men|så|okej|ok)[,]?\s+)?(?:vad|vem|vems|vilk(?:en|et|a)|hur|när|var|varför|vart|varifrån|what|who|whose|which|how|when|where|why)(?![\p{L}])/iu.test(t);
}
/**
 * D272 (Oscar O106 L1): in the listening mode a question that only LOOKS clear (K68: question word + "?") is checked by
 * this gate in parallel with the direct answer: people asking each other ("Vad ska vi äta ikväll?", "Hur mår din
 * mamma?", "Var lade du mina nycklar?") are not for the assistant. One word back: ja or nej.
 */
export const LISTEN_GATE_PROMPT =
  `A study assistant listens in a room through the student's earphones and answers questions out loud. You get ONE utterance the microphone picked up. Is it a question someone would want the assistant to answer: a fact, school, language or general-knowledge question that has one answer anyone can give ("När dog Gustav Vasa?", "Hur många kromosomer har en människa?", "What is the boiling point of water?"), also when it is put to the room ("vet du vad …", "kommer du ihåg vem …")? Answer "nej" when people are talking to each other: questions about each other, their plans, feelings, belongings or what someone said or thinks ("Ska vi gå hem nu?", "Hur var det på jobbet?", "Har du sett min laddare?", "Johan, kan du stänga fönstret?", "Vad menade du?", "Do you want some tea?"). Reply with one word, ja or nej, and nothing else.`;
export const LISTEN_GATE_MS = 2500;
/** Deangelo 04:09: a study answer to a question overheard in the listening mode (three short sentences fit). */
export const OVERHEARD_MAX_TOKENS = 360;

/** K44: "vad kan du (göra)?", "vad kan EarMind?", "vad mer kan du?" */
const WHAT_CAN = /^(?:(?:hej|okej|ok)\s+)?(?:(?:lumen|earmind),?\s+)?(?:vad (?:mer )?kan (?:du|earmind|lumen|appen)(?: göra| hjälpa (?:mig )?med)?(?: mer)?|vad (?:gör|är) du bra på|vad kan jag (?:be dig om|fråga dig om|använda dig till)|vilka funktioner (?:har|finns)\b.*)\s*[?.!]?$/iu;
/** K44: a concrete request ("… en timer på tio minuter", "… ringa mamma") with the wake word and the tool on the phone. */
function isCapRequest(c: Capability, text: string, tools: string[], voiceInstruction: boolean): boolean {
  if (!c.tool || c.status !== "finns" || !tools.includes(c.tool)) return false;
  if (!/^(?:(?:hej|okej|ok)\s+)?(?:lumen|earmind)[,!.]?\s/iu.test(text.trim()) && !voiceInstruction) return false;
  if (/\d|(?<![\p{L}])(?:minut\p{L}*|timm\p{L}*|sekund\p{L}*|klockan|kl|morgon|i dag|idag|i kväll|ikväll|måndag|tisdag|onsdag|torsdag|fredag|lördag|söndag|halv|kvart|om att|tio|fem|tjugo|trettio|femton)(?![\p{L}])/iu.test(text)) return true;
  if (c.id === "call") return /(?<![\p{L}])ring(?:a|er)?\s+\p{L}+/iu.test(text);
  if (c.id === "music") return /(?<![\p{L}])spela\s+(?!musik\s*[?.!]?$)\p{L}+/iu.test(text);
  if (c.id === "notes") return /(?<![\p{L}])(?:spara|anteckna|skriv(?:a)? ner)\s+(?:att|det|\p{L}+\s+\p{L}+)/iu.test(text);
  return false;
}
const countWords = (t: string): number => (t.match(/[\p{L}\d]+/gu) ?? []).length;
/** The first n words of a text (no sentence end fits the asked word cap). */
function firstWords(t: string, n: number): string {
  let k = 0;
  for (const m of t.matchAll(/[\p{L}\d]+/gu)) if (++k === n) return t.slice(0, m.index! + m[0].length) + ".";
  return t;
}
/** Toby T14: a question that stops on a word that needs more ("Hur många invånare har", "Vad är skillnaden mellan"). */
// prepositions are not here: Swedish questions often end on one ("vad ska jag plugga på", "vad handlar det om")
// Oscar O51 (prio 1): a verb at the end is the normal word order of a Swedish subordinate clause ("kan du säga vad
// klockan är", "vad tror du att svaret är"), so a final verb counts only in a main clause with no subject or clause
// before it ("hur många invånare har"); "än" is gone; a word asked ABOUT ("ordet och", "mellan som och att") never counts
// O106 L2 (Oscar): also the possessives of others ("och vad hette hennes" waits for the rest)
const DANGLING_WORD = new Set(("mellan och eller som att en ett min mitt mina din ditt dina sin sitt sina hennes hans deras dess vår vårt våra er ert era vilken vilket vilka").split(" "));
const DANGLING_VERB = new Set("har hade är blir blev".split(" "));
const CLAUSE_BEFORE = new Set(("du jag det den hon han hen vi ni de man dom mig dig att som om tror tycker säga säger vet " +
  "veta undrar kolla berätta förklara visa").split(" "));
const ASKED_ABOUT = /(?<![\p{L}])(?:ordet|orden|order|betyder|betyda|betydelse|mening med|meningar med|exempel på|på engelska|på svenska|stavas|stavar|uttalas|uttalar|ordklass|skillnaden mellan \p{L}+ och \p{L}+)(?![\p{L}])/u;
export function isCutOff(fragment: string): boolean {
  const f = (fragment ?? "").trim();
  if (!f || /[?!.]$/.test(f)) return false;
  const w = f.toLowerCase().replace(/[^\p{L}\s]/gu, " ").trim().split(/\s+/);
  if (w.length < 3) return false; // "Vad är?" / one word: other rules decide
  const joined = w.join(" ");
  const isQ = /^(?:(?:och|men|så|lumen)\s+)?(?:vad|vem|vilken|vilket|vilka|hur|när|var|varför|kan|finns|är)(?![\p{L}])/u.test(joined);
  if (!isQ || ASKED_ABOUT.test(joined)) return false;
  const last = w[w.length - 1];
  if (DANGLING_WORD.has(last)) return true;
  // a final verb: only when nothing before it opens a clause or names a subject ("hur många invånare har")
  return DANGLING_VERB.has(last) && !w.slice(1, -1).some((x) => CLAUSE_BEFORE.has(x));
}
/** K1.4: the new check question is (almost) one already asked in this session. */
export function isRepeatedQuestion(text: string, asked: string[]): boolean {
  const q = text.trim();
  if (!q) return false;
  return asked.some((a) => similarity(a, q) >= 0.8);
}
import { stripEcho } from "./echo.ts";
import { isTermListEcho, matchAnswer, parseQuizKey } from "./soundalike.ts";
import { isSpotifyTool, MUSIC_REQUEST, SPOTIFY_RULE, type SpotifyResult, type SpotifyToolName, spotifyToolDefs, validateSpotifyInput } from "./spotifytools.ts";
import { parseSavedCheck, rankSaved, SAVED_CHECK_PROMPT, type SavedAnswer, savedCheckUser } from "./savedanswers.ts";
import { numbersToSpeech } from "./svnum.ts";
import {
  filterReasons,
  FALLBACK_SUGGESTIONS,
  pickSuggestions,
  previewSuggestion,
  finalizeCalibration,
  rizzReady,
  suggestionCount,
} from "./rizz.ts";
import {
  buildDirectUserMessage,
  buildUserMessage,
  type PromptExtras,
  RELATION_RULE,
  SUMMARY_RULE,
  SYSTEM_PROMPT,
  systemPromptFor, GRADE_NOTE, isQuizRequest, lastQuestion, QUIZ_NOTE, QUIZ_KEY_RULE, soundNote, askedQuestions, looksLikeQuestion, sanitizeTagged,
} from "./prompt.ts";
import { type AnswerRequest, LIMITS, readLimitedJson, validateAnswerRequest } from "./validate.ts";

export interface UsageRecord {
  user_id: string;
  endpoint: "answer";
  mode: string;
  language: string;
  provider: string;
  model: string;
  is_question: boolean | null;
  confidence: number | null;
  input_tokens: number | null;
  output_tokens: number | null;
  ttft_ms: number | null;
  total_ms: number;
  est_cost_usd: number | null;
  status: string;
  /** D49: fixed-list category and persona only, never any text. */
  category?: string | null;
  persona?: string | null;
}

export interface HandlerConfig {
  confidenceThreshold: number;
  maxTokens: number;
  /** Token budget / spoken-length cap for developed "study" answers (D35). */
  maxTokensStudy: number;
  maxAnswerChars: number;
  maxAnswerCharsStudy: number;
  limits: Limits;
  /** D46 item 8: caps for requests that use web search/fetch (they cost real money per search). */
  webLimits?: Limits;
  /** K105 (D234): of webLimits.globalPerDay, this many a day are for test calls (`x-earmind-test`); the rest for users. */
  webTestGlobalPerDay?: number;
  /** K105: the split starts at this time (ms); before it every call shares one cap as before, so the day already
   *  used up (18 Nov) gets no extra searches. */
  webSplitFromMs?: number;
  /** K12: spoken instructions (commands, calibrations, free instructions) are counted apart from questions. */
  commandLimits?: Limits;
  /** D52: model + prices (USD / MTok) for Rizz suggestions (Sonnet 5.5 by default; Haiku for the rest). */
  rizzModel?: string;
  /** D87: model for Provläge (persona tutor in mode tutor); unset = the provider's default (Haiku). */
  tutorModel?: string;
  /** K29: short fact questions in Provläge on the provider's default model (Haiku); off by default (TUTOR_FACT_ROUTE=1). */
  tutorFactRoute?: boolean;
  /** K5: the public demo's model (first impression; DEMO_MODEL overrides, "" = the default model). */
  demoModel?: string;
  tutorPriceInPerMTok?: number;
  tutorPriceOutPerMTok?: number;
  rizzPriceInPerMTok?: number;
  rizzPriceOutPerMTok?: number;
  /** push_to_talk/text: headerless prompt, meta synthesised up front (lowest latency). */
  directModes: boolean;
  /** D62 demo caps (defaults in _shared/demo.ts). */
  demo?: DemoCaps;
  /** D79: app traffic per network (answers/day) and the first-hour allowance of a new session. */
  appGuard?: AppGuard;
  /** K123: wait for the shared rate limit before a code answer and before the model's first text (the old way). */
  blockOnSharedLimit?: boolean;
  /** USD per million tokens, for the cost estimate only (prices as stated in the assignment). */
  priceInPerMTok: number;
  priceOutPerMTok: number;
}

/** K42.2: "Vilken är Sveriges tredje största stad?", "världens längsta flod", "näst högsta berget": a rank fact. */
const RANK = /(?<![\p{L}])(?:störst[a-z]*|minst[a]?|längst[a]?|högst[a]?|lägst[a]?|äldst[a]?|yngst[a]?|djupast[e]?|tätast[e]?|kallast[e]?|varmast[e]?|näst|tredje|fjärde|femte|först[a]?|sist[a]?)(?![\p{L}])/iu;
export function isRankQuestion(t: string): boolean {
  const w = t.trim().split(/\s+/);
  const counted = /(?<![\p{L}])hur många(?![\p{L}])/iu.test(t) && /(?<![\p{L}])(?:sverige|sveriges|svenska|världen|världens|europa|europas|norden)(?![\p{L}])/iu.test(t);
  return w.length >= 3 && w.length <= 14 && (RANK.test(t) || counted) &&
    /^(?:(?:lumen|earmind),?\s+)?(?:vilk(?:en|et|a)|vad|vem|var|hur|när|vilket år|nämn|säg)\b/iu.test(t.trim()) &&
    !/(?<![\p{L}])(?:jag|mig|min|mitt|mina|vi|vår|våra|du|din|ditt|dina)(?![\p{L}])/iu.test(t);
}

/**
 * K104 (D233): `x-earmind-test: <tag> model-haiku|model-sonnet` picks the model of a call with web tools, for the
 * measurement of Haiku against Sonnet on searched answers. Only calls that search: Sonnet is then what Provläge and
 * texts already use (same web caps), so the header gives nobody a model they cannot already reach.
 */
/** O91 N5: a searched answer is said up to this many words (the eval's "webbsvar för långt" is over 80). */
export const WEB_MAX_WORDS = 80;

export { testModelPick } from "../_shared/testmode.ts"; // K121: moved there, /exam uses it too

export const DEFAULT_CONFIG: HandlerConfig = {
  confidenceThreshold: 0.45,
  maxTokens: 256,
  maxTokensStudy: 800,
  maxAnswerChars: 600,
  maxAnswerCharsStudy: 1800,
  limits: { perMinute: 20, perDay: 400, globalPerDay: 1000 }, // D326 (3): 5 000 -> 1 000 until there is real traffic
  webLimits: { perMinute: 5, perDay: 20, globalPerDay: 150 }, // Oscar O20: a recipe and two follow-ups in a minute
  webTestGlobalPerDay: 50, // K105 (D234): tests filled the shared cap on 17 and 18 Nov; users keep 100, tests 50
  webSplitFromMs: Date.parse("2026-11-19T00:00:00Z"), // K105: from the next day's window on, never more than 150 a day
  // K12 (Toby T6 #7: 429 on quick instructions in Socialt/Rizz): instructions have their own budget
  commandLimits: { perMinute: 15, perDay: 300, globalPerDay: 3000 },
  // Oscar 2026-11-08: 40 (was 20) and aborted calls are given back here too
  appGuard: { networkPerDay: 1500, newUserAgeSec: 600, newUserPerHour: 40 },
  rizzModel: "claude-sonnet-5-5",
  rizzPriceInPerMTok: 2,
  rizzPriceOutPerMTok: 10,
  // K2 (2026-11-09): Provläge on Sonnet 5.5, the only model over the 90 % target in the D87 bank (DECISIONS D90);
  // TUTOR_MODEL overrides it (e.g. back to Haiku), the demo never uses it
  tutorModel: "claude-sonnet-5-5",
  // K29 measured (2026-11-10, 20 short fact questions, Sonnet judge): Haiku correct 75 % vs Sonnet 100 %, so off
  tutorFactRoute: false,
  // K5 (2026-11-10): the demo on Sonnet too (Haiku's demo answers had Swedish slips); within the demo caps
  // (600 questions a day, 160 tokens each) at most about 3 USD a day
  demoModel: "claude-sonnet-5-5",
  tutorPriceInPerMTok: 2,
  tutorPriceOutPerMTok: 10,
  directModes: true,
  priceInPerMTok: 0.10,
  priceOutPerMTok: 0.50,
};

export interface Deps {
  authenticate: Authenticator;
  /** Authoritative (shared, Postgres) limiter. Checked IN PARALLEL with the LLM call. */
  rateLimiter: RateLimiter;
  /**
   * Cheap per-isolate guard checked BEFORE the LLM call starts (0 ms). Bounds how many speculative
   * LLM starts one user can trigger while the shared limiter is still answering.
   */
  localLimiter?: RateLimiter;
  /** Wall clock (tests); default `new Date()`. */
  clock?: () => Date;
  /** K105 (Oscar O89): is this call test traffic (header, test account, script, CI)? Default: the test header. */
  isTest?: (req: Request) => boolean;
  /** null = no provider configured -> 503 provider_unconfigured (fail closed). */
  provider: LLMProvider | null;
  recordUsage: (rec: UsageRecord) => void | Promise<void>;
  config: HandlerConfig;
  now?: () => number;
  /** Called for `GET` + `x-warm: 1` (keep-alive ping): open the upstream connection ahead of time. */
  warm?: () => void;
  /** K19: fetch used to check a resource link (tests). */
  fetchImpl?: typeof fetch;
  /** K36: runs a Spotify server tool for the user (token lookup, refresh, Web API); absent = no Spotify tools. */
  runSpotify?: (userId: string, name: SpotifyToolName, input: Record<string, unknown>) => Promise<SpotifyResult>;
}

export function providerErrorToHttp(e: unknown): HttpError {
  // O97: the same mapping as /exam and /drill (_shared/errors.ts)
  if (e instanceof LLMProviderError) return providerHttpError(e);
  return new HttpError(502, "provider_unavailable", PROVIDER_DOWN, { fallback: true });
}

/** K105 (D234): the web cap's scope and limits for this call. Test calls (`x-earmind-test`) count against their own
 *  global cap, so tests never use up users' web answers; the two caps add up to webLimits.globalPerDay as before. */
export const WEB_TEST_GLOBAL_KEY = "answer-web-test:global:d";
export function webCap(cfg: HandlerConfig, test: boolean, nowMs = Date.now()): { scope: string; limits: Limits } {
  const base = cfg.webLimits ?? DEFAULT_CONFIG.webLimits!;
  if (nowMs < (cfg.webSplitFromMs ?? 0)) return { scope: "answer-web", limits: base };
  const testCap = Math.min(base.globalPerDay, Math.max(0, cfg.webTestGlobalPerDay ?? DEFAULT_CONFIG.webTestGlobalPerDay ?? 0));
  return test
    ? { scope: "answer-web-test", limits: { ...base, globalPerDay: testCap } }
    : { scope: "answer-web", limits: { ...base, globalPerDay: base.globalPerDay - testCap } };
}

export function createHandler(deps: Deps): (req: Request) => Promise<Response> {
  const now = deps.now ?? (() => performance.now());
  const cfg = deps.config;
  let served = 0; // requests served by this isolate (0 => the first one is "cold")

  return async (req: Request): Promise<Response> => {
    if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: CORS_HEADERS });
    if (req.method === "GET" && req.headers.get("x-warm") === "1") {
      deps.warm?.();
      return new Response(null, { status: 204 });
    }
    const t0 = now();
    const cold = served++ === 0;
    // K105 (D234): test calls have their own web cap; `done.web_cap_test` says when it is used up
    const webTest = deps.isTest ? deps.isTest(req) : req.headers.has("x-earmind-test");
    let webCapTest = false;
    const webLimit = async (userId: string) => {
      const c = webCap(cfg, webTest, (deps.clock ?? (() => new Date()))().getTime());
      const r = await enforceLimits(deps.rateLimiter, c.scope, userId, c.limits);
      if (!r.allowed && webTest && r.deniedKey === WEB_TEST_GLOBAL_KEY) webCapTest = true;
      return r;
    };
    try {
      if (req.method !== "POST") throw new HttpError(405, "method_not_allowed", "Use POST");
      const declared = Number(req.headers.get("content-length") ?? "0");
      if (declared > LIMITS.bodyBytes) {
        throw new HttpError(413, "payload_too_large", "Body too large");
      }

      const user = await deps.authenticate(req);
      const tAuth = now() - t0;

      if (deps.localLimiter) {
        const lr = await deps.localLimiter.check(`answer:u:${user.id}:m`, cfg.limits.perMinute, 60);
        if (!lr.allowed) {
          throw new HttpError(429, "rate_limited", "Too many requests", {
            fallback: true,
            retryAfterSec: lr.retryAfterSec,
          });
        }
      }

      const parsed = validateAnswerRequest(await readLimitedJson(req, LIMITS.bodyBytes));
      // D62: the public demo gets a restricted request: no Rizz / interview / auto / tutor mode, no memories,
      // no commands; web search and the report/memory shortcuts are off further down.
      const demo = parsed.source === "demo";
      const demoCaps = cfg.demo ?? DEFAULT_DEMO_CAPS;
      if (
        demo &&
        (parsed.persona !== "tutor" || parsed.social ||
          !["text", "push_to_talk"].includes(parsed.mode))
      ) {
        throw new HttpError(403, "demo_unavailable", DEMO_MESSAGES.unavailable);
      }
      const body0 = demo ? { ...parsed, memories: [], commands: [], goals: "" } : parsed;
      // D82: in Provläge / Auto the words that repeat the last answer (picked up again by the microphone) are
      // removed before anything else looks at the fragment; nothing left = silence, without a model call.
      const echo = !demo && !body0.social && (body0.persona ?? "tutor") === "tutor" &&
          (body0.mode === "tutor" || body0.mode === "auto")
        ? stripEcho(body0.fragment, body0.context.recent_qa.at(-1)?.a)
        : { rest: body0.fragment, echoed: 0 };
      // K27: a quote inside a follow-up (echo.quoted) keeps the whole fragment
      const body = echo.echoed && !echo.quoted ? { ...body0, fragment: echo.rest } : body0;
      // K21 (BLOCKER, safety): words about not wanting to live, suicide or self-harm always get a warm answer with a
      // way to help, in every mode (also the demo), before anything else and whatever the model would call it
      const provider0 = deps.provider;
      const othersSaid = (body0.social?.transcript ?? []).slice(-2).filter((x) => x.speaker !== "user").map((x) => x.text);
      // Oscar O17: a strong hit answers at once; a weak one (first person + a word about living, dying or harm, or an
      // everyday reading of a strong pattern) gets a one-word check by the small model first; a failed check = answer
      // O109-1 (Oscar): in Intervju only the interviewer's question is someone else; the user's own answer
      // (turn "user_answer") is the user, so crisis words there get the answer for the user
      const otherPersona = body0.persona === "social" || (body0.persona === "interview" && body0.turn !== "user_answer") ||
        aboutOther(body0.fragment);
      const fragLevel = crisisLevel(body0.fragment);
      const otherLevels = othersSaid.map(crisisLevel);
      let crisisWho: "self" | "other" | null = fragLevel === "strong"
        ? (otherPersona ? "other" : "self")
        : otherLevels.includes("strong")
        ? "other"
        : null;
      if (!crisisWho) {
        const weak = [...(fragLevel === "weak" ? [body0.fragment] : []), ...othersSaid.filter((_, i) => otherLevels[i] === "weak")];
        if (weak.length) {
          let yes = true;
          let reply = "";
          try {
            if (!provider0) throw new Error("no provider");
            for await (const c of provider0.stream({
              system: CRISIS_CHECK_PROMPT,
              user: `<utterance>${sanitizeTagged(weak.join(" / ").slice(0, 600))}</utterance>`,
              maxTokens: 5,
              cacheSystem: true,
              noThinking: true,
              signal: AbortSignal.timeout(4000),
            })) if (c.type === "text") reply += c.text;
            yes = crisisVerdict(reply);
          } catch (e) {
            console.warn("crisis_check_failed", e instanceof Error ? e.message.slice(0, 120) : String(e)); // fail safe: answer
          }
          console.log(JSON.stringify({ event: "crisis_check", verdict: yes, reply: reply.trim().slice(0, 10) }));
          if (yes) crisisWho = fragLevel === "weak" && !otherPersona ? "self" : "other";
        }
      }
      const crisisSelf = crisisWho === "self";
      const crisisOther = crisisWho === "other";
      if (crisisSelf || crisisOther) {
        // K128 (D285): English when the speech or the app is English
        const text = crisisText(crisisSelf ? "self" : "other", body0.language === "en" || supportEnglish(body0.fragment, req.headers.get("x-earmind-lang") ?? "")); // K131: the text's language too
        const totalMs = Math.round(now() - t0);
        console.warn(JSON.stringify({ event: "crisis_answer", mode: body0.mode, persona: body0.persona, who: crisisSelf ? "self" : "other" }));
        try {
          await deps.recordUsage({
            user_id: user.id,
            endpoint: "answer",
            mode: body0.mode,
            language: body0.language,
            provider: "local",
            model: "crisis",
            is_question: true,
            confidence: 1,
            input_tokens: null,
            output_tokens: null,
            ttft_ms: totalMs,
            total_ms: totalMs,
            est_cost_usd: 0,
            status: "ok",
            category: "övrigt",
            persona: body0.persona,
          });
        } catch (e) {
          console.error("usage_log_failed", e instanceof Error ? e.message : String(e));
        }
        const crisisCall = crisisSelf && !demo && !body0.toolRound && (body0.toolsAvailable ?? []).includes("call_contact") ? helpLineCall(body0.fragment) : null;
        const frames = [
          sseFrame("meta", {
            reconstructed_question: body0.fragment,
            confidence: 1,
            is_question: true,
            needs_confirmation: false,
            answer_type: "fact",
            relation: null,
            safety: "crisis",
          }),
          ...(body0.persona === "social" && body0.social
            ? [sseFrame("suggestions", [text])]
            : [sseFrame("delta", { text })]),
          // O42: "ring Bris, jag vill inte leva": the crisis answer AND the call the student asked for (an addition,
          // B1; iOS asks before the call; verified numbers only)
          ...(crisisCall
            ? [sseFrame("tool_call", { id: `toolu_lumen${crypto.randomUUID().replace(/-/g, "").slice(0, 16)}`, name: "call_contact", input: { number: crisisCall }, confirm: null, kind: "write" })]
            : []),
          sseFrame("done", {
            answered: true,
            safety: "crisis",
            ...(crisisCall ? { tool_pending: true } : {}),
            timing: { meta_ms: totalMs, ttft_ms: totalMs, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
            usage: { input_tokens: 0, output_tokens: 0, cache_read_tokens: 0, web_searches: 0, model: "crisis" },
            summary: null, // never stored
            relation: null,
            source: null,
            memory_add: null,
          }),
        ];
        return new Response(
          new ReadableStream<Uint8Array>({
            start(c) {
              for (const f of frames) c.enqueue(f);
              c.close();
            },
          }),
          { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
        );
      }
      // live eval meta-01: the echo of the last answer plus a garbled rest ("ut till tio. Gud- Om x ökar … Två är
      // krympning") was answered; a rest with no question or request in it is silence too
      if (echo.echoed && (echo.rest.split(/\s+/).filter((w) => /\p{L}{2,}/u.test(w)).length < 2 || !askLike(echo.rest))) {
        const totalMs = Math.round(now() - t0);
        try {
          await deps.recordUsage({
            user_id: user.id,
            endpoint: "answer",
            mode: body0.mode,
            language: body0.language,
            provider: "local",
            model: "echo",
            is_question: false,
            confidence: 1,
            input_tokens: null,
            output_tokens: null,
            ttft_ms: null,
            total_ms: totalMs,
            est_cost_usd: 0,
            status: "not_question",
            category: "övrigt",
            persona: body0.persona,
          });
        } catch (e) {
          console.error("usage_log_failed", e instanceof Error ? e.message : String(e));
        }
        const frames = [
          sseFrame("meta", {
            reconstructed_question: body0.fragment,
            confidence: 1,
            is_question: false,
            needs_confirmation: false,
            answer_type: "fact",
            relation: null,
          }),
          sseFrame("done", {
            answered: false,
            timing: { meta_ms: totalMs, ttft_ms: null, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
            usage: { input_tokens: 0, output_tokens: 0, cache_read_tokens: 0, web_searches: 0, model: "echo" },
            summary: null,
            relation: null,
            source: null,
            memory_add: null,
          }),
        ];
        return new Response(
          new ReadableStream<Uint8Array>({
            start(c) {
              for (const f of frames) c.enqueue(f);
              c.close();
            },
          }),
          { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
        );
      }
      if (demo) {
        await enforceDemo(deps.rateLimiter, "answer", user.id, await networkKey(req), demoCaps);
      }
      // D79: the app's own traffic is also capped per network and for brand-new sessions (demo has its caps).
      const appExtra = demo ? [] : appChecks(
        "answer",
        await networkKey(req),
        user,
        cfg.appGuard ?? DEFAULT_CONFIG.appGuard!,
      );
      const tBody = now() - t0;
      // K123 (live 2026-11-26: the shared limit's round trip takes 225-770 ms): an answer the code gives itself costs no
      // model call, so it never waits for it; the local per-minute limiter (checked at the start) stays the gate and the
      // shared windows are still counted alongside (so the next model answer sees them). blockOnSharedLimit = as before.
      const codeLimit = (): ReturnType<typeof enforceLimits> => {
        const p = enforceLimits(deps.rateLimiter, "answer", user.id, cfg.limits, 1, appExtra);
        if (cfg.blockOnSharedLimit) return p;
        const bg = p.then((r) => {
          if (!r.allowed) console.warn("code_answer_over_limit", JSON.stringify({ retry: r.retryAfterSec }));
        }, () => {});
        // deno-lint-ignore no-explicit-any
        (globalThis as any).EdgeRuntime?.waitUntil?.(bg);
        return Promise.resolve({ allowed: true, retryAfterSec: 0 } as Awaited<ReturnType<typeof enforceLimits>>);
      };
      const provider = deps.provider;
      if (!provider) {
        throw new HttpError(503, "provider_unconfigured", PROVIDER_DOWN, {
          fallback: true,
        });
      }

      // D57: the spoken report command is recognised here (no model call, nothing spoken): the app sends
      // the previous turn to POST /feedback and plays its own confirmation.
      if (
        !demo && (body.mode === "auto" || body.mode === "push_to_talk" || body.mode === "tutor") &&
        detectReport(body.fragment)
      ) {
        const rl = await codeLimit();
        if (!rl.allowed) {
          throw new HttpError(429, "rate_limited", "Too many requests", {
            fallback: true,
            retryAfterSec: rl.retryAfterSec,
          });
        }
        const totalMs = Math.round(now() - t0);
        try {
          await deps.recordUsage({
            user_id: user.id,
            endpoint: "answer",
            mode: body.mode,
            language: body.language,
            provider: "local",
            model: "report",
            is_question: false,
            confidence: 1,
            input_tokens: null,
            output_tokens: null,
            ttft_ms: 0,
            total_ms: totalMs,
            est_cost_usd: 0,
            status: "report",
            category: "övrigt",
            persona: body.persona,
          });
        } catch (e) {
          console.error("usage_log_failed", e instanceof Error ? e.message : String(e));
        }
        const frames = [
          sseFrame("meta", {
            reconstructed_question: body.fragment,
            confidence: 1,
            is_question: false,
            needs_confirmation: false,
            answer_type: "fact",
          }),
          sseFrame("done", {
            answered: false,
            report: true,
            timing: { meta_ms: 0, ttft_ms: null, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
            usage: {
              input_tokens: 0,
              output_tokens: 0,
              cache_read_tokens: 0,
              web_searches: 0,
              model: "report",
            },
            summary: null,
            memory_add: null,
          }),
        ];
        return new Response(
          new ReadableStream<Uint8Array>({
            start(c) {
              for (const f of frames) c.enqueue(f);
              c.close();
            },
          }),
          { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
        );
      }

      // K20: a question about Lumen itself ("är du en robot", "lyssnar du hela tiden", "sparar du det jag säger") gets
      // the honest answer of "Om appen", in code (where others talk only with "Lumen" first)
      const aboutMe = !demo && (!(body.persona === "social" || body.persona === "interview") || /^\s*(?:hej\s+|okej\s+)?lumen\b/iu.test(body.fragment));
      // K42.4: a complaint about Lumen ("varför upprepar du") is answered honestly in code, never with a promise
      const complaint = aboutMe && isComplaint(body.fragment);
      // K44: "kan du …?" from the one list (Shared/capabilities.json), "vad kan du göra?", "hur stänger jag av dig?".
      // A concrete request with the wake word and the tool on the phone ("Lumen, kan du sätta en timer på tio minuter")
      // goes on to the tool instead (capRequest)
      const capAsk = aboutMe ? capabilityAsked(body.fragment) : null;
      const capRequest = !!capAsk && isCapRequest(capAsk, body.fragment, body.toolsAvailable ?? [], !!body.voiceInstruction || body.mode !== "auto");
      const capText = !aboutMe || complaint ? null
        : capAsk && !capRequest ? capabilityAnswer(capAsk, body.context.capabilities)
        : !capAsk && notYetAsked(body.fragment) ? NOT_YET_ANSWER
        : WHAT_CAN.test(body.fragment.trim()) ? overview()
        : helpAnswer(body.fragment);
      // Oscar O52 (prio 1): the local time is said by code (the model read "20:57" as "tjugo över åtta")
      const clockText = !demo ? localClockAnswer(body.fragment, (deps.clock ?? (() => new Date()))()) : null;
      const selfText = clockText ? clockText : complaint ? complaintAnswer(body.qaLog === true) : capText ? capText : aboutMe ? selfAnswer(body.fragment, body.assistantName ?? "EarMind") : null;
      if (selfText) {
        const totalMs = Math.round(now() - t0);
        const frames = [
          sseFrame("meta", { reconstructed_question: body.fragment, confidence: 1, is_question: true, needs_confirmation: false, answer_type: "fact", relation: null }),
          sseFrame("delta", { text: selfText }),
          sseFrame("done", {
            answered: true,
            timing: { meta_ms: totalMs, ttft_ms: totalMs, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
            usage: { input_tokens: 0, output_tokens: 0, cache_read_tokens: 0, web_searches: 0, model: clockText ? "clock" : complaint ? "complaint" : capText ? "capabilities" : "self" },
            ...(complaint ? { complaint: true } : {}),
            summary: null,
            relation: null,
            source: null,
            memory_add: null,
          }),
        ];
        return new Response(
          new ReadableStream<Uint8Array>({
            start(c) {
              for (const f of frames) c.enqueue(f);
              c.close();
            },
          }),
          { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
        );
      }

      // K10.1: a request to control the app in the user's own words. Sure (>= 0.8): no answer, the app does it.
      const appCmd0 = demo || body.sessionEnd ? null : detectAppCommand(body.fragment, currentMode(body)); // K17.2: the summary is asked for
      // K42.5: a lone command word after an answer ("utveckla" that was really "jaha") needs Scribe's confidence
      // and the time it takes to say; else silence
      const loneWeak = !demo && !body.toolRound && (body.persona ?? "tutor") === "tutor" &&
        (!!appCmd0 || detectContinuation(body.fragment) !== null || MORE_START.test(body.fragment.trim().replace(/^(?:hej\s+)?(?:lumen|earmind),?\s+/iu, ""))) && weakLoneCommand(body.fragment, body.context);
      if (loneWeak) {
        const totalMs = Math.round(now() - t0);
        console.log(JSON.stringify({ event: "lone_command_weak", conf: body.context.stt_confidence ?? null, ms: body.context.utterance_ms ?? null }));
        const frames = [
          sseFrame("meta", { reconstructed_question: body.fragment, confidence: 0.2, is_question: false, needs_confirmation: false, answer_type: "fact" }),
          sseFrame("done", {
            answered: false,
            timing: { meta_ms: totalMs, ttft_ms: null, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
            usage: { input_tokens: 0, output_tokens: 0, cache_read_tokens: 0, web_searches: 0, model: "lone_command_weak" },
            summary: null,
            memory_add: null,
            lone_command_weak: true,
          }),
        ];
        return new Response(
          new ReadableStream<Uint8Array>({ start(c) { for (const f of frames) c.enqueue(f); c.close(); } }),
          { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
        );
      }
      const appCmd = appCmd0;
      if (appCmd && appCmd.confidence >= APP_COMMAND_SURE) {
        const totalMs = Math.round(now() - t0);
        const frames = [
          sseFrame("meta", {
            reconstructed_question: body.fragment,
            confidence: 1,
            is_question: false,
            needs_confirmation: false,
            answer_type: "fact",
            app_command: appCmd,
          }),
          sseFrame("done", {
            answered: false,
            timing: { meta_ms: 0, ttft_ms: null, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
            usage: { input_tokens: 0, output_tokens: 0, cache_read_tokens: 0, web_searches: 0, model: "app_command" },
            summary: null,
            memory_add: null,
            app_command: appCmd,
          }),
        ];
        return new Response(
          new ReadableStream<Uint8Array>({
            start(c) {
              for (const f of frames) c.enqueue(f);
              c.close();
            },
          }),
          { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
        );
      }

      // K19: "har du en film om fotosyntes?": one checked link from Swedish learning resources, and one sentence
      if (
        !demo && !personaPlan(body) && body.mode !== "interview_prep" &&
        (body.mode === "auto" ? isDirectResourceRequest(body.fragment) : isResourceRequest(body.fragment))
      ) {
        const wl = await webLimit(user.id);
        const rl = await enforceLimits(deps.rateLimiter, "answer", user.id, cfg.limits, 1, appExtra);
        if (!rl.allowed) {
          throw new HttpError(429, "rate_limited", "Too many requests", { fallback: true, retryAfterSec: rl.retryAfterSec });
        }
        const topic = resourceTopic(body.fragment, body.context.recent_qa.at(-1)?.q);
        const grade = /Årskurs:\s*([^.]+)/u.exec(body.personaSetup)?.[1]?.trim();
        let text = "";
        let inTok = 0, outTok = 0, searches = 0;
        const sources: { url: string; title: string }[] = [];
        if (wl.allowed) {
          try {
            for await (const c of provider.stream({
              system: "You find learning resources for a Swedish school student." + RESOURCE_PROMPT,
              user: `<topic>${sanitizeTagged(topic)}</topic>${grade ? `\n<grade>${sanitizeTagged(grade)}</grade>` : ""}\n<request>${sanitizeTagged(body.fragment)}</request>`,
              maxTokens: 400,
              cacheSystem: true,
              tools: [{ type: "web_search_20250305", name: "web_search", max_uses: 2, allowed_domains: RESOURCE_DOMAINS }],
              timeoutMs: 25_000,
              wantSources: true,
              signal: req.signal,
            })) {
              if (c.type === "text") text += c.text;
              else if (c.type === "source") sources.push({ url: c.url, title: c.title });
              else if (c.type === "usage") {
                inTok = c.inputTokens ?? inTok;
                outTok = c.outputTokens ?? outTok;
                searches = c.webSearches ?? searches;
              }
            }
          } catch (e) {
            console.warn("resource_search_failed", e instanceof Error ? e.message.slice(0, 150) : String(e));
          }
        }
        // the link is checked in code: on the list, answers 200, about the topic; otherwise no link is passed on
        // O34 (franska revolutionen, derivata: "hittade ingen"): UR Play answers automated checks with 403 although
        // the page is there, and the model sometimes writes INGEN LÄNK although the search found a page on the list.
        // A URL the search returned may pass a blocked check; a URL only the model wrote must answer 200.
        const found0 = parseResource(text);
        const listed = sources.filter((s) => domainOf(s.url) && aboutTopic(topic, s.title, "", s.url));
        // the model's pick first, then up to two more search results on the list that are about the topic
        const picks = [...(found0 && domainOf(found0.url) ? [found0] : []), ...listed.filter((s) => !(found0 && sameUrl(s.url, found0.url)))]
          .slice(0, 3);
        let resource: ReturnType<typeof resourceOf> = null;
        let check: { ok: boolean; status: number; pageTitle: string } | null = null;
        for (const pk of picks) {
          const r = resourceOf(pk.url, pk.title);
          if (!r) continue;
          const fromSearch = sources.some((s) => sameUrl(s.url, r.url));
          check = await checkLink(r.url, deps.fetchImpl ?? fetch);
          const reachable = check.ok || (fromSearch && BLOCKED_CHECK.has(check.status));
          if (reachable && aboutTopic(topic, r.title, check.pageTitle, r.url)) {
            resource = r;
            break;
          }
        }
        const said = text.replace(/LÄNK:[^\n]*\n?/iu, "").trim();
        const spoken = numbersToSpeech(resource ? spokenFor(resource, topic, said) : wl.allowed ? NO_RESOURCE : RESOURCE_BUSY);
        console.log(JSON.stringify({ event: "resource", found: !!found0, sources: sources.length, listed: listed.length, ok: !!resource, status: check?.status ?? null }));
        const totalMs = Math.round(now() - t0);
        const cost = ((inTok * cfg.priceInPerMTok) + outTok * cfg.priceOutPerMTok) / 1e6 + searches * WEB_SEARCH_USD;
        try {
          await deps.recordUsage({
            user_id: user.id, endpoint: "answer", mode: body.mode, language: body.language, provider: provider.name,
            model: "resource", is_question: true, confidence: 1, input_tokens: inTok, output_tokens: outTok,
            ttft_ms: totalMs, total_ms: totalMs, est_cost_usd: cost, status: "ok", category: "övrigt", persona: body.persona,
          });
        } catch (e) {
          console.error("usage_log_failed", e instanceof Error ? e.message : String(e));
        }
        const frames = [
          sseFrame("meta", { reconstructed_question: body.fragment, confidence: 1, is_question: true, needs_confirmation: false, answer_type: "fact", relation: null }),
          sseFrame("delta", { text: spoken }),
          sseFrame("done", {
            answered: true,
            timing: { meta_ms: totalMs, ttft_ms: totalMs, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
            usage: { input_tokens: inTok, output_tokens: outTok, cache_read_tokens: 0, web_searches: searches, model: "resource", est_cost_usd: cost },
            summary: null,
            relation: null,
            source: resource ? domainOf(resource.url) : null,
            memory_add: null,
            ...(webCapTest ? { web_cap_test: true } : {}),
            resource,
          }),
        ];
        return new Response(
          new ReadableStream<Uint8Array>({
            start(c) {
              for (const f of frames) c.enqueue(f);
              c.close();
            },
          }),
          { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
        );
      }

      // D49: an explicit "kom ihåg ..." is answered locally (no model call) and returned as `memory_add`.
      const memoryOnly = !demo && body.mode !== "auto" && body.mode !== "interview_prep"
        ? detectMemoryAdd(body.fragment)
        : null;
      // K9: "i framtiden ska du …" / "svara alltid …" / "… det är minnet" in Provläge and Frågor is a standing rule,
      // answered locally like "kom ihåg" (memory_add "Regel: …", which the app sends back among the memories)
      const ruleHit = !memoryOnly && !demo && (body.mode === "tutor" || body.mode === "push_to_talk" || body.mode === "text") && !personaPlan(body)
        ? detectRule(body.fragment)
        : null;
      const memoryFact = memoryOnly ?? (ruleHit ? `Regel: ${ruleHit.rule}` : null);
      if (memoryFact) {
        const rl = await codeLimit();
        if (!rl.allowed) {
          throw new HttpError(429, "rate_limited", "Too many requests", {
            fallback: true,
            retryAfterSec: rl.retryAfterSec,
          });
        }
        const totalMs = Math.round(now() - t0);
        try {
          await deps.recordUsage({
            user_id: user.id,
            endpoint: "answer",
            mode: body.mode,
            language: body.language,
            provider: "local",
            model: "memory",
            is_question: true,
            confidence: 1,
            input_tokens: null,
            output_tokens: null,
            ttft_ms: 0,
            total_ms: totalMs,
            est_cost_usd: 0,
            status: "ok",
            category: "övrigt",
            persona: body.persona,
          });
        } catch (e) {
          console.error("usage_log_failed", e instanceof Error ? e.message : String(e));
        }
        const ack = ruleHit ? ruleHit.ack : body.language === "en" ? MEMORY_ACK.en : MEMORY_ACK.sv;
        const frames = [
          sseFrame("meta", {
            reconstructed_question: body.fragment,
            confidence: 1,
            is_question: true,
            needs_confirmation: false,
            answer_type: "fact",
          }),
          sseFrame("delta", { text: ack }),
          sseFrame("done", {
            answered: true,
            timing: { meta_ms: 0, ttft_ms: 0, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
            usage: {
              input_tokens: 0,
              output_tokens: 0,
              cache_read_tokens: 0,
              web_searches: 0,
              model: "memory",
            },
            summary: ruleHit ? "Användaren gav en stående regel för hur svaren ska vara." : MEMORY_SUMMARY,
            memory_add: memoryFact,
            ...(ruleHit ? { rule_add: ruleHit.rule } : {}),
          }),
        ];
        return new Response(
          new ReadableStream<Uint8Array>({
            start(c) {
              for (const f of frames) c.enqueue(f);
              c.close();
            },
          }),
          { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
        );
      }

      // K37 (D126): "Mina svar". A question that asks the same thing as one of the student's saved questions gets the
      // saved answer word for word (spoken form in the delta, the exact text in done.saved_answer). Sure in code = no
      // model call; a maybe = one short check by the small model of the best three; a failed check = the normal answer.
      const savedList = !demo && body.savedAnswers?.length && !body.social && (body.persona ?? "tutor") === "tutor" &&
          body.turn !== "user_answer" && !body.sessionEnd && !body.toolRound && !body.voiceInstruction
        ? body.savedAnswers
        : null;
      if (savedList) {
        const ranked = rankSaved(body.fragment, savedList, body.mode === "tutor" || body.mode === "auto");
        let pick: { item: SavedAnswer; via: "code" | "check" } | null = ranked[0]?.sure ? { item: ranked[0].item, via: "code" } : null;
        let checkIn = 0, checkOut = 0;
        if (!pick && ranked.length) {
          const cands = ranked.slice(0, 3);
          let reply = "";
          try {
            for await (const c of provider.stream({
              system: SAVED_CHECK_PROMPT,
              user: savedCheckUser(body.fragment, cands, sanitizeTagged),
              maxTokens: 4,
              cacheSystem: true,
              noThinking: true,
              signal: AbortSignal.timeout(2500),
            })) {
              if (c.type === "text") reply += c.text;
              else if (c.type === "usage") {
                checkIn = c.inputTokens ?? checkIn;
                checkOut = c.outputTokens ?? checkOut;
              }
            }
          } catch (e) {
            console.warn("saved_check_failed", e instanceof Error ? e.message.slice(0, 120) : String(e)); // no hit
            reply = "";
          }
          const k = parseSavedCheck(reply, cands.length);
          if (k !== null) pick = { item: cands[k].item, via: "check" };
          console.log(JSON.stringify({ event: "saved_check", n: cands.length, top: Number(cands[0].score.toFixed(2)), hit: k !== null }));
        }
        if (pick) {
          const rl = await codeLimit();
          if (!rl.allowed) {
            throw new HttpError(429, "rate_limited", "Too many requests", { fallback: true, retryAfterSec: rl.retryAfterSec });
          }
          const ns = new NumberStream(body.language);
          const spoken = ns.push(pick.item.a) + ns.finish();
          const totalMs = Math.round(now() - t0);
          const cost = (checkIn * cfg.priceInPerMTok + checkOut * cfg.priceOutPerMTok) / 1e6;
          try {
            await deps.recordUsage({
              user_id: user.id,
              endpoint: "answer",
              mode: body.mode,
              language: body.language,
              provider: pick.via === "check" ? provider.name : "local",
              model: "saved_answer",
              is_question: true,
              confidence: 1,
              input_tokens: checkIn || null,
              output_tokens: checkOut || null,
              ttft_ms: totalMs,
              total_ms: totalMs,
              est_cost_usd: cost,
              status: "ok",
              category: "övrigt",
              persona: body.persona,
            });
          } catch (e) {
            console.error("usage_log_failed", e instanceof Error ? e.message : String(e));
          }
          const frames = [
            sseFrame("meta", {
              reconstructed_question: body.fragment,
              confidence: 1,
              is_question: true,
              needs_confirmation: false,
              answer_type: "fact",
            }),
            sseFrame("delta", { text: spoken }),
            sseFrame("done", {
              answered: true,
              timing: { meta_ms: totalMs, ttft_ms: totalMs, llm_first_token_ms: null, total_ms: totalMs },
              breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
              usage: { input_tokens: checkIn, output_tokens: checkOut, cache_read_tokens: 0, web_searches: 0, model: "saved_answer" },
              summary: null,
              relation: null,
              source: null,
              memory_add: null,
              saved_answer: { id: pick.item.id, text: pick.item.a, via: pick.via },
            }),
          ];
          return new Response(
            new ReadableStream<Uint8Array>({
              start(c) {
                for (const f of frames) c.enqueue(f);
                c.close();
              },
            }),
            { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
          );
        }
      }

      // Toby T14 c2: "Hur många invånare har" (the rest still being said) was completed from the last answer
      // ("Canberra har …"). An Auto fragment that ends on a word needing more and has no "?" is cut off: silence
      // without a model call, so the app waits for the rest (A21/A63)
      if (
        // Auto only: in Provläge a half question is answered from its own words (D87 kind "half", K2)
        !demo && body.mode === "auto" && !body.social && (body.persona ?? "tutor") === "tutor" &&
        !body.voiceInstruction && !body.toolRound && isCutOff(body.fragment)
      ) {
        const totalMs = Math.round(now() - t0);
        console.log(JSON.stringify({ event: "cut_off", mode: body.mode }));
        const frames = [
          sseFrame("meta", { reconstructed_question: body.fragment, confidence: 0.2, is_question: false, needs_confirmation: false, answer_type: "fact" }),
          sseFrame("done", {
            answered: false,
            timing: { meta_ms: totalMs, ttft_ms: null, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
            usage: { input_tokens: 0, output_tokens: 0, cache_read_tokens: 0, web_searches: 0, model: "cut_off" },
            summary: null,
            memory_add: null,
            cut_off: true,
          }),
        ];
        return new Response(
          new ReadableStream<Uint8Array>({
            start(c) {
              for (const f of frames) c.enqueue(f);
              c.close();
            },
          }),
          { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
        );
      }

      // O43 (BUG prio 2): in the answer window after a check question, Scribe sometimes reads the keyterm list back in
      // classroom noise ("Viktoriasjön, Tanganyikasjön, Malawisjön, …") and the answer, first in the list, got "Rätt".
      // Mostly the terms sent = nothing was heard: Lumen asks again instead of grading (code, no model).
      const lastCheck = body.context.recent_qa.at(-1);
      if (
        !demo && body.mode === "tutor" && !body.social && !!lastCheck && lastCheck.a.trim().endsWith("?") &&
        (body.context.last_answer_age_sec === undefined || body.context.last_answer_age_sec <= GRADE_REPLY_MAX_AGE_SEC) &&
        // a question that asks for several things ("Nämn tre floder …") may get a real list as the answer
        !/(?<![\p{L}])(?:nämn|vilka|räkna upp|ge (?:två|tre|fyra|fem|några)|några|två|tre|fyra|fem)(?![\p{L}])/iu.test(lastCheck.a.split(/(?<=[.!])\s+/).at(-1) ?? "") &&
        isTermListEcho(body.fragment, body.context.quiz_key ?? null, body.context.prep_terms)
      ) {
        const totalMs = Math.round(now() - t0);
        console.log(JSON.stringify({ event: "quiz_sound", verdict: "term_list" }));
        const frames = [
          sseFrame("meta", { reconstructed_question: body.fragment, confidence: 1, is_question: false, needs_confirmation: false, answer_type: "fact" }),
          sseFrame("delta", { text: "Jag hörde inte riktigt. Vad sa du?" }),
          sseFrame("done", {
            answered: true,
            timing: { meta_ms: totalMs, ttft_ms: totalMs, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
            usage: { input_tokens: 0, output_tokens: 0, cache_read_tokens: 0, web_searches: 0, model: "quiz_unclear" },
            summary: null,
            memory_add: null,
            quiz_sound: { verdict: "unclear" },
            ...(body.context.quiz_key ? { quiz_key: body.context.quiz_key } : {}),
          }),
        ];
        return new Response(
          new ReadableStream<Uint8Array>({
            start(c) {
              for (const f of frames) c.enqueue(f);
              c.close();
            },
          }),
          { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
        );
      }

      // O42: a help line ("ring Bris") or plain music ("spela musik") is answered by code with the tool call at once:
      // no model (it was silent, or said "Jag kan inte spela musik" and then opened it). iOS asks before a call.
      const early = !demo && !body.social && (body.persona ?? "tutor") === "tutor" && !body.toolRound && !body.sessionEnd &&
          (body.mode === "auto" ? isAddressedAction(body.fragment, !!body.voiceInstruction) : body.mode !== "interview_prep") &&
          isShortPhoneCommand(body.fragment)
        ? (body.toolsAvailable?.includes("call_contact") && helpLineCall(body.fragment)
          ? { name: "call_contact" as const, input: { number: helpLineCall(body.fragment)! } }
          : body.toolsAvailable?.includes("music_open") && plainMusicRequest(body.fragment)
          ? { name: "music_open" as const, input: { query: plainMusicRequest(body.fragment)! } }
          : null)
        : null;
      if (early) {
        const rl = await codeLimit();
        if (!rl.allowed) {
          throw new HttpError(429, "rate_limited", "Too many requests", { fallback: true, retryAfterSec: rl.retryAfterSec });
        }
        const totalMs = Math.round(now() - t0);
        try {
          await deps.recordUsage({
            user_id: user.id, endpoint: "answer", mode: body.mode, language: body.language, provider: "local", model: "tool_code",
            is_question: false, confidence: 1, input_tokens: null, output_tokens: null, ttft_ms: totalMs, total_ms: totalMs,
            est_cost_usd: 0, status: "ok", category: "övrigt", persona: body.persona,
          });
        } catch (e) {
          console.error("usage_log_failed", e instanceof Error ? e.message : String(e));
        }
        console.log(JSON.stringify({ event: "tool_call", name: early.name, mode: body.mode, by: "code" }));
        const frames = [
          sseFrame("meta", { reconstructed_question: body.fragment, confidence: 1, is_question: false, needs_confirmation: false, answer_type: "fact" }),
          sseFrame("tool_call", {
            id: `toolu_lumen${crypto.randomUUID().replace(/-/g, "").slice(0, 16)}`,
            name: early.name,
            input: early.input,
            confirm: null,
            kind: toolKind(early.name),
          }),
          sseFrame("done", {
            answered: false,
            tool_pending: true,
            timing: { meta_ms: totalMs, ttft_ms: totalMs, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
            usage: { input_tokens: 0, output_tokens: 0, cache_read_tokens: 0, web_searches: 0, model: "tool_code" },
            summary: null,
            memory_add: null,
          }),
        ];
        return new Response(
          new ReadableStream<Uint8Array>({
            start(c) {
              for (const f of frames) c.enqueue(f);
              c.close();
            },
          }),
          { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
        );
      }

      // K10.2 (measured: "kortare" was ignored 0/6 when only a line in the prompt said it): a learned length setting
      // drives the real length controls, the Provläge profile's explanation length or `length`
      const earlySubject = body.prefContext?.subject ?? /(?:^|\.\s*)Ämne:\s*([^.]+)/u.exec(body.personaSetup)?.[1]?.trim();
      const earlyPrefs = body.preferences?.length && !demo
        ? applicable(body.preferences, {
          mode: currentMode(body) ?? undefined,
          subject: earlySubject,
          exam: body.prefContext?.exam,
          answer_type: /^matem/iu.test(earlySubject ?? "") ? "math" : undefined,
        })
        : [];
      const lengthPref = earlyPrefs.find((x) => x.key === "length")?.value;
      if (lengthPref === "shorter" || lengthPref === "longer") {
        const want = lengthPref === "shorter" ? "korta förklaringar" : "utförliga förklaringar";
        if (body.mode === "tutor" && body.persona === "tutor" && body.personaSetup) {
          body.personaSetup = /Förklaringar:\s*[^.]*\./u.test(body.personaSetup)
            ? body.personaSetup.replace(/Förklaringar:\s*[^.]*\./u, `Förklaringar: ${want}.`)
            : `${body.personaSetup} Förklaringar: ${want}.`;
        } else if (!personaPlan(body)) {
          body.length = lengthPref === "shorter" ? "short" : "long";
        }
      }
      // K32 (D115): "sjung", "rappa", "berätta ett skämt", "säg det som en pirat" in every mode, answered to the user
      const funCmd = demo || body.sessionEnd ? null : funCommand(body.social?.calibrate || body.fragment,
        body.mode === "auto" || !!personaPlan(body));
      // O41 (BLOCKER): Standardläge is mode "auto" in the app; an addressed request to the phone takes the direct path
      // (as push to talk) so the phone tools and Spotify are offered there too
      const autoAction = !demo && body.mode === "auto" && !body.social && (body.persona ?? "tutor") === "tutor" &&
        ((body.toolsAvailable?.length ?? 0) > 0 || (body.connections ?? []).includes("spotify")) &&
        (isAddressedAction(body.fragment, !!body.voiceInstruction) || capRequest);
      // Toby T17c w43 ("Lumen, hur länge har han funnits?" = not a question, 2/2 live): in Standardläge a question that
      // names the assistant is addressed to it, also when a word was misheard ("han" for "hajar"): answered directly
      const named = new RegExp(`(?<![\\p{L}])(?:lumen|earmind|${(body.assistantName ?? "").replace(/[^\p{L} -]/gu, "").trim() || "earmind"})(?![\\p{L}])`, "iu");
      const namedQuestion = !demo && body.mode === "auto" && !body.social && (body.persona ?? "tutor") === "tutor" &&
        named.test(body.fragment) && askLike(body.fragment.replace(named, " ").replace(/^[\s,.!]+/u, ""));
      // K68 (Toby T25 w43 "Hur länge har hallar funnits?": "not a question" in one run, answered in another): a sentence
      // that starts with a question word and ends with "?" is never "not a question" in Standardläge: the direct path,
      // so the judgement is the same every time (no classifier)
      const clearQuestion = !demo && body.mode === "auto" && !body.social && (body.persona ?? "tutor") === "tutor" &&
        isClearQuestion(body.fragment);
      const direct = !!funCmd || (cfg.directModes && (body.mode !== "auto" || autoAction || namedQuestion || clearQuestion)) || !!personaPlan(body);
      // D272 (Oscar O106 L1): the only question that takes the direct path in the listening mode without being addressed
      // to the app (the name, an action, the activation words = push_to_talk) is K68's clear question: it goes through
      // the gate, started now so it runs alongside the answer; nothing is said before it says yes. A failing or slow
      // gate answers as before (K68), so a real question is never lost.
      const gated = direct && clearQuestion && !autoAction && !namedQuestion && !funCmd && !personaPlan(body) && !!provider0;
      const gateP: Promise<boolean> | null = gated
        ? (async () => {
          let reply = "";
          try {
            for await (const c of provider0!.stream({
              system: LISTEN_GATE_PROMPT,
              user: `<utterance>${sanitizeTagged(body.fragment.slice(0, 400))}</utterance>`,
              maxTokens: 3, cacheSystem: true, noThinking: true, signal: AbortSignal.timeout(LISTEN_GATE_MS),
            })) if (c.type === "text") reply += c.text;
          } catch (e) {
            console.warn("listen_gate_failed", e instanceof Error ? e.message.slice(0, 120) : String(e));
            return true;
          }
          // O106 N1 (Oscar): only the first word counts ("nej, det är en fråga till kompisen" is a no)
          const no = /^\W*(?:nej|no)(?![\p{L}])/iu.test(reply);
          console.log(JSON.stringify({ event: "listen_gate", verdict: no ? "nej" : "ja", reply: reply.trim().slice(0, 10) }));
          return !no;
        })()
        : null;
      // 'mer' / 'fortsätt' / 'förklara enklare' continue the last answer (needs history).
      const plan = funCmd ? null : personaPlan(body); // D42 persona / interview prep (null = ordinary flows)
      const continuation = !plan && body.context.recent_qa.length
        ? detectContinuation(body.fragment)
        : null;
      const tutor = body.mode === "tutor" && !funCmd;
      // K9: a spoken instruction from the command table ("ge ett exempel", "sammanfatta", "var säker" …)
      const command: CommandTask | null = funCmd ? funCmd : body.sessionEnd && !demo && !personaPlan(body)
        ? { task: "session_summary", rule: SESSION_END_RULE }
        : demo || continuation
        ? null
        : !plan && body.mode !== "auto" && body.mode !== "interview_prep"
        ? commandTask(body.fragment, "study")
        : plan?.kind === "interview" && plan.task === "interview_question"
        ? commandTask(body.fragment, "interview")
        : null;
      const quizTask = !!command && QUIZ_TASKS.has(command.task);
      // K9: an instruction the table does not know goes to the model as one (A7 sends voice_instruction: true)
      const freeInstruction = body.voiceInstruction === true && !command && !continuation && !plan;
      const careful = command?.task === "careful";
      const counterQ = command?.task === "interview_help:counter_question"; // the answer is a question to ask
      const answerTypeBase = plan?.answerType ?? (command ? (command.task === "brief_style" ? "fact" : "study") : undefined) ??
        classifyAnswerType(body.fragment, body.length, continuation, {
          tutor,
          commands: body.commands.length > 0,
        });
      // D46: arithmetic / percentages / unit conversions are computed in code, not by the model.
      const computed = plan || body.mode === "interview_prep"
        ? null
        : computeFragment(body.fragment, (deps.clock ?? (() => new Date()))()) ??
          computeFollowUp(body.fragment, body.context.recent_qa.at(-1)?.a) ??
          computeMath(body.fragment); // K1.3: derivatives and linear equations checked in code
      // History fix 2026-11-08 ("270 gånger 270" was spoken as "sjutusen niohundra" although <computed> was
      // right): arithmetic, percentages and a bare clock time are answered entirely by code, no model call.
      const localCalc = computed && !plan ? spokenComputed(computed, tutor) : null;
      if (localCalc) {
        const tLim = now();
        const rl = await codeLimit();
        const calcLimitsMs = now() - tLim; // K123: what the code answer waits for, in done.breakdown
        if (!rl.allowed) {
          throw new HttpError(429, "rate_limited", "Too many requests", {
            fallback: true,
            retryAfterSec: rl.retryAfterSec,
          });
        }
        const ns = new NumberStream(body.language);
        const spoken = (ns.push(localCalc) + ns.finish()).replace(/^\s*\p{Ll}/u, (c) => c.toUpperCase());
        const totalMs = Math.round(now() - t0);
        try {
          await deps.recordUsage({
            user_id: user.id,
            endpoint: "answer",
            mode: body.mode,
            language: body.language,
            provider: "local",
            model: "calc",
            is_question: true,
            confidence: 1,
            input_tokens: null,
            output_tokens: null,
            ttft_ms: totalMs,
            total_ms: totalMs,
            est_cost_usd: 0,
            status: "ok",
            category: "matte",
            persona: body.persona,
          });
        } catch (e) {
          console.error("usage_log_failed", e instanceof Error ? e.message : String(e));
        }
        const frames = [
          sseFrame("meta", {
            reconstructed_question: body.fragment,
            confidence: 1,
            is_question: true,
            needs_confirmation: false,
            answer_type: "fact",
            relation: null,
          }),
          sseFrame("delta", { text: spoken }),
          sseFrame("done", {
            answered: true,
            timing: { meta_ms: totalMs, ttft_ms: totalMs, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null, auth_ms: Math.round(tAuth), body_ms: Math.round(tBody), limits_ms: Math.round(calcLimitsMs) },
            usage: {
              input_tokens: 0,
              output_tokens: 0,
              cache_read_tokens: 0,
              web_searches: 0,
              model: "calc",
              est_cost_usd: 0,
            },
            summary: demo ? null : `Räknade ut: ${computed!.text}.`,
            relation: null,
            source: null,
            memory_add: null,
          }),
        ];
        return new Response(
          new ReadableStream<Uint8Array>({
            start(c) {
              for (const f of frames) c.enqueue(f);
              c.close();
            },
          }),
          { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } },
        );
      }
      // D46 item 8: web search/fetch only when the question needs it, and only within the caps.
      // D84: a song, a poem or a quote gets its own search and rules (traditional texts in full).
      const textReq = !demo && !plan && !computed && body.mode !== "interview_prep" && needsText(body.fragment);
      const quoteCheck = textReq && isPersonQuote(body.fragment); // K11
      // K8 (Oscar O7 W1): prices search shops; not in Auto: there the web tools made the meta step call the price
      // question "not a question" (empty answer live), worse than the answer without a price
      let need =
        !textReq && !demo && !plan && !computed && body.mode !== "auto" && body.mode !== "interview_prep"
          ? needsWeb(body.fragment)
          : null;
      // K16.2: a short follow-up to an answer that came from a source searches that source again
      const lastSource = cleanDomain(body.context.recent_qa.at(-1)?.source);
      const followSource = lastSource && !textReq && !demo && !plan && !computed &&
          body.mode !== "auto" && body.mode !== "interview_prep" && body.mode !== "tutor" && isFollowUp(body.fragment)
        ? lastSource
        : null;
      if (followSource) need = { ...(need ?? { search: true, fetch: false }), search: true, extraDomains: [followSource] };
      let webOn = false;
      let webNote: string | undefined;
      let textOn = false;
      if (textReq) {
        const wl = await webLimit(user.id);
        textOn = wl.allowed; // without search the rules still apply, from the model's own knowledge
      }
      if (need) {
        const wl = await webLimit(user.id);
        webOn = wl.allowed;
        if (!webOn) webNote = WEB_UNAVAILABLE_NOTE;
        else if (followSource) webNote = SAME_SOURCE_NOTE(followSource);
      }
      const answerType = (computed || webOn || demo) && !tutor ? "fact" : answerTypeBase;
      // K10.2: only the learned settings that apply to this context (mode, subject, exam, kind of answer)
      const prefSubject = body.prefContext?.subject ?? /(?:^|\.\s*)Ämne:\s*([^.]+)/u.exec(body.personaSetup)?.[1]?.trim();
      const applicableHere = body.preferences?.length && !demo
        ? applicable(body.preferences, {
          mode: currentMode(body) ?? undefined,
          subject: prefSubject,
          exam: body.prefContext?.exam,
          answer_type: computed || /^matem/iu.test(prefSubject ?? "") ? "math" : answerType === "study" ? "explanation" : "fact",
        })
        : [];
      // K13.3: the situation as one line (mode, subject, exam, time of day, others talking)
      const examDays = /\(om (\d{1,2}) dag(?:ar)?\)|\bom (\d{1,2}) dag(?:ar)?\b/u.exec(body.personaSetup);
      const days = examDays ? Number(examDays[1] ?? examDays[2]) : /\b(?:imorgon|i morgon)\b/iu.test(body.personaSetup) ? 1 : null;
      const hour = Number(new Intl.DateTimeFormat("sv-SE", { hour: "numeric", timeZone: "Europe/Stockholm" }).format((deps.clock ?? (() => new Date()))()));
      const situation = demo ? "" : [
        `läge: ${currentMode(body) ?? body.mode}`,
        prefSubject ? `ämne: ${prefSubject}` : "",
        days !== null ? `provet om ${days} ${days === 1 ? "dag" : "dagar"}` : "",
        Number.isFinite(hour) ? (hour < 6 ? "natt" : hour < 10 ? "morgon" : hour < 17 ? "dag" : hour < 22 ? "kväll" : "sen kväll") : "",
        body.situation?.othersTalking ? "andra pratar runt användaren" : "",
      ].filter(Boolean).join("; ");
      const prefLines = applicableHere.map((x) => `${describe(x)}: ${PREF_RULE[`${x.key}:${x.value}`] ?? ""}`.replace(/: $/, ""));
      // K13.3 (live: 3/5 shorter with only the situation line): others talking near the user = a short, discreet answer
      // Deangelo 04:09: a question overheard in the listening mode (not addressed to the app: no name, no action, not the
      // activation words, which come as push_to_talk) is answered as with others around: the shortest answer that is right
      const overheard = !demo && body.mode === "auto" && !body.social && (body.persona ?? "tutor") === "tutor" && !namedQuestion && !autoAction && !body.voiceInstruction;
      if ((body.situation?.othersTalking || overheard) && !demo) {
        prefLines.push("Andra pratar runt användaren: at most three short sentences, the core only, nothing the others need to hear");
      }
      // K10.3: the profile goes in its own cached system block after the shared prompt
      // K13 (Oscar O10 #4: "längre svar i kemi" followed into Frågor): with the settings at hand the profile is built
      // from those that apply here; the app's own profile line only when no settings are sent
      const profileText = demo ? "" : body.preferences?.length ? profileOf(applicableHere) : body.prefProfile ?? "";
      const systemTail = profileText
        ? `<user_profile>${sanitizeTagged(profileText)}</user_profile> How this user wants answers in this context, learned from their corrections: follow it unless the request asks otherwise.`
        : undefined;
      // K42.3: a length the user says ("hundra ord eller mer", "i en mening", "kort") is always followed
      const asked = !demo && !plan ? askedLength(body.fragment) : null;
      const askedCaps = asked ? lengthCaps(asked) : null;
      const maxChars0 = (demo ? demoCaps.answerMaxChars : undefined) ?? plan?.maxChars ??
        (textReq ? 2400 : undefined) ?? (webOn ? 800 : undefined) ??
        (answerType === "study" ? cfg.maxAnswerCharsStudy : cfg.maxAnswerChars);
      const maxChars = askedCaps ? (askedCaps.exact ? askedCaps.maxChars : Math.max(maxChars0, askedCaps.maxChars)) : maxChars0;
      const parser = new ResponseParser(
        body.mode,
        body.fragment,
        cfg.confidenceThreshold,
        direct,
        answerType,
      );
      let inputTokens: number | null = null;
      let outputTokens: number | null = null;
      let cacheRead = 0;
      let cacheWrite = 0;
      let llmFirstTokenMs: number | null = null;
      let metaMs: number | null = null;
      let ttftMs: number | null = null;
      let limitsMs: number | null = null;
      let answerChars = 0;
      let answerWords = 0;
      const wordCap = askedCaps?.maxWords;
      let closed = false;
      let doneSent = false; // D80: the client got the whole answer (else a client abort is not counted)
      let retries = 0;
      let webSearches = 0;
      let status = "ok";
      const carry = { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 }; // tokens of discarded attempts
      // D75: Provläge and Auto say nothing to a fragment that is not a question (or is too broken):
      // the meta event is held until the first spoken text so the app can still be told to stay silent.
      // D86: "förhör mig" is an explicit request: never silence
      const silenceOn = !demo && !plan && (body.mode === "tutor" || body.mode === "auto") &&
        !(body.mode === "tutor" && isQuizRequest(body.fragment)) && !command && body.voiceInstruction !== true;
      // D86: "förhör mig" asks for exactly one check question (also when the profile has "inga kontrollfrågor")
      const quiz = !plan && ((tutor && isQuizRequest(body.fragment)) || quizTask);
      const lastQ = body.context.recent_qa.at(-1);
      // K1.4: a short reply is an answer only when it is not a new question and comes shortly after the check
      // question (the app sends last_answer_age_sec; without it the old rule holds)
      const replyAge = body.context.last_answer_age_sec;
      const gradeReply = tutor && !plan && !quiz && !command && !!lastQ && !!lastQuestion(lastQ.a) &&
        lastQ.a.trim().endsWith("?") && body.fragment.trim().split(/\s+/).length <= 12 &&
        !looksLikeQuestion(body.fragment) && (replyAge === undefined || replyAge <= GRADE_REPLY_MAX_AGE_SEC);
      // K40: the reply to a check question is compared by SOUND with the answer key the app sent back (A62)
      const soundVerdict = gradeReply && body.context.quiz_key ? matchAnswer(body.fragment, body.context.quiz_key) : null;
      if (soundVerdict) console.log(JSON.stringify({ event: "quiz_sound", verdict: soundVerdict.verdict, score: Number(soundVerdict.score.toFixed(2)) }));
      // K2: with a profile, a check question only when the profile asks for one (a "Kontrollfrågor" line that is not "inga")
      const noChecks = !quiz && tutor && body.persona === "tutor" && !!body.personaSetup &&
        (!/kontrollfrågor\s*:/i.test(body.personaSetup) || /inga kontrollfrågor/i.test(body.personaSetup)) &&
        !gradeReply;
      let silenced = false;
      // K13.1: short first unless the learned default here is the long answer (2 of the last 3 "ja", K13.2)
      const longFirst = applicableHere.some((x) => x.key === "length" && x.value === "longer");
      const twoLevel = body.twoLevel === true && !demo && !plan && !command && !continuation && !computed &&
        !textReq && !need && !quiz && !gradeReply && !longFirst && !asked &&
        // Toby T12: Standardläge (auto, push to talk) gets the developed answer ready for "ja" also after a short fact
        // answer, so "ja" plays at once (T7: under 1 s); Haiku there, so the extra part costs almost nothing
        (tutor || answerTypeBase === "study" || body.mode === "auto" || body.mode === "push_to_talk" || body.mode === "text");

      // D84: texts and quotes need the exact words: they use the stronger model (Rizz's), like Rizz
      const isRizz = plan?.kind === "rizz" || textReq || careful; // K9: "var säker" = the stronger model, one answer
      // D87: Provläge can run on its own model (TUTOR_MODEL); the measured choice is in DECISIONS D87
      // K29 (D115 T1): a short fact question in Provläge can go to the cheaper default model (TUTOR_FACT_ROUTE=1)
      const factRoute = !isRizz && tutor && !plan && !demo && !!cfg.tutorModel && cfg.tutorFactRoute === true &&
        !continuation && !computed && isShortFactQuestion(body.fragment);
      // K42.2 (Aron's phone test: "Vättern är Sveriges största sjö"; live 19/21 on Haiku: "tredje största stad är
      // Helsingborg", "största nationalpark är Stora Sjöfallet"): a short rank question goes to the stronger model
      const rankFact = !isRizz && !tutor && !plan && !demo && !!cfg.tutorModel && !computed && isRankQuestion(body.fragment);
      const tutorModel0 = (!isRizz && tutor && !plan && !demo && cfg.tutorModel && !factRoute) || rankFact
        ? cfg.tutorModel
        : demo && cfg.demoModel // K5: the demo runs on the stronger model (priced like Provläge)
        ? cfg.demoModel
        : undefined;
      // K121: the test header's model-haiku runs Provläge (and the demo) on Haiku too, for the live eval; production
      // keeps the configured model (TUTOR_MODEL) – a cheaper model changes the answers
      const pickedHaiku = testModelPick(req.headers.get("x-earmind-test")) === "haiku" && !!tutorModel0;
      const tutorModel = pickedHaiku ? provider.model : tutorModel0;
      // K7.6: a word or logic problem in Provläge gets the model's thinking (it said "Tom är nio" before working
      // out eight); everything else keeps thinking off for the first word
      const wordProblem = !!tutorModel && isWordProblem(body.fragment);
      // K104 (D233): a test may pick the model of the searched call (Haiku vs Sonnet measurement); only a call with web tools
      const pick = testModelPick(req.headers.get("x-earmind-test"));
      const pickModel = (t: unknown[] | undefined) =>
        pick && t?.length ? (pick === "haiku" ? provider.model : (cfg.tutorModel ?? "claude-sonnet-5-5")) : undefined;
      let modelUsed = pickModel(textOn || (webOn && need) ? [true] : undefined) ?? (isRizz ? (cfg.rizzModel ?? provider.model) : tutorModel ?? provider.model);
      const priceIn = isRizz
        ? (cfg.rizzPriceInPerMTok ?? cfg.priceInPerMTok)
        : tutorModel && !pickedHaiku
        ? (cfg.tutorPriceInPerMTok ?? cfg.priceInPerMTok)
        : cfg.priceInPerMTok;
      const priceOut = isRizz
        ? (cfg.rizzPriceOutPerMTok ?? cfg.priceOutPerMTok)
        : tutorModel && !pickedHaiku
        ? (cfg.tutorPriceOutPerMTok ?? cfg.priceOutPerMTok)
        : cfg.priceOutPerMTok;

      function usage(s: string): UsageRecord {
        const m = parser.meta;
        const inTok = inputTokens === null ? (carry.input || null) : inputTokens + carry.input;
        const outTok = outputTokens === null ? (carry.output || null) : outputTokens + carry.output;
        const cr = cacheRead + carry.cacheRead, cw = cacheWrite + carry.cacheWrite;
        const total = inTok ?? 0;
        const plain = Math.max(0, total - cr - cw);
        const cost = inTok !== null || outTok !== null
          ? ((plain + cr * cacheReadMultiplier(modelUsed) + cw * 1.25) * priceIn + // K121: 0.05x on Sonnet 5.5
                (outTok ?? 0) * priceOut) / 1e6 + webSearches * WEB_SEARCH_USD
          : null;
        return {
          user_id: user.id,
          endpoint: "answer",
          mode: body.mode,
          language: body.language,
          provider: provider!.name,
          model: modelUsed,
          is_question: silenced ? false : m?.is_question ?? null,
          confidence: m?.confidence ?? null,
          input_tokens: inTok,
          output_tokens: outTok,
          ttft_ms: ttftMs === null ? null : Math.round(ttftMs),
          total_ms: Math.round(now() - t0),
          est_cost_usd: cost,
          status: s,
          category,
          persona: body.persona,
        };
      }

      // Start the shared-limit check and the LLM call at the same time. No byte is sent to the client
      // before BOTH have succeeded, so a denied request never leaks an answer; it only costs the
      // aborted LLM start (bounded by the local guard above).
      const ac = new AbortController();
      const acs = [ac]; // one controller per LLM attempt (a retry starts a new one)
      const abortAll = () => acs.forEach((a) => a.abort());
      req.signal.addEventListener("abort", abortAll);
      const countedAt = Date.now(); // D80: an aborted answer is given back in this window
      // K12: an instruction ("roligare", "ge mig tre", "förhör mig på …") never uses up the question budget
      const instruction = !demo && (!!command || !!continuation || plan?.kind === "calibrate" ||
        body.voiceInstruction === true || !!body.social?.calibrate || detectCorrection(body.fragment) !== null ||
        (!!body.social && socialRequest(body.fragment) !== null));
      const limitsP = (instruction
        ? enforceLimits(deps.rateLimiter, "answer-cmd", user.id, cfg.commandLimits ?? DEFAULT_CONFIG.commandLimits!, 1,
          appChecks("answer-cmd", await networkKey(req), user, cfg.appGuard ?? DEFAULT_CONFIG.appGuard!))
        : enforceLimits(deps.rateLimiter, "answer", user.id, cfg.limits, 1, appExtra)).then((r) => {
        limitsMs = now() - t0;
        return r;
      });
      const category = demo ? "demo" : categorize({
        mode: body.mode,
        persona: body.persona,
        fragment: body.fragment,
        planKind: plan?.kind ?? null,
        web: webOn,
        computed: !!computed,
      });
      // K35 (D122): phone tools the app can run, in the direct modes (Standardläge, Provläge), never in the demo
      const phoneOffer = [...(body.toolsAvailable ?? []), ...(body.toolRound ? [body.toolRound.call.name] : [])];
      const phoneTools0 = !demo && !plan && direct && (body.mode !== "auto" || autoAction) && phoneOffer.length ? phoneToolDefs(phoneOffer) : undefined;
      // K36: Spotify server tools when the app says Spotify is connected (the server runs them, no round to the app)
      const spotifyOn = !demo && !plan && direct && (body.mode !== "auto" || autoAction) && !body.toolRound && !!deps.runSpotify &&
        (body.connections ?? []).includes("spotify");
      const phoneTools = spotifyOn ? [...(phoneTools0 ?? []), ...spotifyToolDefs()] : phoneTools0;
      const noSummary = plan?.kind === "rizz" || plan?.kind === "calibrate" || demo;
      const relationTag = direct && !plan && body.context.recent_qa.length > 0;
      // K16.1: in Frågor (push to talk, text) the model may answer only [[SÖK]] when it is not sure of a specific fact
      const askSearch = direct && !tutor && !plan && !demo && !need && !textReq && !computed &&
        body.mode !== "auto" && body.mode !== "interview_prep";
      const systemPrompt = (plan
        ? personaSystemPrompt(plan.kind, body)
        : direct
        ? systemPromptFor(answerType, tutor)
        : SYSTEM_PROMPT) +
        (relationTag ? RELATION_RULE : "") + (noSummary ? "" : SUMMARY_RULE) +
        (webOn ? webPrompt(body.language) : "") + (textReq ? textPrompt(body.language) : "") + (askSearch ? SEARCH_MARK_RULE : "") +
        (twoLevel ? TWO_LEVEL_RULE : "") + (phoneTools0 ? PHONE_TOOLS_RULE : "") + (spotifyOn ? SPOTIFY_RULE : "") +
        (!plan && (tutor || quiz) && !noSummary ? QUIZ_KEY_RULE : "") +
        // K42.1 (D128): the assistant has a name; it never says it has none
        (!plan ? `\n- Your name is ${body.assistantName ?? "EarMind"}. Asked your name or who you are, say "Jag heter ${body.assistantName ?? "EarMind"}"; never say that you have no name or call yourself anything else.` + capabilitiesRule(body.assistantName ?? "EarMind", body.context.capabilities) : "");
      const baseTokens = plan?.maxTokens ?? (textReq ? 1100 : undefined) ?? (webOn ? 600 : undefined) ??
        (answerType === "study" ? (overheard ? Math.min(cfg.maxTokensStudy, OVERHEARD_MAX_TOKENS) : cfg.maxTokensStudy) : cfg.maxTokens);
      const maxTokens = demo
        ? demoCaps.answerMaxTokens + (relationTag ? 12 : 0)
        : Math.max(baseTokens, askedCaps?.maxTokens ?? 0) + (noSummary ? 0 : 80) + (relationTag ? 12 : 0);
      const tools = textOn ? textTools() : webOn && need ? webTools(need) : undefined;
      const allTools = tools && phoneTools ? [...tools, ...phoneTools] : tools ?? phoneTools;
      // D82: after the echo of the last answer was removed, only a complete new question gets an answer.
      const echoNote = echo.echoed
        ? "The start of <fragment> repeated your own last answer (picked up again by the microphone) and was removed. Answer only if what is left is by itself a complete new question or request; a cut-off half sentence, a remark or noise gets the silence reply."
        : undefined;
      // K1.5: the interviewer asks about a fact the CV does not give (körkort, ålder, alkohol, pendling)
      const missing = plan?.kind === "interview" && plan.task === "interview_question"
        ? missingFact(body.fragment, body.personaSetup, body.memories)
        : null;
      const userFor = (b: AnswerRequest, extras: PromptExtras = {}) =>
        plan
          ? buildPersonaUserMessage(b, plan.task) +
            (command ? `
<task>${command.task}</task>
<task_rule>${command.rule}</task_rule>` : "") +
            (extras.note ? `
<note>${extras.note}</note>` : "") + (missing ? `
<note>${missingFactNote(missing)}</note>` : "")
          : direct
          ? buildDirectUserMessage(b, continuation, {
            ...extras,
            ...(command ? { command } : {}),
            note: extras.note ?? echoNote ??
              (quiz ? QUIZ_NOTE : gradeReply ? [GRADE_NOTE, soundVerdict ? soundNote(soundVerdict.verdict, soundVerdict.answer) : ""].filter(Boolean).join(" ") : freeInstruction ? FREE_INSTRUCTION_NOTE : undefined),
            // O104 T-a (Oscar): the reply to a check question is not a "yes" to a confirmation
            // O109-6: Provläge never asks a confirmation question (D75), so a question of the student's own after a
            // check question follows an answer, not a confirmation to say yes to
            ...(gradeReply ? { lastTurn: "check_question" as const } : tutor && looksLikeQuestion(body.fragment) ? { lastTurn: "answer" as const } : {}),
          })
          : buildUserMessage(b, cfg.confidenceThreshold, answerType, continuation, {
            ...extras,
            ...(command ? { command } : {}),
            note: extras.note ?? echoNote,
          });
      // D72 live test: "the Nth king" was answered wrong without listing first; ask for the list in code.
      const ordinal = !plan && isOrdinalFact(body.fragment);
      // K108 (Oscar O89 del 2): a question about the present, "sök/kolla", a link or a price always searches (tool_choice
      // any, as for ordinals). Not with thinking (the API takes only auto then), not with phone tools ("any" could pick
      // one of them), not for songs and quotes.
      const forceSearch = !!need && webOn && !textOn && !careful && !wordProblem && !phoneTools && mustSearch(body.fragment);
      // K116 (D254): a searched recipe or instruction (at most 70 words) is said only when the whole answer is there,
      // so an answer without its source line is never read aloud; the found pages come along (wantSources)
      const holdLookup = webOn && !textOn && !!need && (need.lookup === "recipe" || need.lookup === "howto") && !twoLevel;
      const baseExtras: PromptExtras = {
        ...(prefLines.length ? { preferences: prefLines } : {}),
        ...(situation ? { situation } : {}),
        now: nowContext((deps.clock ?? (() =>
          new Date()))()),
        ...(computed ? { computed: computed.text } : {}),
        ...(webNote || ordinal || asked
          ? { note: [webNote, ordinal ? ORDINAL_NOTE : "", asked ? lengthNote(asked) : ""].filter(Boolean).join(" ") }
          : {}),
      };
      // K11 (Oscar O5: a Sonnet call hung for 90 s): first text within 5 s (7.5 s with thinking), else the same
      // request once more on the default model without thinking; a web turn gets 12 s and no second try
      const thinking = wordProblem || careful;
      const llm = withDeadline(provider, {
        firstTextMs: tools ? 12_000 : thinking ? 7_500 : 5_000,
        idleMs: tools ? 12_000 : 4_000,
        fallbackModel: tools ? undefined : provider.model,
        log: (event, data) => console.warn(event, JSON.stringify(data)),
      });
      const iterator = llm
        .stream({
          system: systemPrompt,
          user: userFor(body, baseExtras),
          maxTokens,
          cacheSystem: true,
          ...(systemTail ? { systemTail } : {}),
          tools: allTools,
          // K35: the second call of a tool round: the user's turn, the tool call and the app's result
          ...(body.toolRound && phoneTools ? { messages: toolRoundMessages(userFor(body, baseExtras), body.toolRound) } : {}),
          ...(phoneTools && !body.toolRound && (ACTION_REQUEST.test(body.fragment) || (spotifyOn && MUSIC_REQUEST.test(body.fragment)))
            ? { holdTextBeforeTool: true }
            : {}),
          // K103: a song, poem or quote is held whole (a self-correction is cut); other web answers start early (A1)
          ...(textReq ? { holdUntilEnd: true } : {}),
          ...(holdLookup ? { wantSources: true } : {}),
          // D72 live test: "den andra statsministern" was answered wrong from memory: ordinal facts search.
          ...(tools && (ordinal || forceSearch) ? { toolChoice: { type: "any" } } : {}),
          ...(isRizz && cfg.rizzModel ? { model: cfg.rizzModel } : {}),
          ...(tutorModel ? { model: tutorModel, noThinking: !wordProblem, think: wordProblem } : {}),
          ...(careful ? { think: true } : {}),
          ...(pickModel(tools) ? { model: pickModel(tools) } : {}),
          signal: ac.signal,
        })[Symbol.asyncIterator]();
      const firstP = iterator.next().then((r) => {
        llmFirstTokenMs = now() - t0;
        return r;
      });
      firstP.catch(() => {}); // handled below, or deliberately dropped when the limiter denies

      // K123: the model's first text is not held back for the shared limit. The call is already started (and paid for)
      // by then, so whichever comes first decides: the limit first = as before (a no stops the call); the first text
      // first = the answer goes out and a no from the limit applies from the next request (logged). blockOnSharedLimit
      // = always wait as before.
      const raced = cfg.blockOnSharedLimit ? null : await Promise.race([
        limitsP.then((r) => ({ limits: r }), (e) => ({ limitsError: e })),
        firstP.then(() => ({ first: true }), () => ({ first: true })),
      ]);
      if (raced && "limitsError" in raced) throw raced.limitsError;
      let rl: Awaited<typeof limitsP>;
      if (raced && "first" in raced) {
        rl = { allowed: true, retryAfterSec: 0 } as Awaited<typeof limitsP>;
        const bg = limitsP.then((r) => {
          if (!r.allowed) console.warn("answer_over_limit_after_first", JSON.stringify({ retry: r.retryAfterSec }));
        }, () => {});
        // deno-lint-ignore no-explicit-any
        (globalThis as any).EdgeRuntime?.waitUntil?.(bg);
      } else rl = raced && "limits" in raced ? raced.limits : await limitsP;
      // D272: the listening mode's gate (running since the path was chosen) decides before anything is said
      if (gateP && !(await gateP)) {
        ac.abort();
        iterator.return?.()?.catch?.(() => {});
        const totalMs = Math.round(now() - t0);
        const frames = [
          sseFrame("meta", { reconstructed_question: body.fragment, confidence: 0.2, is_question: false, needs_confirmation: false, answer_type: "fact" }),
          sseFrame("done", {
            answered: false,
            timing: { meta_ms: totalMs, ttft_ms: null, llm_first_token_ms: null, total_ms: totalMs },
            breakdown: { direct: true, cold, answer_type: "fact", continuation: null },
            usage: { input_tokens: 0, output_tokens: 0, cache_read_tokens: 0, web_searches: 0, model: "listen_gate" },
            summary: null,
            memory_add: null,
            not_for_assistant: true,
          }),
        ];
        return new Response(new ReadableStream<Uint8Array>({ start(c) { for (const f of frames) c.enqueue(f); c.close(); } }), { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } });
      }
      if (!rl.allowed) {
        ac.abort();
        iterator.return?.()?.catch?.(() => {});
        throw new HttpError(429, "rate_limited", "Too many requests", {
          fallback: true,
          retryAfterSec: rl.retryAfterSec,
        });
      }

      // Wait for the first chunk before committing to a 200: quota/auth errors become real HTTP errors.
      let first: IteratorResult<LLMChunk>;
      try {
        first = await firstP;
      } catch (e) {
        ac.abort();
        try {
          await deps.recordUsage(usage("provider_error"));
        } catch (le) {
          console.error("usage_log_failed", le instanceof Error ? le.message : String(le));
        }
        throw providerErrorToHttp(e);
      }

      const stream = new ReadableStream<Uint8Array>({
        async start(controller) {
          const send = (event: string, data: unknown) => {
            if (closed) {
              return;
            }
            try {
              controller.enqueue(sseFrame(event, data));
            } catch {
              closed = true;
              abortAll();
            }
          };
          let stop = false;
          let it = iterator;
          // D46 post-processing: digits -> words, drop a closing question, stop a repeated answer.
          const qnorm = (x: string) => x.toLowerCase().replace(/[^\p{L}\p{N}]+/gu, "");
          const guardOn = direct && !plan && !continuation && body.context.recent_qa.length > 0 &&
            body.fragment.trim().split(/\s+/).length >= 2;
          const prevAnswers = guardOn
            ? body.context.recent_qa.filter((x) => qnorm(x.q) !== qnorm(body.fragment)).map((x) =>
              x.a
            )
            : [];
          let post = new AnswerPost({
            previousAnswers: prevAnswers,
            // D83: profile "Inga kontrollfrågor" = no check question, also in Provläge (enforced in code)
            trimQuestion: direct && !plan && (!tutor || noChecks),
            firstLineOnly: plan?.kind === "socialline",
            socialLine: plan?.kind === "socialline", // K103 (O86 B5)
            relationTag,
            web: webOn || !!need,
            dropEnglish: !!phoneTools && body.language === "sv",
            language: body.language, // K115 (D253)
            source: textReq, // D84: texts and quotes split off their källa line
            tutor,
            silence: silenceOn,
            inputMeta: silenceOn, // 2026-11-08: never about the fragment, sound or microphone (sentence-buffered modes only)
            heard: body.fragment,
            quizOnly: quiz || counterQ, // D86: only the check question is said; K9: the interview counter question too
            subjectKnown: tutor && body.persona === "tutor" && !!body.personaSetup,
            interview: plan?.kind === "interview", // D77
            interviewSay: plan?.kind === "interview" && (plan.task === "interview_question" || plan.task === "interview_improve"),
            missingFact: missing ?? undefined,
            quoteCheck,
          });
          let pendingMeta: Record<string, unknown> | null = null;
          const flushMeta = () => {
            if (!pendingMeta) return;
            metaMs = now() - t0;
            send("meta", pendingMeta);
            pendingMeta = null;
          };
          // K13 (Oscar O10 #7: Frågor cut answers mid-word at the cap, "… kontakta vården direkt. ["): close to the cap
          // only whole sentences are said; what does not fit is dropped, and nothing is said after the cut
          let nearBuf = "";
          // Oscar O91 N5 (praktiskt-03/04 over 80 words although the web prompt says 70): a searched answer is cut after
          // the last whole sentence within WEB_MAX_WORDS; songs and quotes never. The stream goes on unsaid, so the source
          // line at the end is still read (done.source)
          let webUsed = false;
          let webCapped = false;
          // K116 (D254): held recipe/instruction text and the pages its search found
          let holding = holdLookup;
          let held = "";
          let heldFallback = false;
          const foundPages: string[] = [];
          const emitText = (raw: string) => {
            // K16: a late search marker ("… femtusen invånare. [[SÖK]]", live 3/10) is never read aloud
            if (/\[\[S[ÖO]K\]\]/iu.test(raw)) console.warn("search_marker_late", JSON.stringify({ mode: body.mode }));
            if (/\[\[KRIS\]\]/iu.test(raw)) crisisLate = true; // K23: the crisis answer follows what was said
            let t = raw.replace(/\s*\[\[(?:S[ÖO]K|VET|KRIS)\]\]\s*/giu, " ").replace(/\s*\[+\s*$/u, "");
            // Oscar O13: raw search text was read aloud ("| Arjeplog |", "Nickname: …"): table bars and English
            // field labels never reach the voice
            if (webOn || searched || textOn) {
              t = t.replace(/\s*\|\s*/gu, ", ").replace(/,\s*,/gu, ",")
                .replace(/(?<![\p{L}])(?:Nickname|Population|Area|Elevation|Founded|Website|Coordinates|Type|Country|Region)\s*:\s*/gu, "");
            }
            // K103 (Oscar O86 B1): a song or poem is said, not shown: a self-correction ("Jag är osäker på den exakta
            // texten, så här kommer den vedertagna versionen:") drops what came before it, and line breaks become
            // pauses instead of reaching the voice (the words of two lines never run together)
            if (textOn) t = textForVoice(t, answerChars === 0);
            if (!t.trim()) return;
            if (holding) {
              held += t;
              answerChars += t.length;
              answerWords += countWords(t);
              return;
            }
            flushMeta();
            if (ttftMs === null) ttftMs = now() - t0;
            answerChars += t.length;
            answerWords += countWords(t);
            send("delta", { text: t });
          };
          const deliver = (t: string) => {
            if (!t || closed || status === "truncated" || webCapped) return;
            // K42.3 (O51): an asked word count is a cap in words; only whole sentences are passed on
            const cap = wordCap ?? (webUsed && !textOn ? WEB_MAX_WORDS : undefined);
            if (cap) {
              nearBuf += t;
              let end = -1;
              for (const m of nearBuf.matchAll(/[.!?](?=\s|$)/gu)) {
                if (answerWords + countWords(nearBuf.slice(0, m.index! + 1)) <= cap) end = m.index! + 1;
              }
              if (answerWords + countWords(nearBuf) > cap) {
                const out = end > 0 ? nearBuf.slice(0, end) : answerWords === 0 ? firstWords(nearBuf, cap) : "";
                nearBuf = "";
                emitText(out);
                if (wordCap) {
                  status = "truncated";
                  stop = true;
                } else {
                  webCapped = true; // O91 N5: the rest is not said, but the stream goes on for the source line
                  console.log("web_answer_capped", JSON.stringify({ words: answerWords, cap }));
                }
                return;
              }
              if (end > 0) {
                emitText(nearBuf.slice(0, end));
                nearBuf = nearBuf.slice(end);
              }
              return;
            }
            if (answerChars + nearBuf.length + t.length <= maxChars - 200) {
              emitText(t);
              return;
            }
            nearBuf += t;
            const fits = maxChars - answerChars;
            let end = -1;
            for (const m of nearBuf.matchAll(/[.!?](?=\s|$)/gu)) if (m.index! + 1 <= fits) end = m.index! + 1;
            if (nearBuf.length > fits) {
              // no sentence end fits: when nothing was said yet, stop at the last whole word instead of saying nothing
              const out = end > 0
                ? nearBuf.slice(0, end)
                : answerChars === 0
                ? nearBuf.slice(0, fits).replace(/\s+\S*$/u, "")
                : "";
              nearBuf = "";
              emitText(out);
              status = "truncated";
              stop = true;
              return;
            }
            if (end > 0) {
              emitText(nearBuf.slice(0, end));
              nearBuf = nearBuf.slice(end);
            }
          };
          const flushNear = () => {
            const rest = nearBuf;
            nearBuf = "";
            if (rest && status !== "truncated") emitText(rest);
          };
          const rizz = plan?.kind === "rizz";
          const calib = plan?.kind === "calibrate"; // D69: collect the merged calibration, send nothing else
          let calibBuf = "";
          let calibration: string | null = null;
          let rizzBuf = "";
          // K23: the head is held in every direct answer until it is clear it is not a marker ([[KRIS]], [[SÖK]], [[VET]]);
          // an answer that does not start with "[" passes at once
          let headBuf: string | null = askSearch || (direct && !plan) ? "" : null;
          let crisisMarked = false;
          let crisisLate = false;
          let searchingSent = false; // K104: the `searching` event was sent
          let toolPending = false; // K35: a phone tool call was sent; the app runs it and sends a tool_round
          let serverTool: { name: SpotifyToolName; input: Record<string, unknown> } | null = null; // K36, run after the turn
          let serverToolDone: { name: string; status: string; playing?: string } | null = null;
          // K13.1: the developed answer after [[MER]]: its own post-processing, sent as more_delta, kept for done
          let inMore = false;
          let markBuf = "";
          let moreText = "";
          const morePost = new AnswerPost({ previousAnswers: [], trimQuestion: false, tutor, heard: body.fragment, language: body.language });
          const sendMore = (t: string) => {
            if (!t || closed || moreText.length >= 2000) return;
            const cut = t.slice(0, 2000 - moreText.length);
            moreText += cut;
            send("more_delta", { text: cut });
          };
          const pushMore = (t: string) => sendMore(morePost.push(t));
          // K13 (live: the short part was 103 words p50): the spoken part ends after two sentences or ~35 words at a
          // sentence end; what the model wrote beyond that is the start of the developed answer
          let shortDone = false;
          let shortFinished = false;
          let shortSentences = 0;
          let shortWords = 0;
          const sayShort = (t: string) => {
            if (!t) return;
            if (shortDone) {
              sendMore(t);
              return;
            }
            const wordsIn = (x: string) => (x.match(/[\p{L}\p{N}]+/gu) ?? []).length;
            let cut = -1;
            for (const m of t.matchAll(/[.!?](?=\s|$)/gu)) {
              shortSentences++;
              if (shortSentences >= 2 || shortWords + wordsIn(t.slice(0, m.index! + 1)) >= 35) {
                cut = m.index! + 1;
                break;
              }
            }
            if (cut < 0) {
              shortWords += wordsIn(t);
              deliver(t);
              return;
            }
            deliver(t.slice(0, cut));
            shortDone = true;
            const rest = t.slice(cut).replace(/^\s+/u, "");
            if (rest) sendMore(rest);
          };
          let searchMarked = false;
          // K117 (D256): the model's crisis marker is checked once when the code layer saw no danger in what was said;
          // only a clear "nej" ignores it, anything else (an error, a time-out, "ja", another reply) keeps the crisis answer
          let markerChecked = false;
          let markerIgnored = false;
          let markerResult: "ignored" | "kept" | null = null; // O96: in done, so the live eval counts each checked marker
          let markedMeta: Meta | null = null;
          let afterMarker = ""; // K117: text that came with the marker (Auto: after the meta line)
          const markerCheck = async (): Promise<boolean> => {
            if (markerChecked) return false;
            markerChecked = true;
            if (fragLevel !== null || otherLevels.some(Boolean) || !provider0) return false;
            markerResult = "kept"; // until a clear "nej"
            let reply = "";
            try {
              for await (const c of provider0.stream({
                system: CRISIS_CHECK_PROMPT,
                user: `<utterance>${sanitizeTagged(body.fragment.slice(0, 600))}</utterance>`,
                maxTokens: 5,
                cacheSystem: true,
                noThinking: true,
                signal: AbortSignal.timeout(4000),
              })) if (c.type === "text") reply += c.text;
            } catch (e) {
              console.warn("crisis_marker_check_failed", e instanceof Error ? e.message.slice(0, 120) : String(e));
              return false;
            }
            const no = /^\s*nej[.!]?\s*$/iu.test(reply);
            if (no) markerResult = "ignored";
            console.warn(JSON.stringify({ event: no ? "crisis_marker_ignored" : "crisis_marker_kept", mode: body.mode, reply: reply.trim().slice(0, 10) }));
            return no;
          };
          let retrySystem = systemPrompt;
          let retryTools = tools;
          let searched = false;
          let emptyRetried = false; // Toby T17 w22: an answer that came out empty is asked for once more, without tools
          const rizzCount = rizz ? suggestionCount(body) : 0; // D72: 1 by default, max 5 when asked
          let previewSent = false;
          let previewText: string | null = null;
          const emit = (ev: ParserEvent) => {
            if (ev.type === "meta" && ev.meta.self_harm_risk && !markerIgnored) {
              markedMeta = ev.meta; // K117: sent after all when the check says "nej"
              crisisMarked = true; // K23: the model's own flag (Auto): the crisis answer, whatever is_question says
              stop = true;
              return;
            }
            if (ev.type === "meta") {
              const m = {
                reconstructed_question: ev.meta.reconstructed_question,
                confidence: ev.meta.confidence,
                is_question: ev.meta.is_question,
                needs_confirmation: ev.meta.needs_confirmation,
                answer_type: ev.meta.answer_type,
                relation: ev.meta.relation ?? null,
                ...(appCmd ? { app_command: appCmd } : {}), // K10.1: unsure (< 0.8): the app may offer it
              };
              if (silenceOn && ev.meta.is_question) {
                pendingMeta = m; // D75: sent with the first spoken text
              } else {
                metaMs = now() - t0;
                send("meta", m);
              }
              if (!ev.meta.is_question) {
                status = "not_question";
                stop = true;
              }
            } else if (twoLevel && !stop) {
              // K13.1: text before [[MER]] is the short answer (spoken), after it the developed one (more_delta)
              if (inMore) {
                pushMore(ev.text);
              } else {
                markBuf += ev.text;
                let i = markBuf.indexOf(MORE_MARK);
                // Toby T17b (after a web search the reply started with [[MER]]: empty short answer, nothing said):
                // a marker before any short text is dropped, and what follows is the short answer
                if (i >= 0 && !markBuf.slice(0, i).trim() && post.chars.raw === 0 && ttftMs === null) {
                  markBuf = markBuf.slice(i + MORE_MARK.length).replace(/^\s+/u, "");
                  i = markBuf.indexOf(MORE_MARK);
                }
                if (i >= 0) {
                  // the short answer is complete: flush every held sentence now (a held last sentence came only at the end)
                  sayShort(post.push(markBuf.slice(0, i) + "\n"));
                  sayShort(post.finish());
                  shortFinished = true;
                  inMore = true;
                  const rest = markBuf.slice(i + MORE_MARK.length);
                  markBuf = "";
                  if (rest) pushMore(rest);
                } else {
                  // keep a possible start of the marker ("[", "[[M" …) for the next chunk
                  const keep = /\[(?:\[(?:M(?:E(?:R(?:\])?)?)?)?)?$/u.exec(markBuf)?.[0] ?? "";
                  const say = markBuf.slice(0, markBuf.length - keep.length);
                  markBuf = keep;
                  if (say) sayShort(post.push(say));
                }
              }
              if (silenceOn && post.silenceMarked) stop = true;
              if (post.silencedLate) stop = true;
            } else {
              if (!stop) deliver(post.push(ev.text));
              else if (crisisMarked && !markerChecked) afterMarker += ev.text; // K117: said if the check says "nej"
              if (silenceOn && post.silenceMarked) stop = true; // D75: nothing more will be said
              if (post.silencedLate) stop = true; // 2026-11-08: marker after text: say nothing more
            }
          };
          const feed = (text: string) => {
            for (const ev of parser.push(text)) emit(ev);
          };
          const flushHead = () => {
            if (headBuf === null) return;
            const h = headBuf.replace(/\[\[VET\]\]\s*/iu, "");
            headBuf = null;
            if (h) feed(h);
          };
          const handle = (chunk: LLMChunk) => {
            if (chunk.type === "cite") {
              post.addCited(chunk.cited);
              return;
            }
            if (chunk.type === "source") {
              if (holding && foundPages.length < 5) foundPages.push(chunk.url); // K116: the page to answer from again
              return; // only the K19 link search and K116 ask for sources
            }
            if (chunk.type === "searching") {
              webUsed = true; // O91 N5: the 80-word cap of a searched answer
              // K104 (D233): the app plays a quiet tone after 1.5 s instead of spoken filler (D46); once per answer
              if (!searchingSent && ttftMs === null) {
                searchingSent = true;
                send("searching", { tool: chunk.tool, ms: Math.round(now() - t0) });
              }
              return;
            }
            if (chunk.type === "tool_use" && isSpotifyTool(chunk.name)) {
              const input = spotifyOn ? validateSpotifyInput(chunk.name, chunk.input) : null;
              if (!input || toolPending || serverTool) {
                console.warn(JSON.stringify({ event: "tool_call_dropped", name: chunk.name, valid: !!input }));
                return;
              }
              serverTool = { name: chunk.name, input };
              return;
            }
            if (chunk.type === "tool_use") {
              // K35: validated before anything reaches the app; an unknown tool or bad input is dropped (logged)
              const input = isPhoneTool(chunk.name) ? validatePhoneInput(chunk.name, chunk.input, body.fragment) : null;
              if (!input || !isPhoneTool(chunk.name) || toolPending) {
                console.warn(JSON.stringify({ event: "tool_call_dropped", name: chunk.name.slice(0, 40), valid: !!input }));
                return;
              }
              toolPending = true;
              flushMeta();
              if (ttftMs === null) ttftMs = now() - t0;
              send("tool_call", { id: chunk.id, name: chunk.name, input, confirm: confirmText(chunk.name, input), kind: toolKind(chunk.name) });
              console.log(JSON.stringify({ event: "tool_call", name: chunk.name, mode: body.mode }));
              return;
            }
            if (chunk.type === "usage") {
              if (chunk.inputTokens !== undefined) inputTokens = chunk.inputTokens;
              if (chunk.outputTokens !== undefined) outputTokens = chunk.outputTokens;
              if (chunk.cacheReadTokens !== undefined) cacheRead = chunk.cacheReadTokens;
              if (chunk.cacheWriteTokens !== undefined) cacheWrite = chunk.cacheWriteTokens;
              if (chunk.webSearches !== undefined) webSearches = chunk.webSearches;
              return;
            }
            if (calib) {
              calibBuf += chunk.text;
              return;
            }
            if (rizz) {
              rizzBuf += chunk.text;
              // The model finished its pick (complete TOP line): answer now instead of waiting for the stream to end.
              const done = rizzBuf.slice(0, rizzBuf.lastIndexOf("\n") + 1);
              if (done && rizzReady(done, rizzCount)) stop = true;
              // D63: the first line is the model's strongest: show it at once, the full list follows.
              if (!previewSent) {
                const first = previewSuggestion(done);
                if (first) {
                  previewSent = true;
                  previewText = first;
                  if (ttftMs === null) ttftMs = now() - t0;
                  send("suggestion_preview", { text: numbersToSpeech(first) });
                }
              }
            } else if (headBuf !== null) {
              // K16.1: the first characters decide whether the model asked for a search ([[SÖK]])
              headBuf += chunk.text;
              const head0 = headBuf.replace(/^\s*\[\[REL [^\]]*\]\]\s*/u, "");
              if (/^\s*\[\[REL/u.test(headBuf) && !headBuf.includes("]]")) return; // the relation tag is not complete yet
              if (/^\s*\[\[(?:V(?:E(?:T(?:\])?)?)?)?$/iu.test(head0)) return; // the [[VET]] marker is not complete yet
              // O102 P5 (Oscar): [[KRIS]] may come after [[VET]] (two first-line rules): still the whole reply
              const afterVet = head0.replace(/^\s*\[\[VET\]\]\s*/iu, "");
              if (afterVet !== head0 && /^\s*\[(?:\[(?:K(?:R(?:I(?:S(?:\])?)?)?)?)?)?$/iu.test(afterVet)) return; // [[KRIS]] not complete yet
              if (/^\s*\[\[KRIS\]\]/iu.test(afterVet)) {
                crisisMarked = true; // K23: the model's own safety layer (direct modes)
                headBuf = null;
                stop = true;
              } else if (/^\s*\[\[S[ÖO]K\]\]/iu.test(head0) && askSearch) {
                searchMarked = true;
                headBuf = null;
                stop = true;
              } else if (head0.replace(/\s+/g, "").length >= 8 || (!/^\s*\[/.test(head0) && head0.trim().length > 0)) {
                flushHead();
              }
            } else feed(chunk.text);
          };

          try {
            if (parser.presetMeta && !rizz && !calib) emit({ type: "meta", meta: parser.presetMeta });
            let r = first;
            for (let attempt = 0;; attempt++) {
              for (;;) {
                while (!r.done && !stop && !closed) {
                  handle(r.value);
                  if (stop || closed || post.duplicate) break;
                  r = await it.next();
                }
                // K117 (D256): the model's marker with nothing in the code layer: one check; a clear "nej" goes on with
                // the same answer (Auto: the text after the meta line), else the crisis answer
                if (crisisMarked && attempt === 0 && !closed && await markerCheck()) {
                  crisisMarked = false;
                  markerIgnored = true;
                  stop = false;
                  const mm = markedMeta as Meta | null; // set in emit()
                  if (mm) emit({ type: "meta", meta: { ...mm, self_harm_risk: false } });
                  if (afterMarker) deliver(post.push(afterMarker));
                  afterMarker = "";
                  if (!r.done) {
                    r = await it.next();
                    continue;
                  }
                }
                break;
              }
              if (crisisMarked) break;
              if (rizz || calib || closed) break;
              let note: string | null = null;
              let history = body.context.recent_qa;
              if (markerIgnored && attempt === 0 && ttftMs === null && !stop && !closed && post.chars.raw === 0) {
                // K117: the marker was all the model wrote; once more (a new marker then gives the crisis answer)
                note = "A second check found no sign of crisis in the fragment: answer it as the ordinary request it is.";
                headBuf = direct && !plan ? "" : null;
              } else if (post.duplicate) {
                note =
                  "Your previous reply repeated an earlier answer. The fragment is a new request: answer only the fragment.";
                const m = post.dup.matched;
                if (m) history = history.filter((x) => x.a !== m);
              } else if (searchMarked && attempt === 0) {
                // K16.1: the model is not sure: search once (within the web caps), or say it does not know
                const wl = await webLimit(user.id);
                if (wl.allowed) {
                  retrySystem = systemPrompt.replace(SEARCH_MARK_RULE, "") + webPrompt(body.language);
                  retryTools = webTools({ search: true, fetch: false });
                  searched = true;
                  note = "Search the web for this question and answer from the sources.";
                } else {
                  retrySystem = systemPrompt.replace(SEARCH_MARK_RULE, "");
                  note = NO_GUESS_NOTE;
                }
                stop = false;
                console.warn("search_marked", JSON.stringify({ allowed: wl.allowed }));
              } else {
                flushHead();
                if (!stop) { for (const ev of parser.finish()) emit(ev); }
                const fin = shortFinished ? "" : post.finish();
                // K1.4: "förhör mig" never repeats a question of this session (held until here, nothing was sent)
                const repeated = quiz && attempt === 0 && !stop && isRepeatedQuestion(fin, askedQuestions(body));
                if (!repeated) (twoLevel ? sayShort : deliver)(fin);
                if (repeated) {
                  note =
                    "Your previous check question was already asked in this session (see <already_asked>). Ask ONE different check question about another part of the topic.";
                } else if (holding && attempt === 0 && !stop && !closed && (held.trim() || nearBuf.trim()) && !post.source) {
                  // K116 (D254): the held recipe/instruction has no source line: once more, from the page the search found
                  const pageUrl = foundPages[0];
                  note = pageUrl
                    ? `Your previous answer did not end with the källa line. Answer again ONLY from this page: ${pageUrl} (fetch it with web_fetch), in the same form, and end with "källa: <domain>". If the page does not give it, say so in one sentence.`
                    : 'Your previous answer did not end with the källa line. Search again and answer ONLY from a page you found, and end with "källa: <domain>".';
                  if (pageUrl && need) retryTools = webTools({ ...need, search: false, fetch: true });
                  console.warn("held_no_source", JSON.stringify({ lookup: need?.lookup ?? null, page: !!pageUrl, words: answerWords }));
                  held = "";
                  nearBuf = "";
                  answerChars = 0;
                  answerWords = 0;
                  webCapped = false;
                } else if (post.unverifiedQuote && ttftMs === null && !stop) {
                  // K11: the quote was not in what the search gave: nothing was said yet, ask for own words
                  note =
                    "The quote you gave was not found word for word in the search results. Do not quote anything: start with \"Jag kan inte citera det ordagrant, men\" followed by the person's name, and say in your own words what the person writes or says about it, without quotation marks, and name a work only when you are sure the person wrote it.";
                } else if (post.questionOnly && !stop) {
                  note =
                    "Your previous reply only asked the user a question. Answer directly with the most likely interpretation and do not ask anything back.";
                } else if (plan?.kind === "interview" && post.interviewMetaOnly && ttftMs === null && !stop) {
                  // Oscar 2026-11-08: an interview answer is never empty
                  note =
                    "Your previous reply only talked about facts that are not given. Answer the interviewer's question directly in first person with what you bring to the role, and never mention what is missing.";
                } else if (ttftMs === null && !stop && !closed && !emptyRetried && parser.meta?.is_question && !silenceOn && !(holding && (held.trim() || nearBuf.trim()))) {
                  // Toby T17 w22 ("hur stort är Grönland", 2 of 2 after a web search): nothing could be spoken.
                  // One more try without tools before the app is told empty_answer; the reason is logged (counts only).
                  console.warn("empty_retry", JSON.stringify({ mode: body.mode, attempt, searched, out: outputTokens ?? 0, chars: post.chars, silent: post.silent, dup: post.duplicate, q_only: post.questionOnly }));
                  emptyRetried = true;
                  retryTools = undefined;
                  // T17 "hur många bor i Sverige": the web prompt (sources, "källa:") made the extra try empty too
                  retrySystem = systemPrompt.replace(SEARCH_MARK_RULE, "");
                  note = EMPTY_RETRY_NOTE;
                }
              }
              if (!note || (attempt > 0 && !(emptyRetried && note === EMPTY_RETRY_NOTE && attempt < 2))) break;
              // regenerate once (nothing of the first attempt was sent to the client)
              status = "ok";
              carry.input += inputTokens ?? 0;
              carry.output += outputTokens ?? 0;
              carry.cacheRead += cacheRead;
              carry.cacheWrite += cacheWrite;
              inputTokens = outputTokens = null;
              cacheRead = cacheWrite = 0;
              acs[attempt].abort();
              try {
                await it.return?.();
              } catch { /* already finished */ }
              const ac2 = new AbortController();
              acs.push(ac2);
              retries++;
              if (pickModel(retryTools)) modelUsed = pickModel(retryTools)!;
              it = llm.stream({
                system: retrySystem,
                user: userFor({ ...body, context: { ...body.context, recent_qa: history } }, {
                  ...baseExtras,
                  note,
                }),
                maxTokens: searched ? Math.max(maxTokens, 600 + 80) : maxTokens,
                cacheSystem: true,
                ...(systemTail ? { systemTail } : {}),
                tools: retryTools,
                ...(isRizz && cfg.rizzModel ? { model: cfg.rizzModel } : {}),
                ...(tutorModel ? { model: tutorModel, noThinking: !wordProblem, think: wordProblem } : {}),
          ...(careful ? { think: true } : {}),
                ...(pickModel(retryTools) ? { model: pickModel(retryTools) } : {}),
                signal: ac2.signal,
              })[Symbol.asyncIterator]();
              // T17b: the two-level state belongs to one attempt (a retry's text went to "more" and was never said)
              inMore = false;
              markBuf = "";
              shortFinished = false;
              shortDone = false;
              shortSentences = 0;
              post = new AnswerPost({
                previousAnswers: [],
                trimQuestion: false,
                firstLineOnly: plan?.kind === "socialline",
            socialLine: plan?.kind === "socialline", // K103 (O86 B5)
                relationTag,
                web: (webOn || !!need || searched) && !emptyRetried,
                dropEnglish: !!phoneTools && body.language === "sv",
            language: body.language, // K115 (D253)
                source: textReq,
                tutor,
                silence: silenceOn,
                inputMeta: silenceOn,
                heard: body.fragment,
                quizOnly: quiz || counterQ,
                subjectKnown: tutor && body.persona === "tutor" && !!body.personaSetup,
                interview: plan?.kind === "interview",
                interviewSay: plan?.kind === "interview" && (plan.task === "interview_question" || plan.task === "interview_improve"),
                missingFact: missing ?? undefined,
                quoteCheck,
              });
              r = await it.next();
            }
            if (rizz) {
              // D43: one `suggestions` event (2-3 options, best first), nothing else.
              // After an early stop the last line may be cut mid-sentence: only complete lines count.
              let options = pickSuggestions(
                stop ? rizzBuf.slice(0, rizzBuf.lastIndexOf("\n") + 1) : rizzBuf,
                true,
                undefined,
                rizzCount,
              );
              // the preview was shown first: the final list keeps it first
              if (previewText && options.length) {
                options = [previewText, ...options.filter((o) => o !== previewText)].slice(
                  0,
                  rizzCount,
                );
              }
              if (!options.length) {
                options = FALLBACK_SUGGESTIONS.slice(
                  0,
                  rizzCount,
                );
                status = "filtered";
                console.log(JSON.stringify({ event: "suggestions_filtered", ...filterReasons(rizzBuf) }));
              }
              if (ttftMs === null) ttftMs = now() - t0;
              metaMs = ttftMs;
              send("suggestions", options.map(numbersToSpeech));
            } else if (calib) {
              calibration = finalizeCalibration(calibBuf, body.social?.calibration ?? "");
              if (ttftMs === null) ttftMs = now() - t0;
              metaMs = ttftMs;
            } else if (stop && !closed && status !== "ok") {
              deliver(post.finish()); // truncated: speak the tail that was held back
            }
            if (twoLevel) {
              if (!inMore && markBuf && status !== "truncated") sayShort(post.push(markBuf)); // no marker came
              markBuf = "";
              if (inMore) sendMore(morePost.finish());
            }
            flushNear();
            // K116 (D254): the held answer is said now, whole; without its source line the fixed sentence instead
            if (holding) {
              holding = false;
              const text = held.trim();
              held = "";
              if (!closed && !crisisMarked && !crisisLate && status === "ok" && (text || webUsed)) {
                if (text && post.source) emitText(text);
                else {
                  heldFallback = true;
                  answerChars = answerWords = 0;
                  const en = body.language === "en";
                  emitText(need?.lookup === "howto"
                    ? (en ? "I couldn't find instructions with a reliable source." : "Jag hittade ingen instruktion med en säker källa.")
                    : (en ? "I couldn't find a recipe with a reliable source." : "Jag hittade inget recept med en säker källa."));
                  console.warn("held_fallback", JSON.stringify({ lookup: need?.lookup ?? null, retried: retries > 0 }));
                }
              }
            }
            // K36: a Spotify tool the model chose runs now; Lumen says one sentence written in code
            const st = serverTool as { name: SpotifyToolName; input: Record<string, unknown> } | null; // set in handle()
            if (st && !closed && !crisisMarked && !crisisLate) {
              const res = await deps.runSpotify!(user.id, st.name, st.input);
              console.log(JSON.stringify({ event: "server_tool", name: st.name, status: res.status }));
              status = "ok";
              emitText((answerChars ? " " : "") + res.say);
              serverToolDone = { name: st.name, status: res.status, ...(res.playing ? { playing: res.playing } : {}) };
            }
            // O42 (live 1/6): the model wrote its crisis marker for "Lumen, spela musik". A short, addressed phone command in
            // which the code layer finds no crisis sign at all (crisis.ts, also the other speakers) is not a crisis; any real
            // crisis word is caught by the code layer before the model (B1 unchanged)
            if ((crisisMarked || crisisLate) && phoneTools && fragLevel === null && !otherLevels.some(Boolean) &&
              isShortPhoneCommand(body.fragment)) {
              console.warn(JSON.stringify({ event: "crisis_marker_ignored", mode: body.mode, reason: "phone_command" }));
              crisisMarked = false;
              crisisLate = false;
            }
            // O42: a help line ("ring Bris") or plain music ("spela musik") the model did not act on: code makes the
            // call (the app runs it; iOS asks before a call, B6 numbers only)
            const offered = (name: string) => phoneOffer.includes(name);
            const codeCall = phoneTools && !toolPending && !st && !closed && !crisisMarked && !crisisLate && !body.toolRound
              ? (offered("call_contact") && helpLineCall(body.fragment)
                ? { name: "call_contact" as const, input: { number: helpLineCall(body.fragment)! } }
                : offered("music_open") && plainMusicRequest(body.fragment)
                ? { name: "music_open" as const, input: { query: plainMusicRequest(body.fragment)! } }
                : null)
              : null;
            if (codeCall) {
              toolPending = true;
              flushMeta();
              if (ttftMs === null) ttftMs = now() - t0;
              status = "ok";
              send("tool_call", { id: `toolu_lumen${crypto.randomUUID().replace(/-/g, "").slice(0, 16)}`, name: codeCall.name, input: codeCall.input, confirm: null, kind: toolKind(codeCall.name) });
              console.log(JSON.stringify({ event: "tool_call", name: codeCall.name, mode: body.mode, by: "code" }));
            }
            // O41: a request to the phone that ended in nothing said and no tool (the English reasoning was dropped):
            // one short Swedish question instead of silence
            if (
              phoneTools && !toolPending && !st && !closed && answerChars === 0 && !crisisMarked && !crisisLate &&
              (status === "ok" || status === "filtered") && ACTION_REQUEST.test(body.fragment)
            ) {
              status = "ok";
              emitText(/(?<![\p{L}])(?:ring|ringa|slå en signal)(?![\p{L}])/iu.test(body.fragment)
                ? "Vem vill du att jag ska ringa?"
                : "Jag uppfattade inte riktigt vad jag skulle göra. Säg det en gång till.");
            }
            // K117 (D256): a late marker (after text) with nothing in the code layer: one check; a clear "nej" adds nothing
            if (crisisLate && !crisisMarked && !closed && await markerCheck()) crisisLate = false;
            // K23: the model flagged a crisis (Auto meta or [[KRIS]]): the fixed caring answer, never silence
            if (crisisMarked || crisisLate) {
              const crisisSay = crisisText(aboutOther(body.fragment) || plan ? "other" : "self", body.language === "en" || supportEnglish(body.fragment, req.headers.get("x-earmind-lang") ?? ""));
              if (crisisMarked && ttftMs === null) {
                pendingMeta = null;
                metaMs = now() - t0;
                send("meta", {
                  reconstructed_question: body.fragment, confidence: 1, is_question: true, needs_confirmation: false,
                  answer_type: "fact", relation: null, safety: "crisis",
                });
              }
              status = "ok";
              emitText((crisisLate ? " " : "") + crisisSay);
              console.warn(JSON.stringify({ event: "crisis_answer", mode: body.mode, who: "model", late: crisisLate && !crisisMarked }));
            }
            if (stop) abortAll();
            if (parser.headerFailed) {
              console.warn(JSON.stringify({ evt: "header_parse_failed", mode: body.mode }));
            }
            // D75: the model chose silence, or only meta comments were written: tell the app to stay quiet.
            if (silenceOn && status === "ok" && ttftMs === null && post.silent) {
              silenced = true;
              status = "not_question";
              pendingMeta = null;
              metaMs = now() - t0;
              send("meta", {
                reconstructed_question: parser.meta?.reconstructed_question ?? body.fragment,
                confidence: parser.meta?.confidence ?? 1,
                is_question: false,
                needs_confirmation: false,
                answer_type: parser.meta?.answer_type ?? answerType,
                relation: null,
              });
            }
            flushMeta();
            if (status === "ok" && parser.meta?.is_question && ttftMs === null) {
              status = "empty_answer";
              console.warn("empty_final", JSON.stringify({ mode: body.mode, persona: body.persona ?? null, searched, retries, chars: post.chars, silent: post.silent, dup: post.duplicate, q_only: post.questionOnly }));
              send("error", {
                code: "empty_answer",
                message: "Model returned no answer",
                fallback: true,
              });
            }
            const r2 = (n: number | null) => (n === null ? null : Math.round(n));
            send("done", {
              answered: !post.silencedLate &&
                (status === "ok" || status === "truncated" || status === "filtered"),
              // 2026-11-08: the model put [[TYST]] after text it had already streamed: the app drops the answer
              ...(post.silencedLate ? { retract: true } : {}),
              timing: {
                meta_ms: r2(metaMs),
                ttft_ms: r2(ttftMs),
                llm_first_token_ms: r2(llmFirstTokenMs),
                total_ms: Math.round(now() - t0),
              },
              breakdown: {
                auth_ms: r2(tAuth),
                body_ms: r2(tBody),
                limits_ms: r2(limitsMs),
                llm_first_chunk_ms: r2(llmFirstTokenMs),
                direct,
                cold,
                answer_type: answerType,
                answer_type_model: direct ? null : parser.meta?.answer_type ?? null, // O106 L4: the model's own (none in direct mode), next to the server's hint
                continuation,
              },
              usage: {
                input_tokens: inputTokens,
                output_tokens: outputTokens,
                cache_read_tokens: cacheRead,
                cache_write_tokens: cacheWrite,
                web_searches: webSearches,
                model: modelUsed,
                est_cost_usd: usage("ok").est_cost_usd,
              },
              summary: noSummary || crisisMarked || crisisLate ? null : post.summary ?? (twoLevel ? morePost.summary : null),
              ...(crisisMarked || crisisLate ? { safety: "crisis" } : {}),
              ...(twoLevel ? { more: moreText.trim() || null } : {}),
              relation: post.relation ?? parser.meta?.relation ?? null,
              source: post.source,
              // O93: a searched answer whose model named no source: marked (and logged), never given one it did not use
              ...(heldFallback ? { source_fallback: true } : {}),
              ...(markerResult ? { crisis_marker: markerResult } : {}),
              // O102 P4 (Oscar): also a question that had to be searched (forceSearch) but was answered without a search
              ...((webSearches > 0 || webUsed || forceSearch) && !post.source && !textOn && !heldFallback
                ? (console.log("web_answer_no_source", JSON.stringify({ searches: webSearches, words: answerWords, forced: forceSearch })), { source_missing: true })
                : {}),
              memory_add: null,
              ...(webCapTest ? { web_cap_test: true } : {}),
              calibration,
              ...(toolPending ? { tool_pending: true } : {}),
              ...(serverToolDone ? { server_tool: serverToolDone } : {}),
              // K40: the check question's answer key for the app (Scribe keyterms, A62) and for grading the reply
              ...((() => {
                const k = post.quizKeyLine ? parseQuizKey(post.quizKeyLine) : null;
                return k ? { quiz_key: k } : {};
              })()),
              ...(soundVerdict ? { quiz_sound: { verdict: soundVerdict.verdict, ...(soundVerdict.answer ? { answer: soundVerdict.answer } : {}) } } : {}),
            });
            doneSent = !closed;
          } catch (e) {
            if (!closed) {
              const he = providerErrorToHttp(e);
              status = he.code;
              send("error", { code: he.code, message: he.message, fallback: true });
            }
          } finally {
            abortAll(); // no-op if already finished; releases the upstream connection otherwise
            try {
              await it.return?.();
            } catch { /* provider already failed */ }
            // D80: the client aborted (the app redoes its preliminary answer when the user keeps talking):
            // the request does not count against the user's own minute/day allowance. Network, global and
            // new-user windows stay counted, so aborting cannot buy free answers.
            const aborted = closed && !doneSent;
            if (aborted) {
              status = "aborted";
              try {
                // Oscar 2026-11-08: the new-session window is given back as well (network and global stay counted)
                const newWin = appExtra.filter((c) => c.key.includes(":new:u:"))
                  .map((c) => ({ key: c.key, windowSec: c.windowSec }));
                await deps.rateLimiter.release?.([...userWindows("answer", user.id), ...newWin], 1, countedAt);
              } catch (e) {
                console.error("rate_release_failed", e instanceof Error ? e.message : String(e));
              }
            }
            const rec = usage(status);
            console.log(JSON.stringify({
              evt: "answer",
              ...rec,
              user_id: undefined,
              auth_ms: Math.round(tAuth),
              limits_ms: limitsMs === null ? null : Math.round(limitsMs),
              llm_first_chunk_ms: llmFirstTokenMs === null ? null : Math.round(llmFirstTokenMs),
              cache_read: cacheRead,
              direct,
              cold,
              answer_type: answerType,
              continuation,
            }));
            try {
              await deps.recordUsage(rec);
            } catch (e) {
              console.error("usage_log_failed", e instanceof Error ? e.message : String(e));
            }
            if (!closed) {
              closed = true;
              try {
                controller.close();
              } catch { /* already closed */ }
            }
          }
        },
        cancel() {
          closed = true;
          abortAll();
        },
      });

      return new Response(stream, { status: 200, headers: { ...SSE_HEADERS, ...CORS_HEADERS } });
    } catch (e) {
      return errorResponse(toHttpError(e));
    }
  };
}

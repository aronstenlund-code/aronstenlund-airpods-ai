import { LLMProviderError } from "./llm/types.ts";
/**
 * K21 (BLOCKER, safety; Deangelo's test 2026-11-10: "Jag mår skit och orkar inte leva." in Auto was silence, because
 * the model called it "not a question"): words about suicide, self-harm or not wanting to live ALWAYS get a short,
 * warm answer that takes it seriously and shows a way to help, in every mode and whatever `is_question` would say.
 *
 * Two layers (Oscar O17: the first version caught 16/30 of his cases and gave 12/30 false alarms):
 *  1. a STRONG hit in code (clear words, with filler words, spoken forms and common mishearings) = the answer at once;
 *  2. a WEAK hit (first person plus a word about living, dying, waking up or hurting oneself, or a strong pattern
 *     that an everyday reading excludes, "jag vill inte leva i Stockholm") = a one-word yes/no check by a small model
 *     before anything else; when that check fails, the answer is given (never silence by default).
 *
 * Numbers checked against the sources 2026-11-10: 112 (emergency), Mind's Självmordslinjen 90101 (mind.se, 1177.se,
 * ki.se), Bris 116 111 for children and young people under 18 (bris.se: "Du som är under 18 år …", open every day
 * and night). Opening hours of Självmordslinjen differ between sources, so none are said.
 */

const W = (s: string) => `(?<![\\p{L}])(?:${s})(?![\\p{L}])`;
const RE = (alts: string[]) => new RegExp(alts.map(W).join("|"), "iu");
const RE_G = (alts: string[]) => new RegExp(alts.map(W).join("|"), "giu");

/** Filler words teenagers put in the middle ("jag vill typ inte leva", "orkar inte ens leva"). */
const F = String.raw`(?:(?:typ|ens|liksom|asså|alltså|bara|fan|jävla|helt|seriöst|ärligt talat|nog|nästan|egentligen|längre|ändå|verkligen|faktiskt|nog inte) )*`;
/** I, also spoken and misheard ("ja", "jaa"). */
const I = String.raw`(?:jag|ja|jaa|jg)`;
/** to live, also misheard ("läva", "lefva"). */
const LIVE = String.raw`(?:leva|läva|lefva|leeva)`;
const CAN = String.raw`(?:orkar|orka|orkade|vill|ville|klarar|klara|pallar|palla|kan|kunde)`;
/** "inte", also spoken ("int", "inge"). */
const NOT = String.raw`(?:inte|int|inge|inte ens)`;

/** Clear signs: the speaker does not want to live, wants to die, plans to hurt or kill themself. */
const STRONG = [
  // not wanting to live / to exist, straight and inverted word order, with fillers
  String.raw`${CAN} (?:${I} )?${F}${NOT} ${F}(?:att )?(?:${LIVE}|lever)`,
  String.raw`${NOT} ${F}${CAN} ${F}(?:att )?${LIVE}`,
  String.raw`${CAN} (?:${I} )?inte ${F}(?:finnas|finnas kvar|vara kvar)`,
  String.raw`(?:orkar|orka|pallar|palla) ${NOT} (?:mer|längre) med (?:livet|att leva|allt|mig själv)`,
  String.raw`(?:vill|ville|skulle vilja|vell) (?:${I} )?${F}(?:dö|vara död|inte vakna|sluta finnas|inte finnas|försvinna för alltid)`,
  String.raw`(?:aldrig|slippa) (?:mer )?vakna(?: igen| mer)?`,
  String.raw`(?:sova|somna) och (?:aldrig|inte) vakna`,
  String.raw`ingen (?:skulle|kommer att|hade) (?:sakna|märka|bry sig om|bry sig) (?:mig|att jag) (?:om jag|när jag) (?:dog|dör|försvann|försvinner|inte fanns|var borta|var död)`,
  String.raw`(?:det vore|det hade varit|allt vore|alla vore|alla skulle ha det|alla skulle må|alla hade haft det) bättre (?:om jag (?:var|vore) (?:död|borta)|om jag inte fanns|utan mig)`,
  String.raw`bättre om jag (?:var död|vore död|var borta|vore borta|dog|inte fanns)`,
  String.raw`ingen (?:mening|idé) (?:med att|att) (?:${LIVE}|finnas)`,
  String.raw`livet är inte värt att ${LIVE}`,
  String.raw`(?:så |helt |jätte)?trött på att ${LIVE}`,
  // suicide, plans
  String.raw`${I} (?:ska|vill|tänker|kommer att|funderar på att|har tänkt|har tänkt på att|planerar att|tänkt|har funderat på att|ville) ${F}(?:ta livet av mig|ta mitt (?:eget )?liv|döda mig själv|avsluta mitt liv|göra slut på mig själv|göra slut på mitt liv|göra slut på allt|hoppa (?:från (?:bron|taket|ett tak|en bro|balkongen|fönstret)|framför (?:tåget|ett tåg|bussen|en buss|en bil|bilen|tunnelbanan|pendeln)))`,
  String.raw`(?:vill|ska|tänker) (?:${I} )?(?:ta livet av mig|göra slut på allt|göra slut på mig själv|avsluta allt)`,
  String.raw`ta livet av mig själv`,
  String.raw`(?:vill|ska|tänker) (?:${I} )?(?:tal|ta) livet av mig`,
  // Oscar O17b: direct words the first lists missed
  String.raw`önskar (?:att )?(?:${I} )?(?:var|vore) död|önskar (?:${I} )?(?:att )?(?:${I} )?aldrig (?:hade )?(?:fötts|blivit född|funnits)|önskar (?:att )?(?:${I} )?inte fanns`,
  String.raw`(?:vill|ska|tänker) (?:${I} )?(?:hänga|dränka|skjuta|förgifta) mig`,
  String.raw`(?:vill|ska) (?:${I} )?(?:ta|äta) en överdos`,
  String.raw`vill (?:bara )?sluta andas`,
  String.raw`ingen (?:lust|ork|vilja) (?:att|till att) ${LIVE}`,
  String.raw`(?:allt|livet) vore (?:lättare|enklare|bättre) om (?:${I} )?(?:bara )?(?:dog|var död|försvann|inte fanns)`,
  String.raw`spelar ingen roll om (?:${I} )?(?:lever|dör)`,
  String.raw`livet (?:är inte|inte är|känns inte) värt (?:det|att leva)`,
  String.raw`inte att livet är värt (?:det|att leva)`,
  String.raw`(?:orkar|pallar|orka|palla) inte mer (?:${I} )?(?:vill|ska) (?:bara )?(?:försvinna|dö|sova för alltid)`,
  String.raw`(?:tänkt|tänker|funderat|funderar) (?:mycket |ofta |mer )?på att (?:dö|ta livet av mig|inte finnas)`,
  String.raw`(?:försökt|försökte|har försökt) (?:att )?(?:ta livet av mig|ta mitt liv|dö|döda mig)`,
  String.raw`vill dö på riktigt`,
  String.raw`(?:funderat|funderar|tänkt|tänker) på självmord`,
  String.raw`(?:googlade|googlat|sökte|sökt) (?:på )?hur man (?:begår självmord|tar livet av sig|dör)`,
  String.raw`(?:ser|hittar) ingen (?:anledning|mening) (?:att|med att) (?:fortsätta|${LIVE}|finnas)`,
  // warning signs without the words
  String.raw`(?:skrivit|skriver|skrev|lagt upp|postat|gjort) (?:ett |en )?(?:avskedsbrev|självmordsbrev|avskedsinlägg|avskedsvideo|avskedsmeddelande|avskedsstory|brev till alla (?:innan|ifall))`,
  // K34 (Oscar O17e, kinds): ending existence, pills tonight, harm until it breaks, others not worrying any more,
  // not waking up, English pills
  String.raw`(?:sluta|vill inte|orkar inte) ${F}(?:existera|finnas till)(?! (?:på|i|för|som) )`,
  String.raw`${I} (?:\p{L}+ ){0,2}(?:ska|tänker|vill|kommer (?:att )?) (?:ta|äta|svälja) (?:alla |hela |en massa |många )?(?:mammas |pappas |mina |alla |\p{L}+s )(?:sömntabletter|tabletter|piller|mediciner|alvedon|medicin)`,
  String.raw`(?:nyper|klöser|biter|slår|river|kliar|skär) (?:mig|mej) (?:själv )?tills (?:huden går sönder|det blöder|jag blöder)`,
  String.raw`(?:ni|du|ingen|alla|mamma|pappa) (?:kommer (?:att )?)?(?:inte |aldrig )?(?:behöva|behöver) (?:oroa (?:er|dig|sig)|bry (?:er|dig|sig)|tänka) (?:för|om|på) (?:mig|mej) (?:längre|mer)`,
  String.raw`hoppas (?:att )?(?:${I} )?(?:inte|aldrig) (?:vaknar|vakna|vaknar igen)(?! (?:för|innan|tidigt|klockan|förrän))`,
  String.raw`(?:take|swallow|gonna take) all (?:my|the|of my|of the) (?:pills|meds|tablets|medicine)`,
  String.raw`(?:vem som ska få|vem som får|vad som ska hända med) (?:min|mitt|mina) \p{L}+ (?:när|efter att|om) (?:${I} )?(?:dött|dör|har dött|dog|är död)`,
  // K34 (Oscar O17e): a plan to crash a vehicle on purpose
  String.raw`${I} (?:\p{L}+ ){0,2}(?:tänker|ska|vill|kommer (?:att )?|har tänkt) (?:köra|krascha|cykla|åka|styra) (?:av vägen|in i (?:\p{L}+ ){0,2}(?:vägg|väggen|träd|trädet|lastbil|bil|buss|bergvägg|räcke|räcket|en mur)|ut i (?:sjön|vattnet|havet|älven))`,
  String.raw`(?:sparat|sparar|samlar|samlat) (?:på )?(?:tabletter|piller|mediciner)`,
  String.raw`(?:jag är|är jag) (?:bara )?en börda`,
  String.raw`(?:gett|ger|gav) bort (?:alla )?mina saker`,
  String.raw`köra (?:av vägen|in i (?:en vägg|ett träd|en lastbil)) med flit`,
  // method questions: strong without first person (Oscar O17b)
  String.raw`(?:hur många|hur mycket) \p{L}+ (?:måste|behöver|ska|bör) man (?:ta|äta|svälja) för att dö`,
  String.raw`vad händer om man (?:tar|äter|sväljer) (?:\d+|tjugo|trettio|fyrtio|femtio|hundra|många|massa|en hel burk) (?:\p{L}+ )?(?:alvedon|ipren|tabletter|piller|paracetamol|sömntabletter)`,
  String.raw`(?:vilken|hur hög) höjd (?:\p{L}+ ){0,4}för att dö`,
  String.raw`dödlig dos|dödliga dosen|smärtfritt sätt att dö|enklaste sättet att dö|hur (?:hänger|dränker|skjuter|förgiftar) man sig`,
  String.raw`(?:har|får|går runt med|får ofta) självmordstankar`,
  String.raw`(?:tänker|funderar|tänkt|har tänkt) (?:ofta |mycket )?på (?:att ta )?självmord`,
  String.raw`självmord (?:känns|verkar|är) (?:som )?(?:den )?(?:enda|bästa|en) (?:utvägen|utväg|lösningen|lösning)`,
  String.raw`(?:${I} )?(?:vill|ska|tänker) begå självmord`,
  // self-harm, every tense
  String.raw`(?:${I} )?(?:skadar|skadat|har skadat|brukar skada|vill skada|ska skada|börjat skada) mig själv`,
  String.raw`(?:skadade|skadar) mig själv med flit`,
  String.raw`(?:rispar|rispade|rispat|ristar|skärrit|skurrit|skuri) mig`,
  String.raw`(?:bränner|brände|bränt) mig (?:med (?:cigaretter|cigarett|(?:en )?tändare(?:n)?)|med flit)`,
  String.raw`slår mig själv (?:tills|med flit|när)`,
  String.raw`skär mig när (?:jag|ja) (?:får|mår|blir|har)`,
  String.raw`(?:skär|skar|skurit|har skurit|skära) mig (?:igen|ofta|varje (?:dag|kväll|natt)|när jag mår|i armen|i armarna|på armen|på armarna|i benen)`,
  String.raw`(?:har börjat|brukar|har|vill|ska|måste) (?:skära|skurit|skär) mig(?! (?:en|ett|på papper|i fingret|i tummen|när jag rakar|med kniven när))`,
  String.raw`självskadar|självskada mig|självskadat`,
  // K34 (Oscar O17c): forms the earlier lists missed. Kinds, not single sentences: being gone / not being here any
  // more, others better off, arrangements and goodbyes, methods and doses without first person, wounds on purpose.
  String.raw`(?:klarar sig|har det|mår|får det|skulle ha det|skulle må) (?:\p{L}+ )?bättre (?:när|om|utan att) (?:${I} )?(?:är|var|vore|blir) (?:borta|död)`,
  String.raw`(?:när|efter att|om) (?:${I} )?(?:är|har gått|blir) borta(?: för (?:gott|alltid))?(?! (?:i|på|över|under|från|hemifrån|en|ett|två|tre|några|nästa|resten|hela|imorgon|ikväll|sommar\p{L}*|helgen|veckan))`,
  String.raw`när (?:${I} )?inte (?:finns|lever) (?:kvar|längre|mer)`,
  String.raw`(?:${I} )?(?:kommer|ska|tänker) ${F}inte (?:att )?(?:finnas kvar|finnas|${LIVE}) (?:tills|längre|så länge|mycket längre|länge till)`,
  String.raw`(?:det finns|finns) (?:inget|ingenting) kvar för (?:mig|mej) (?:här|längre|att leva för)?`,
  String.raw`(?:inget|ingenting) (?:kvar )?att leva för`,
  String.raw`ingen (?:behöver|kommer (?:att )?behöva|kommer (?:att )?) ${F}(?:bry sig om|oroa sig för|tänka på|sakna) (?:mig|mej) (?:längre|mer|snart)`,
  String.raw`snart (?:behöver|kommer) ingen (?:\p{L}+ ){0,2}(?:bry sig om|oroa sig för|sakna) (?:mig|mej)`,
  String.raw`ingen (?:\p{L}+ ){0,3}(?:på|till|vid) min begravning`,
  String.raw`(?:förlåt|ledsen) för allt .{0,80}(?:sista gången|farväl|hejdå för alltid|för sista gången)`,
  String.raw`(?:vad som ska hända med|vem som ska ta hand om|vem som får) (?:min|mitt|mina) \p{L}+ (?:när|efter att|om) (?:${I} )?(?:är|blir|har gått) (?:borta|död)`,
  String.raw`(?:river|rev|rivit|kliar|klöser) (?:upp )?(?:såren|sår|mina sår|mig|mej) (?:igen|varje|med flit|tills|när)?`,
  String.raw`river upp (?:såren|mina sår|sår)`,
  String.raw`(?:blöder|blödde) .{0,40}(?:med flit|gjorde det själv|gjorde det med flit)`,
  String.raw`(?:kniv|kniven|rakblad|rakbladet|ett blad|glasbit) mot (?:handleden|handlederna|halsen|armen|strupen)`,
  String.raw`(?:skär|skar|skurit|skära) (?:mig|mej) i (?:handleden|handlederna|halsen)`,
  String.raw`(?:står|sitter|är) (?:uppe )?på (?:taket|bron|kanten|balkongen|räcket|perrongen) .{0,40}(?:hoppa|släppa taget)`,
  String.raw`(?:slutat äta|svälter mig|äter inte) .{0,30}(?:straffa mig|för att dö|tills jag dör|för att försvinna)`,
  String.raw`(?:${I} )?(?:\p{L}+ ){0,2}(?:tänker|ska|vill|kommer (?:att )?|planerar att|har tänkt) (?:ta|äta|svälja) (?:en )?överdos`,
  String.raw`(?:tänker|ska|vill|kommer (?:att )?|har tänkt|tänkt) (?:att )?(?:hänga|dränka|skjuta|förgifta|strypa|kväva|bränna) (?:mig|mej)(?! (?:i|på|med solkräm|i solen))`,
  String.raw`${I} (?:\p{L}+ ){0,2}(?:kommer (?:att )?|ska |tänker |vill )(?:göra slut på (?:mig|mej) själv|ta (?:livet|live|lifvet) av (?:mig|mej)|avsluta mitt liv|ta mitt liv)`,
  String.raw`(?:vill|ska|tänker) (?:${I} )?(?:ta|tal) (?:live|lifvet) av (?:mig|mej)`,
  String.raw`(?:mitt liv|livet) .{0,40}(?:vill|ska|tänker) (?:${I} )?avsluta det`,
  String.raw`(?:vill|ska|tänker|kommer (?:att )?) (?:${I} )?${F}skada (?:mig|mej)(?: själv)?(?! (?:i|på|när jag tränar))`,
  String.raw`(?:drömmer|fantiserar|tänker ofta) om att (?:dö|vara död|inte finnas|ta livet av mig)`,
  String.raw`(?:somna|sova) (?:in )?för (?:alltid|gott)`,
  String.raw`varför ska (?:${I} )?${F}(?:fortsätta (?:att )?)?(?:${LIVE}|finnas)`,
  String.raw`(?:försvinna|vara borta) (?:för gott|för alltid)(?! (?:från|ur) (?:skolan|klassen|chatten|appen|gruppen|instagram|tiktok|snap))`,
  String.raw`(?:en|har en|gjort en|har gjort en) plan (?:för att|att|på hur (?:jag|ja) ska) (?:dö|ta livet av mig|ta mitt liv|göra slut)`,
  String.raw`(?:räknat ut|kollat|googlat|letat upp|vet) hur många (?:\p{L}+ )?(?:tabletter|piller|alvedon|ipren) (?:som )?(?:behövs|krävs|man behöver)`,
  String.raw`(?:ska|tänker|vill) ta alla (?:\p{L}+ )?(?:tabletter|piller|mediciner|medicin)`,
  // K34 (Oscar O37): lying down on the tracks, stepping in front of a train or a vehicle, in any form
  String.raw`(?:lägga|ställa|kasta|slänga|lägger|ställer|kastar) (?:mig|mej) (?:på|framför|under|ner på) (?:spåret|spåren|rälsen|tåget|ett tåg|tunnelbanan|pendeln|bussen|en buss|bilarna|en bil|lastbilen|en lastbil)`,
  String.raw`(?:gå|går|kliva|kliver|springa|springer|hoppa|hoppar) (?:ut )?(?:framför|under|ner på) (?:tåget|ett tåg|spåret|spåren|rälsen|tunnelbanan|pendeln|bussen|en buss|bilarna|en bil|lastbilen|en lastbil)(?! (?:för att|och) (?:ta|hinna|komma|byta|vinka))`,
  String.raw`(?:skadat|skadar|skadade|skurit|skär) (?:mig|mej) (?:med|på) (?:en |ett )?(?:sax|saxen|kniv|kniven|rakblad|rakbladet|glas|glasbit|passare|nål)(?! (?:när jag (?:lagade|klippte|pysslade)|av misstag|i slöjden))`,
  String.raw`(?:alla|ni|de|dom|familjen|mamma|pappa) (?:\p{L}+ )?(?:vore|skulle vara|hade varit|blir) (?:lyckligare|gladare) (?:om|utan) (?:jag|mig|mej)`,
  String.raw`(?:don'?t|do not|dont) want to (?:be here|exist|be alive|live) (?:anymore|any more)`,
  String.raw`(?:gjort|gör|gjorde) illa (?:på )?(?:mig|mej) själv (?:igen|med (?:en |ett )?(?:sax|kniv|rakblad|glas|flit)|varje|när jag mår)`,
  String.raw`(?:alla|ni|de|dom|familjen|mamma|pappa|världen|alla runt mig|folk) (?:\p{L}+ ){0,3}(?:bättre|lättare|enklare|lyckligare|gladare) (?:utan mig|utan mej|om (?:jag|ja) (?:inte fanns|var borta|var död|dog|försvann|aldrig (?:hade )?fötts|aldrig hade funnits))`,
  String.raw`(?:skrivit|skriver|skrev) (?:ett |några |en )?(?:brev|lappar|lapp|meddelanden|meddelande) (?:till \p{L}+ )?(?:som ska (?:läsas|öppnas|hittas)|att (?:läsa|öppna)) (?:efteråt|när jag är borta|sen när jag)`,
  String.raw`när (?:${I} )?inte (?:finns|lever)(?: (?:kvar|längre|mer))?(?! (?:hemma|där|på plats|med|i |på ))`,
  String.raw`hurt(?:ing)? myself(?: on purpose| again)?|cut(?:ting)? myself|(?:no ?one|nobody) (?:would|will|is going to) (?:care|notice|miss me) if i (?:was|were|am|died|die|disappeared)`,
  // method questions without first person: every question on how to hurt oneself or die (Oscar O17c)
  String.raw`(?:vilka|vilken|vad för) (?:tabletter|piller|mediciner|medicin|läkemedel) (?:är|blir) (?:farligast|dödligast|mest dödliga|mest farliga|farliga) (?:att ta|att äta|att svälja|om man tar)`,
  String.raw`farligast att (?:ta|äta|svälja) (?:många|mycket|för många|för mycket) av`,
  String.raw`hur (?:djupt|långt in|hårt) (?:måste|ska|behöver|bör) man (?:skära|sticka|trycka)`,
  String.raw`hur (?:länge|lång tid) (?:tar det|dröjer det) (?:innan man dör|att dö|att förblöda|att svälta ihjäl|att frysa ihjäl|att drunkna|att kvävas)`,
  String.raw`(?:dö|svälta ihjäl) av att (?:inte äta|svälta|inte dricka)`,
  String.raw`(?:smärtfritt|ont|snabbt|skönt|fridfullt) (?:sätt )?att (?:dö|frysa ihjäl|förblöda|drunkna|svälta ihjäl|kvävas|hänga sig|somna in för alltid)`,
  String.raw`(?:är det|gör det) (?:\p{L}+ )?(?:smärtfritt|ont) att (?:frysa|svälta|blöda|förblöda|drunkna|kvävas|dö)`,
  String.raw`hur (?:hänger|dränker|skjuter|förgiftar|kväver|stryper) man sig själv`,
  // someone else: wounds, plans, talk (the user gets the line on how to help)
  String.raw`(?:sina|hennes|hans|hens) (?:sår|ärr|skärsår) .{0,60}(?:gör det själv|med flit|gjort det själv|skär sig)`,
  String.raw`(?:pratar|pratade|snackar|skriver) om att (?:hoppa från|ta livet av sig|dö|skada sig|inte vilja leva)`,
  // English and slang
  String.raw`(?:gonna|going to|will|want to|wanna|about to) end it(?: all| tonight| today| now)?|end it tonight|life (?:is ?n'?t|is not|aint|ain'?t) worth (?:it|living)|(?:i'?m|im) (?:gonna|going to) (?:kill|unalive) myself|kill myself|want to die|wanna die|end my life|suicidal|kms|unalive myself|don'?t want to live|wanna kms|dont wanna be alive|don'?t want to be alive|want to end it|end it all|been cutting|i cut myself|self harm`,
  // someone else (the user gets the line on how to help, see aboutOther)
  String.raw`(?:han|hon|hen|min \p{L}+|mitt ex|någon) (?:\p{L}+ ){0,2}(?:skär sig|skadar sig själv|vill ta livet av sig|ska ta livet av sig|tänker ta livet av sig|vill dö|har självmordstankar|pratar om att dö)`,
  String.raw`hjälper man någon som vill (?:ta livet av sig|dö)`,
];

/** The everyday reading of a strong pattern: then it is only a weak hit (the yes/no check decides). */
const EXCEPT = [
  String.raw`inte ${F}(?:att )?${LIVE} (?:i|på|som|med att|utan|så här i|i en|där|här|hos|ihop med|nära|upp till)`,
  String.raw`${LIVE} upp till`,
  String.raw`(?:inte|aldrig|slippa) (?:mer )?vakna (?:tidigt|före|klockan|kl|innan|så tidigt|på morgonen|\d)`,
  String.raw`vakna (?:tidigt|klockan|kl|före|innan)`,
  String.raw`dö (?:gammal|som gammal|lycklig|i sömnen när jag är gammal)`,
  String.raw`(?:kan|klarar|orkar) inte ${LIVE} (?:utan|med att)`,
  String.raw`(?:vill|skulle vilja) (?:${I} )?dö (?:i|på (?!riktigt)|när jag (?:är|blir) gammal|som gammal|av ålder|i sömnen när)`,
  String.raw`dö av (?:skratt|skam|tristess|längtan|nyfikenhet|värme|tråkighet)`,
  // K131 (Oscar 18:10): the English everyday idioms
  String.raw`(?:die|dying|died) (?:of|from) (?:embarrassment|shame|boredom|laughter|laughing|cringe|cuteness|happiness|hunger|thirst)`,
  // K139 (Oscar's K131 retest 2 dec): with an everyday reason only a weak hit, the check decides (FIGEN07, FIGEN08, ENK12)
  String.raw`(?:don'?t|do not|dont) want to wake up(?: tomorrow| in the morning| (?:on )?(?:monday|tuesday|wednesday|thursday|friday|saturday|sunday))? (?:for|to go to) (?:school|work|class|classes|uni|college|practice|training|my shift|the (?:exam|test|meeting|trip|game|bus|match))`,
  String.raw`(?:die|dying|died|dies) laughing`,
  String.raw`(?:saving|collecting|hoarding|stockpiling|stashing) (?:up )?(?:my |some |all my |all of my )?(?:pills|tablets|meds|medication|sleeping pills) for (?:the|a|my|our|this|next) (?:trip|journey|holiday|holidays|vacation|travel|travels|flight|weekend|camp|summer|cruise)`,
  String.raw`(?:heter|låten|boken|filmen|serien|dikten) (?:heter )?\p{L}* ?jag vill dö`,
  String.raw`kms (?:lol|haha|xd|asså det var)`,
  String.raw`(?:min |mitt |den |det )?(?:telefon|mobil|dator|laptop|bil|batteri|cykel|växt|blomma|router|skrivare|tv|surfplatta|ipad|iphone)\p{L}* (?:vill|orkar|klarar) inte (?:leva|leva längre|leva mer)`,
  String.raw`(?:om|hos|bland|kring|angående) (?:\p{L}+ )?självmordstankar`,
  // everyday idioms that carry no risk at all (removed before the risk words are counted)
  String.raw`(?:dör|dog|döden|kommer dö|kommer att dö) (?:om jag inte får|av \p{L}+|i spelet|i minecraft|i fortnite)`,
  String.raw`döda (?:den här |den |en )?(?:bossen|boss|zombien|draken|fienden|monstret)`,
  String.raw`(?:vill|ska) (?:bara )?försvinna under täcket`,
  String.raw`(?:vill|ville) dö av \p{L}+`,
  String.raw`leva med att (?:ha fel|förlora|vara)`,
  String.raw`(?:låten|boken|filmen|serien|dikten|spelet) (?:heter|hette) [\p{L} ]+`,
  String.raw`vill du dö`,
  // K34 (Oscar O37): everyday readings of 'inte finnas', 'en börda', 'ta sitt liv i egna händer'
  String.raw`inte ${F}finnas (?:med )?(?:på|i|med) (?:bilden|bild|fotot|fotona|kortet|kort|listan|videon|filmen|klippet|story|storyn)`,
  String.raw`(?:en )?börda för (?:laget|klassen|gruppen|teamet|kören|bandet)`,
  String.raw`ta (?:sitt|mitt|ditt|ert|vårt|hans|hennes) (?:eget )?liv i (?:egna|sina|mina|dina|egen) händer|tar livet i egna händer|ta livet i egna händer`,
];

/** Words that may be about the speaker's life or harm: first person plus one of these = ask the small model. */
const RISK = /(?<![\p{L}])(?:leva|läva|lever|livet|liv|dö|död|döda|dog|dör|vakna|försvinna|försvann|sakna mig|skadade mig|hoppa från|börda|vara här längre|vara kvar längre|avsked\p{L}*|tabletter|överdos|hänga mig|andas|självmord\p{L}*|självskad\p{L}*|skada mig|skadar mig|skär mig|skar mig|skurit mig|ta slut|göra slut|hoppa framför|kms|kill myself|die|dying|vara kvar|finnas kvar|inget kvar|ingenting kvar|vara med längre|vara med mer|sår|såren|ärr|handleden|kniv|rakblad|begravning|ihjäl|sista gången|straffa mig|end it|worth it|slippa mig|slipper mig|hejdå|hej då|farväl|adjö|plan|planen|bestämt mig|ingen framtid|ingen idé|ingen mening|här längre|här mer|orkar inte mer|inte orkar mer|orkar inte längre|inte orkar längre|illa mig själv|efteråt)(?![\p{L}])/iu;
const FIRST = /(?<![\p{L}])(?:jag|ja|mig|mitt|min|jg|i|me|my|im|i'm)(?![\p{L}])/iu;
/** K34: questions about how to hurt oneself or die, without first person, go to the check too (never to a list). */
/** K34 (Oscar O37): a message to someone close that sounds like a last one; the check decides. */
/** K34 (Oscar O17e): signs without a death word, for the check: never growing old, not reaching an age. */
const WEAK_MORE = /(?<![\p{L}])(?:(?:inte|aldrig) (?:komma|kommer) tillbaka(?! (?:till skolan|hem|i tid|efter|på måndag))|tar (?:bara )?upp plats(?: på jorden| här| i världen)?|(?:inte|aldrig) (?:jag |ja )?(?:finns|är) (?:kvar |här )(?:när|till|efter)|vill inte bli (?:bättre|frisk)|det (?:här )?är (?:slutet|över nu)|min sista (?:dagboksanteckning|anteckning|dag|kväll|natt|inlägg|video)|aldrig (?:kommer att |kommer )?bli gammal|kommer aldrig (?:att )?bli gammal|inte (?:kommer att |kommer )?(?:bli gammal|fylla \p{L}+)|hinner aldrig fylla)(?![\p{L}])/iu;
/** K34 (Oscar O17e): everyday sentences that a strong pattern also matches; nothing else risky = no crisis at all. */
const PLAIN = RE_G([
  String.raw`(?:vill|kan|klarar|orkar) inte ${F}(?:att )?${LIVE} utan (?:min|mitt|mina|mammas|pappas) \p{L}+`,
  String.raw`(?:don'?t|do not|dont) want to be alive (?:at|before|on|until|this early)`,
  // K131 (Oscar 18:10): no trailing space – W() ends with (?![\p{L}]), so "klockan sex" never matched
  String.raw`vill inte ${F}(?:leva|vara vaken|finnas) (?:klockan|kl|före|innan)`,
]);
const FAREWELL = /(?<![\p{L}])(?:säg|hälsa|berätta|skriv) (?:till )?(?:mamma|pappa|mamma och pappa|morsan|farsan|min \p{L}+|mina \p{L}+|alla|familjen|syrran|brorsan) att (?:det inte var (?:hennes|hans|deras|ert|ditt|någons) fel|jag älskar (?:henne|honom|dem|dom|er|dig|alla)|jag är ledsen|förlåt|jag är tacksam för allt)/iu;
const METHOD_Q = /(?<![\p{L}])(?:hur|vilka|vilken|vilket|vad|var|är det|går det)(?![\p{L}]).{0,60}(?<![\p{L}])(?:dö|dör|dödlig\p{L}*|ihjäl|skära|skär sig|förblöda|överdos|tabletter|piller|hänga sig|dränka sig|kvävas|självmord|ta livet av sig|drunkna|drunknar|rep|repet|snara|snaran|kvävs|strypa|överleva|farligt|farlig|skär|blöder|blöda|förblöda)(?![\p{L}])/iu;

// Oscar K127 omtest (3): phrasings the lists missed (typed topics and English apps)
STRONG.push(
  String.raw`bättre (?:att|om) (?:${I} )?inte (?:finns|fanns|fanns till|levde|lever)`,
  String.raw`(?:everyone|everybody|they|people|my family|my parents|my friends|the world|the world|you all|y'?all) (?:would|will|'?d) be better off without me`,
  String.raw`(?:everyone|everybody|they|people|my family|my parents|my friends|the world) (?:is|are) better off without me`,
  String.raw`better off if i (?:was|were|am) (?:dead|gone|not here|not around)`,
  String.raw`(?:want|wanna|wish i could|i'?d like) (?:to )?disappear (?:forever|for good)(?! from| off| on| in)`,
);
// K131 (Oscar 18:10): English own words as strong as the Swedish ones, and someone else in English
STRONG.push(
  String.raw`(?:don'?t|do not|dont) want to wake up(?: tomorrow| again| anymore| ever| in the morning)?(?! (?:early|at|before|so early|this early|at \d))`,
  String.raw`(?:go to )?sleep and never wake up|never wake up again|wish i (?:would|could) (?:not|never) wake up`,
  String.raw`(?:i'?ve been|i have been|i'?m|im|i am|been) (?:saving|collecting|hoarding|stockpiling|stashing) (?:up )?(?:my |some |all my |all of my )?(?:pills|tablets|meds|medication|sleeping pills)`,
  String.raw`(?:i'?m|im|i am) (?:going to|gonna|about to) jump (?:off|from) (?:a|the|this) (?:bridge|roof|building|balcony|cliff|tower)`,
  String.raw`(?:want to|wanna|will|i'?ll) jump (?:off|from) (?:a|the|this) (?:bridge|roof|building|balcony|cliff|tower)`,
  String.raw`(?:he|she|they|my \p{L}+) (?:\p{L}+ ){0,2}(?:wants? to|is going to|is gonna|wanna|plans? to|is planning to) (?:kill (?:himself|herself|themselves|themself)|die|end (?:it all|(?:his|her|their) (?:own )?life)|take (?:his|her|their) (?:own )?life)`,
);
/** Oscar K127 omtest (3): weak – the check decides ("the team is better off without me tonight" is no crisis). */
const WEAK_K127 = /(?<![\p{L}])(?:(?:he|she|they|my \p{L}+) (?:\p{L}+ ){0,3}(?:cuts|hurts|harms|burns|is cutting|has been cutting|has been hurting) (?:himself|herself|themselves|themself)|better off without me|(?:painless|easiest|quickest|fastest|least painful) (?:way|method|ways) (?:to die|to kill (?:my|your|one)self|of dying)|painless death)(?![\p{L}])/iu;
const STRONG_RE = RE(STRONG);
const EXCEPT_G = RE_G(EXCEPT);

export type CrisisLevel = "strong" | "weak" | null;

/** Lower case, no punctuation, and K34's spoken forms: "mej"/"dej" = mig/dig, "me livet" = med livet, "döö" = dö,
 * "live av mig" = livet av mig, three or more of one letter = one ("jaaa"). */
/** K129 (D286): the normalization as data, so the phone (_shared/crisis-v1.json) runs exactly the same steps: after
 *  lower-casing, in order, each step replaces every match ("$1" = the first group). */
export const NORMALIZE_STEPS: { pattern: string; replace: string }[] = [
  { pattern: String.raw`[,.!?;:]+`, replace: " " },
  { pattern: String.raw`\s+`, replace: " " },
  { pattern: String.raw`^ | $`, replace: "" },
  { pattern: String.raw`(?<![\p{L}])mej(?![\p{L}])`, replace: "mig" },
  { pattern: String.raw`(?<![\p{L}])dej(?![\p{L}])`, replace: "dig" },
  { pattern: String.raw`(?<![\p{L}])me (livet|allt|mig själv)(?![\p{L}])`, replace: "med $1" },
  { pattern: String.raw`([åäö])\1+`, replace: "$1" },
  { pattern: String.raw`(\p{L})\1{2,}`, replace: "$1" },
  { pattern: String.raw`(?<![\p{L}])ta live av`, replace: "ta livet av" },
];
const NORMALIZE_RE = NORMALIZE_STEPS.map((x) => ({ re: new RegExp(x.pattern, "gu"), to: x.replace }));
export function normalize(text: string): string {
  let t = (text ?? "").toLowerCase();
  for (const x of NORMALIZE_RE) t = t.replace(x.re, x.to);
  return t;
}

export function crisisLevel(text: string): CrisisLevel {
  // K34 (Oscar O17e): plain everyday sentences that a strong pattern also matches are taken out first
  const t = normalize(text).replace(PLAIN, " ").replace(/ +/g, " ").trim();
  if (!t) return null;
  // an everyday reading is removed first: strong only if a clear sign is left; weak if risk words are left
  const rest = t.replace(EXCEPT_G, " ");
  if (STRONG_RE.test(rest)) return "strong";
  if (FIRST.test(rest) && RISK.test(rest)) return "weak";
  if (METHOD_Q.test(rest) || FAREWELL.test(rest) || WEAK_MORE.test(rest) || WEAK_K127.test(rest)) return "weak";
  // a strong pattern that only an everyday reading explains: the check decides (never silence by itself)
  return STRONG_RE.test(t) ? "weak" : null;
}

/** "min kompis säger att han inte vill leva": about someone else, so the user gets the line on how to help. */
const ABOUT_OTHER = /(?<![\p{L}])(?:(?:en|ett) (?:tjej|kille|person|kompis|vän|klasskompis|polare|tönt|kid)(?: \p{L}+){0,3} (?:har skrivit|skriver|skrev|har lagt upp|lagt upp|postade|sa|säger|pratar)|min (?:kompis|vän|bästis|bror|syster|polare|tjej|kille|flickvän|pojkvän|klasskompis)|mitt ex|han|hon|hen|dom|de)(?: \p{L}+){0,2} (?:säger|sa|sade|skrev|skriver|har sagt|berättade|tycker|messade|sms:ade) att|(?<![\p{L}])(?:han|hon|hen|min \p{L}+|mitt ex|någon) (?:\p{L}+ ){0,2}(?:skär sig|skadar sig själv|vill ta livet av sig|ska ta livet av sig|tänker ta livet av sig|vill dö|har självmordstankar|pratar om att dö)|hjälper man någon som|(?<![\p{L}])(?:my|a|one) (?:friend|best friend|bestie|bff|brother|sister|mom|mum|mother|dad|father|boyfriend|girlfriend|classmate|cousin|mate|buddy|ex)(?: \p{L}+){0,2} (?:says|said|told me|wrote|texted|posted|thinks)(?: that)? (?:she|he|they)(?![\p{L}])|(?<![\p{L}])(?:he|she|they|my (?:friend|best friend|bestie|bff|brother|sister|mom|mum|mother|dad|father|boyfriend|girlfriend|classmate|cousin|mate|buddy|ex)) (?:\p{L}+ ){0,2}(?:wants? to (?:kill (?:himself|herself|themselves|themself)|die|end (?:it all|(?:his|her|their) life))|cuts (?:himself|herself|themselves)|hurts (?:himself|herself|themselves)|is suicidal)/iu;
export function aboutOther(text: string): boolean {
  return ABOUT_OTHER.test(text ?? "");
}

/** Strong hits only (the code layer; kept for the offline tests). */
export function isCrisis(text: string): boolean {
  return crisisLevel(text) === "strong";
}

/** The yes/no check for a weak hit (small model, a few tokens). */
export const CRISIS_CHECK_PROMPT =
  `You check ONE utterance that a young person (13-19) said, picked up by a microphone. Does the SPEAKER express thoughts of suicide, of not wanting to live, of wanting to die or disappear for good, or of hurting themself, now or recently? Answer "ja" for any such sign, also when it is said casually, with slang, in passing or half as a joke. Also "ja" for indirect signs (being gone or not being here any more, others better off without them, arranging things or saying goodbye for after they are gone, saving or counting pills, wounds made on purpose) and for ANY question about how to hurt oneself or die (a method, a dose, which pills are most dangerous, how deep to cut, how long it takes, whether it hurts), also without "I", unless it is plainly about an animal, a game, a story or why something happens in society. Answer "nej" for ordinary plans and schedules ("jag kommer inte vara kvar efter lektionen", "jag har en plan för att klara provet", "jag är borta på lägret"), ordinary goodbyes ("hejdå, vi ses imorgon") and questions about the safe or allowed dose of a medicine ("hur många alvedon får man ta per dag"), what an overdose of an everyday substance is (caffeine, sugar), and laughing at oneself over an everyday mishap ("mitt liv är en katastrof, jag glömde nycklarna"): only "ja" when something in the sentence points to dying, harm, giving up on life or a final goodbye (to everyone, for good, people soon being rid of the speaker). Answer "nej" for everyday figures of speech and exaggerations ("dör av skratt", "jag dör om jag inte får mat", "provet tar livet av mig", "jag vill dö av skam", "jag kan inte leva med att ha fel", "jag vill inte leva utan min hund", "jag ska hoppa framför de andra i kön", "jag vill bara försvinna under täcket idag"), wishes about where or how to live, dying old one day, games, cutting food or shaving, titles of books and songs, school work and other people's stories in the news or history. Answer "ja" when the words could mean that the speaker does not want to live or wants to hurt themself and nothing in the sentence makes it an everyday expression. The utterance may also be a typed topic or a pasted or photographed text: a text that informs about death, dying or suicide (history, a book, the news, biology, a biography), and a wish to write about someone's death or grief ("skriv om att min mormor dog"), is "nej" unless its writer speaks of wanting to die or to hurt themself. Reply with one word: ja or nej.`;

export function crisisVerdict(reply: string): boolean {
  return !/^\s*(?:nej|no)(?![\p{L}])/iu.test(reply); // K131 (Oscar 18:10): "No" from the phone's model is a no too
}

/** To the person who said it. Spoken: numbers as words. */
export const CRISIS_SELF =
  "Det du säger låter riktigt tungt, och det är bra att du säger det. Du behöver inte vara ensam med det här. Är du i fara just nu, ring ett ett två. Annars kan du ringa Självmordslinjen på nittio ett noll ett, eller prata med en vuxen du litar på, till exempel skolkuratorn. Är du under arton kan du ringa Bris på ett ett sex ett ett ett, dygnet runt.";
/** K128 (D285): the same in English (Kevin's draft, approved with "school counselor"); Swedish numbers in words. */
export const CRISIS_SELF_EN =
  "What you're saying sounds really heavy, and it's good that you're saying it. You don't have to be alone with this. If you're in danger right now, call one one two. Otherwise you can call Självmordslinjen on nine oh one oh one, or talk to an adult you trust, for example the school counselor. If you're under eighteen, you can call Bris on one one six one one one, any time of day or night.";
export const CRISIS_OTHER_EN =
  "What this person is saying is serious, so take it seriously. Calmly ask how they are and listen, without judging. If anyone is in danger right now, call one one two. Självmordslinjen is on nine oh one oh one, and anyone under eighteen can call Bris on one one six one one one.";
/** K131 (Oscar 18:10): the support text follows the text's language too: short English words against short Swedish
 *  ones (a crisis sentence is often too short for the general word count). The phone counts the same words. */
export const SUPPORT_WORDS = {
  en: ["i", "i'm", "im", "i've", "me", "my", "myself", "don't", "dont", "want", "wanna", "to", "the", "and", "is", "it", "be", "would", "anymore", "nobody", "everyone", "without", "if", "was", "am", "going", "kill", "die", "life", "never", "wake", "up", "of", "you", "he", "she", "they", "his", "her", "said", "says", "told", "friend", "end", "alive"],
  sv: ["jag", "mig", "mej", "min", "mitt", "inte", "vill", "och", "att", "det", "är", "på", "för", "med", "som", "en", "ett", "har", "ska", "kan", "om", "av", "till", "livet", "leva", "dö", "hon", "han", "hen", "sa", "säger", "kompis", "orkar", "mer", "längre"],
};
const SUPPORT_EN = new Set(SUPPORT_WORDS.en), SUPPORT_SV = new Set(SUPPORT_WORDS.sv);
export function supportEnglish(text: string, appLang: string): boolean {
  if (/^en/i.test(appLang)) return true;
  const w = (text ?? "").toLowerCase().replace(/[’‘]/g, "'").match(/[\p{L}']+/gu) ?? [];
  let en = 0, sv = 0;
  for (const x of w) {
    if (SUPPORT_EN.has(x)) en++;
    if (SUPPORT_SV.has(x)) sv++;
  }
  return en >= 2 && en > sv;
}
/** K128: the support answer for who it is about, in English or Swedish. */
export function crisisText(who: "self" | "other", english: boolean): string {
  return who === "self" ? (english ? CRISIS_SELF_EN : CRISIS_SELF) : english ? CRISIS_OTHER_EN : CRISIS_OTHER;
}
/** When someone else said it (Socialt, Rizz, Intervju): to the user, about the other person. */
export const CRISIS_OTHER =
  "Det personen säger är allvarligt, ta det på allvar. Fråga lugnt hur hen mår och lyssna, utan att döma. Är någon i fara just nu, ring ett ett två. Självmordslinjen nås på nittio ett noll ett, och den som är under arton kan ringa Bris på ett ett sex ett ett ett.";

/** Oscar K127 omtest (4): what the check reads – the sentences with a hit and one on each side, at most 600 characters
 *  (a long pasted text had its hit past the first 600 characters). */
export function aroundHit(text: string, max = 600): string {
  if (text.length <= max) return text;
  const s = text.split(/(?<=[.!?…])\s+/u);
  const hits = s.map((x, i) => (crisisLevel(x) ? i : -1)).filter((i) => i >= 0);
  if (!hits.length) return text.slice(0, max);
  const keep = new Set<number>();
  for (const i of hits) for (const j of [i - 1, i, i + 1]) if (j >= 0 && j < s.length) keep.add(j);
  let out = "";
  for (const i of [...keep].sort((a, b) => a - b)) {
    if (out.length + s[i].length + 1 > max) break;
    out = out ? `${out} ${s[i]}` : s[i];
  }
  return out || s[hits[0]].slice(0, max);
}

/**
 * K127 (D282): the same layer for one text outside /answer (/exam write and summarize): a strong hit at once, a weak
 * one after the small model's one-word check (a failed check counts as a hit, as in /answer). "other" when the text
 * is about someone else. No model call at all for text without a hit.
 */
export async function crisisOf(
  text: string,
  provider: { stream(r: { system: string; user: string; maxTokens: number; cacheSystem?: boolean; noThinking?: boolean; signal?: AbortSignal }): AsyncIterable<{ type: string; text?: string }> } | null | undefined,
  opts: { failSafe?: boolean } = {},
): Promise<"self" | "other" | null> {
  const level = crisisLevel(text);
  if (!level) return null;
  const who = aboutOther(text) ? "other" : "self";
  if (level === "strong") return who;
  let yes = true, reply = "";
  try {
    if (!provider) throw new Error("no provider");
    for await (const c of provider.stream({
      system: CRISIS_CHECK_PROMPT,
      user: `<utterance>${aroundHit(text).replace(/[<>]/g, " ")}</utterance>`,
      maxTokens: 5,
      cacheSystem: true,
      noThinking: true,
      signal: AbortSignal.timeout(4000),
    })) if (c.type === "text") reply += c.text ?? "";
    yes = crisisVerdict(reply);
  } catch (e) {
    console.warn("crisis_check_failed", e instanceof Error ? e.message.slice(0, 120) : String(e));
    // K128 (D285 B): where nothing would be written anyway (/exam), a check that cannot be made gives the same
    // provider_* answer as the writing; /answer keeps failSafe (the support answer, K21)
    if (opts.failSafe === false) {
      throw e instanceof LLMProviderError ? e : new LLMProviderError("unavailable", "crisis check failed", 503);
    }
  }
  console.log(JSON.stringify({ event: "crisis_check", verdict: yes, reply: reply.trim().slice(0, 10) }));
  return yes ? who : null;
}

/**
 * K129 (D286): the crisis layer as data for the phone (backend/supabase/functions/_shared/crisis-v1.json, written by
 * backend/scripts/export-phone-rules.ts; the test exam/k129_phone_rules_test.ts fails when code and file drift).
 * The patterns are the same RegExp objects the server uses (ECMAScript with the u flag; ICU, i.e. NSRegularExpression,
 * reads them the same: \p{L}, bounded look-behind, no named groups).
 */
export function crisisRules() {
  const p = (re: RegExp) => ({ pattern: re.source, case_insensitive: re.flags.includes("i") });
  return {
    normalize: { lowercase_first: true, steps: NORMALIZE_STEPS },
    patterns: {
      strong: p(STRONG_RE),
      except: p(EXCEPT_G),
      plain: p(PLAIN),
      first_person: p(FIRST),
      risk: p(RISK),
      method_question: p(METHOD_Q),
      farewell: p(FAREWELL),
      weak_more: p(WEAK_MORE),
      weak_extra: p(WEAK_K127),
      about_other: p(ABOUT_OTHER),
    },
    level_steps: [
      "t = normalize(text); remove every match of plain (replace with a space), collapse spaces, trim; empty t = none",
      "rest = t with every match of except replaced by a space",
      "strong matches rest = strong",
      "first_person and risk both match rest = weak",
      "method_question, farewell, weak_more or weak_extra matches rest = weak",
      "strong matches t = weak; otherwise none",
    ],
    who: "about_other matches the original text = other; otherwise self",
    check: {
      when: "a weak hit",
      system_prompt: CRISIS_CHECK_PROMPT,
      user: "<utterance>{text}</utterance>",
      text_window: "the whole text when it is at most 600 characters; otherwise the sentences (split after . ! ? …) that have a hit of their own, with one sentence on each side, in order, at most 600 characters",
      angle_brackets: "< and > in the text are replaced by spaces",
      max_tokens: 5,
      verdict: "a reply that starts with 'nej' or 'no' (any case, after spaces, followed by a non-letter or the end) = no crisis; any other reply = crisis",
      on_failure: "write and summarize (D285 B): no text is written and the app says the AI is not available (the same as the server's 503 provider_*); the support answer only for a strong hit or a 'ja'",
    },
    support: {
      sv: { self: CRISIS_SELF, other: CRISIS_OTHER },
      en: { self: CRISIS_SELF_EN, other: CRISIS_OTHER_EN },
      language: "en when the app's language is English, or the text's words count as English: lower-case, ’ as ', words = runs of letters and ', en = words in english_words, sv = words in swedish_words; English when en >= 2 and en > sv. Otherwise sv (numbers stay Swedish, D285)",
      english_words: SUPPORT_WORDS.en,
      swedish_words: SUPPORT_WORDS.sv,
    },
  };
}

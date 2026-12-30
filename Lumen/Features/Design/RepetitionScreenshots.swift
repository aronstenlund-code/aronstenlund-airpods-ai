#if DEBUG
import SwiftUI
import UIKit

/// A79–A81 (Kelly Ke49 §7): the repetition mode's screens for the Simulator screenshots, with a made-up biology exam
/// (no student text). The screenshot mode uses the mocks (no network, no ElevenLabs).
@MainActor
enum RepetitionDemo {
    /// A150: a text from "Säg i AirPods" on its card, waiting for its first sound or playing, without sound.
    @MainActor static func stagePlaying(_ model: RepetitionModel, text said: String, waiting: Bool) {
        let text = Drill.text(title: SaidText.title(said), summary: DrillSummary(subject: "", grade: "", covers: ""),
                              parts: SaidText.parts(said).map { DrillItem.textPart($0, part: .para) })
        let reader = ReadingPlayer(parts: text.readingParts, audio: { _ in nil }, source: FileRepetitionAudioSource(),
                                   timer: TaskRepetitionTimer())
        reader.stageForScreenshot(waiting ? .waitingForAudio : .reading, sentence: 0)
        model.session.stageSaying(text, reader: reader, minutes: 10, lap: 1, waiting: waiting)
    }

    static let scenes: Set<String> = Set(appStoreScenes.keys).union(["repHome", "repHomeEmpty", "repMaterial", "repMaterialFirst", "repList", "repEdit", "repControls",
                                      "repControlsDone", "repControlsMissing", "repShareReady", "repMakeError", "repPlayFirst",
                                      "repPlayThink", "repPlayAnswer", "repPaused", "repWaiting",
                                      "repShare", "moreModes",
                                      // A83/A84 (Angela Fable's request): Publicera prov, Prov från din skola, the voice.
                                      "repPublish", "repSchools", "repSchoolsEmpty", "repSchoolsCards", "repPublication", "repVoice",
                                      // A92: the help AI (MockHelp in the screenshot mode)
                                      "repHelp", "repHelpAnswer", "repHelpTry",
                                      // A94 (Kelly Ke55): the first start
                                      "fsWelcome", "fsReadMore", "fsNewDrill",
                                      // A93 (Kelly Ke58): Gör med ChatGPT
                                      "gptSteps", "gptFound", "gptWrong",
                                      // A100: Fler lägen only after the first exam; the sound cannot be made (K62)
                                      "repHomeNew", "repHomeStarted", "repSoundProblem", "repHomeSoundProblem",
                                      // A99 (D175, D176): no questions left this month; longer questions
                                      "repQuotaUsedUp", "repLength", "repLengthEdit", "repSoundProblemNone",
                                      // A154 (D239, D241): Nytt prov when the credits cover no exam (Fyll på), and
                                      // when they cover five questions of the asked twelve
                                      "repNewNoRoom", "repNewFits",
                                      "repWaitingProblem",
                                      // A102 (K66 point 4): numbers and formulas shown as in a textbook
                                      "repNumbers", "repNumbersEdit",
                                      // A104 (Angela Fable): empty and error states; A103: no network
                                      "repSchoolsOffline", "repSchoolsFailed", "repSchoolSearchNone", "repSchoolSearchFailed", "repPublishFailed", "repSoundMaking", "repQuotaExam", "repHelpTryUsedUp", "repNewOffline", "repExamOffline", "repExamOfflineLine",
                                      // A106 (Angela Fable, Kelly Ke63): a text read aloud
                                      "repText", "repTextMaking", "repTextPlay", "repTextPaused",
                                      "repTextEnd", "repTextWaiting", "repHomeText", "repTextControls",
                                      // A107 (D190): the sound is made at Starta prov
                                      "repUnstarted", "repUnstartedEdit", "repHomeUnstarted", "repUnstartedTooMany",
                                      // A109 (D194, Ke65): the practice reminder
                                      "repReminderAsk", "repReminderSettings", "repReminderDenied",
                                      // A110 (D198): the text exam before it is started (no Dela, the line under it)
                                      "repUnstartedText",
                                      // A112 (D200): reading aloud is off for now, the text works as usual
                                      "repOffUnstarted", "repOffText", "repOffTextPlay",
                                      // A115 (D203, Ke69): Säg i AirPods
                                      "repSayText", "repSayPlay", "repSayPlayOnce", "repSayRefused",
                                      // A131 (D213, Ke71): the month in credits
                                      "repSayCredits", "repSayCreditsShort", "repCreditsSheet",
                                      // A132 (D215): said texts are "Senaste" under the field, not exams
                                      "repHomeSaid", "repHomeSaidOnly", "repHomeUnplayed", "repSayOnCard", "repSayUnlimited",
                                      // A136 (D220, Ke75): the style row, "I takt" and the voice sheet
                                      "repSayStyle", "repSayVoices",
                                      // Kelly Ke80 (the App Store page): the voice sheet as an ordinary user sees it
                                      "repSayVoicesUser",
                                      // A134 (D218), A141 (D224), Ke73/Ke77: the purchase part
                                      "repShop", "repShopWeekly", "repShopShort", "repShopWeeklyHome",
                                      // A141 (K99 fields): welcome credits and a rewarded invitation
                                      "repShopWelcome", "repShopReward",
                                      // A140 (D223): the voice the server chose from the style
                                      "repSayPicked",
                                      // Review pictures: A135 (the two lines after ten seconds), A139 (short numbers),
                                      // A136 (what a capsule in Senaste says), T48 (no products from the App Store)
                                      "repSaySlow", "repSayNoNet", "repSayBig", "repHomeSaidMarks", "repShopEmpty", "repSayWaiting",
                                      "repSayServerNo", "repSayLinkOffline", "repSayNoText", "repSayCut", "repSayCamera", "repTextOffline",
                                      "repSayShareFailed", "repTextLostOutput", "repTextNoSound", "repPausedLostOutput",
                                      "repShopRefused", "repSayOnCardWaiting",
                                      // N6 (D362, Kelly vandkort-ipad.md §1.2): Vändkort on the quiz's screen, new and
                                      // with cards left to practise (the cards themselves are ScreenshotStage's flash*)
                                      "repFlashRow", "repFlashRowLeft",
                                      // A150 (D231): the card going through its states, recorded; the same with Reduce Motion
                                      "repMotion", "repMotionReduced",
                                      // A150 (Kelly Ke83): the player of a said text pulled down by a finger, recorded
                                      "repMotionFold",
                                      // A153 (D238): the keyboard up. A long card with the big field in focus, the
                                      // same with the style field in focus, a short text, and the long card with
                                      // the measured numbers under it
                                      "repSayKeyboard", "repSayKeyboardStyle", "repSayKeyboardShort", "repSayKeyboardNumbers",
                                      // A153 (Kelly): the credits do not cover the text; "Fyll på" above the keyboard
                                      "repShopShortKeyboard", "repShopShortKeyboardStyle",
                                      // A161 (D259): the launch week: the credits sheet with the launch prices, and
                                      // the sheet that says the offer when the app is opened
                                      "repShopLaunch", "repShopLaunchOffer",
                                      // A163 (D259): Komprimera on a text worth shortening, and the field after it
                                      "repSayCompress", "repSayCompressed",
                                      // A165 (D263, Ke89): "Spela in själv": the way in on Start (with quizzes
                                      // and own decks, and without anything), a deck's screen (new, filled in,
                                      // and while it records), and the sheet when the credits are out or the
                                      // model is down
                                      "repOwnHome", "repOwnHomeFirst", "repOwnHomeEmpty", "repOwnDeck", "repOwnDeckNew", "repOwnRecording",
                                      "repOwnOffer", "repOwnOfferDown",
                                      // A168: after Avsluta (missed questions, and none asked for), and Start with
                                      // the quiz played last at the top
                                      "repSummary", "repSummaryNone", "repHomeLastPlayed",
                                      // A170: the widget "Fortsätt öva", small and medium (a quiz, a said text, empty)
                                      "widgetPractice",
                                      // 1.1 nästa, point 65: the widget "Nästa prov"
                                      "widgetExam",
                                      // A171 (D276, Ke98): notes in Säg i AirPods: the text as parts under the card
                                      // with the line before Spela, and the sheet Kolla texten after a photo (a
                                      // page read, and nothing found)
                                      "repNotes", "repNotesCheck", "repNotesNothing",
                                      // … and the same notes while the phone's own voice reads (D270): no cost
                                      "repNotesPhone",
                                      // A173 (D280, Ke99): Säg i AirPods as one question. The three choices (as
                                      // they are when the phone can play clips, A174), the opened text with
                                      // "Hur länge?" and the one button, "Mer" unfolded, and "Skriv åt mig"
                                      "repSayStart", "repSaySimple", "repSayMore", "repSayWriteForMe",
                                      // D340: a text was shared to EarMind while another stood in the field
                                      "repSayShared",
                                      // Kelly §24.5 (§19.9): a text left in the middle: Fortsätt and "Mening 7 av 12 · Börja om"
                                      "repSayLeft",
                                      // Toby T82: a text on its way into the band, with the keyboard up ("Lägg till")
                                      "repSayBandAdd",
                                      // … Spela in and Bifoga en video opened, and a band of two texts
                                      "repSayRecord", "repSayVideo", "repSayBand",
                                      // … the band while it waits for its time (D281), and "Mer" folded with a
                                      // chosen voice and another speed ("Mer · Astrid · 1,5×")
                                      "repSayLater", "repSayChanged",
                                      // A177 (D287, Ke103): a time and a length of one's own on the rows ("07:00",
                                      // "1 tim 30 min"), no end ("Tills jag stoppar", with the line about the
                                      // battery), and the two wheels
                                      "repSayTime", "repSayNoEnd", "repSayTimeWheel", "repSayLengthWheel",
                                      // A184 (D299, Kelly's H4 words): the sheet before something is sent to
                                      // ElevenLabs or Anthropic, and the same words in Inställningar (off and on)
                                      "repAISheet", "repAINotNow", "repAISettings", "repAISettingsOn",
                                      // … and the page itself, Inställningar › Integritet och samtycke, with the card first
                                      "repAIPrivacy",
                                      // … and the sheet above what is already up when the core asks (Toby's T70:
                                      // it was seen above Skriv åt mig; above Nytt prov and the player it was not)
                                      "repAIOverNew", "repAIOverPlayer",
                                      // D298 (Ke107 §4): the band comes by its reminder ("Påminnelse i morgon 07:00")
                                      "repSayReminder",
                                      // A117 (D205, Ke69): the month's questions, visible
                                      "repCredits", "repHomeCredits"])

    /// 1.1 nästa, punkt 72 (D374): the App Store pictures, nine clean scenes. Each is an ordinary scene with the
    /// demo data in the app's language and nothing a picture should not show: every quiz's sound is ready (no
    /// "Audio: 4 of 6 ready") and the photographed page is in the picture's language. Kelly sets the headings.
    static let appStoreScenes: [String: String] = [
        "appStoreStart": "repHome",          // Start
        "appStoreText": "repSayText",        // text in the field
        "appStoreSnap": "repNotesCheck",     // Fota and Kolla texten
        "appStorePlayer": "repSayOnCard",    // the player
        "appStoreBand": "repSayBand",        // the band
        "appStoreLater": "repSayLater",      // Om en timme
        "appStoreQuestions": "repList",      // the questions
        "appStorePlayed": "repSummary",      // a played quiz
        "appStoreShop": "repShop",           // the shop
    ]

    /// True for one of the App Store scenes; a launch shows one scene.
    private(set) static var forAppStore = false

    /// The ordinary scene an App Store scene is made from.
    static func resolved(_ name: String) -> String {
        guard let base = appStoreScenes[name] else { return name }
        forAppStore = true
        return base
    }

    /// Punkt 72: the photographed page in the picture's language (the tests' page is Swedish).
    static var appStorePage: [ScannedLine] {
        let lines = demo("Fotosyntesen|Växter gör socker och syre av koldioxid, vatten och ljus.|Cellandningen|Sockret bryts ner i mitokondrierna.|- ger energi (ATP)",
                         "Photosynthesis|Plants make sugar and oxygen from carbon dioxide, water and light.|Cellular respiration|The sugar is broken down in the mitochondria.|- gives energy (ATP)")
            .split(separator: "|").map(String.init)
        let tops = [0.10, 0.14, 0.26, 0.30, 0.335] // as the tests' page: a gap before each heading keeps the parts apart
        let widths = [0.4, 0.8, 0.4, 0.8, 0.5] // a heading is narrower than its line, so it keeps its own row
        return zip(lines.indices, lines).map { i, text in
            ScannedLine(text: text, confidence: 0.97, box: CGRect(x: 0.1, y: tops[i], width: widths[i], height: 0.03))
        }
    }

    /// Ke111 §7: the staged accounts count in credits (D213), as every real one does. "12 frågor kvar" and
    /// "Räknas som 2 av dina 12" were only ever seen in these scenes.
    static func stagedCredits(_ remaining: Int, of limit: Int = 1500) -> DrillQuota {
        var credits = DrillQuota(used: max(limit - remaining, 0), limit: limit, per: "month", resets: "2026-12-01")
        credits.unit = "chars"
        credits.remaining = remaining
        credits.resets_day = "1 december"
        return credits
    }



    /// Ke90 (Kelly, 2026-11-26): the demo data in the app's language, so the English pictures (the App Store page is
    /// English first) do not show a Swedish quiz. Read once per launch; a launch has one language.
    static func demo(_ swedish: String, _ english: String) -> String {
        AppLanguage.current == .en ? english : swedish
    }

    /// A171: notes as someone might have written them: two headings, a list and a line of its own (made up).
    static let notes = demo("""
    Fotosyntesen
    Växter gör socker och syre av koldioxid, vatten och ljus.

    Cellandningen
    Sockret bryts ner i mitokondrierna.
    - ger energi (ATP)
    - koldioxid och vatten blir kvar

    Kom ihåg: provet är på torsdag.
    """, """
    Photosynthesis
    Plants make sugar and oxygen from carbon dioxide, water and light.

    Cellular respiration
    The sugar is broken down in the mitochondria.
    - gives energy (ATP)
    - carbon dioxide and water are left

    Remember: the quiz is on Thursday.
    """)

    /// A115: a text someone might want to hear over and over before an exam (made up).
    static let said = demo("Fotosyntes: koldioxid + vatten + ljus blir socker och syre.\nCellandning: socker + syre blir energi, koldioxid och vatten.",
                           "Photosynthesis: carbon dioxide + water + light become sugar and oxygen.\nCellular respiration: sugar + oxygen become energy, carbon dioxide and water.")


    /// A107: Fysikprovet is saved but not started: no sound is asked for yet.
    static let unstarted: Drill = {
        var made = Drill(title: "Fysikprovet", summary: DrillSummary(subject: "Fysik", grade: "åk 9", covers: "Kraft och rörelse."),
                         items: [
                            DrillItem(question: "Vad är en kraft?", short: "En kraft är något som kan ändra ett föremåls rörelse eller form.",
                                      long: "En kraft är något som kan ändra ett föremåls rörelse eller form. Den mäts i newton."),
                            DrillItem(question: "Vad säger Newtons första lag?", short: "Ett föremål fortsätter som förut om ingen kraft verkar på det.",
                                      long: "Ett föremål fortsätter som förut om ingen kraft verkar på det. Det kallas tröghetslagen."),
                         ])
        made.audioStarted = false
        return made
    }()

    /// A106 (Ke63): Biologiprovet as a text read aloud: two headings, nine sentences (made up, no student text).
    static let reading: Drill = {
        func part(_ sentences: [String], heading: Bool = false) -> DrillItem {
            var item = DrillItem.textPart(sentences.joined(separator: " "), part: heading ? .heading : .para)
            item.sentences = sentences
            return item
        }
        return Drill.text(title: demo("Biologiprovet", "The biology quiz"),
                          summary: DrillSummary(subject: demo("Biologi", "Biology"), grade: demo("åk 9", "year 9"), covers: ""),
                          parts: [
                            part([demo("Fotosyntesen", "Photosynthesis")], heading: true),
                            part([demo("Växter tillverkar sin egen näring genom fotosyntes.", "Plants make their own food through photosynthesis."),
                                  demo("Det sker i bladens gröna korn, kloroplasterna.", "It happens in the green grains of the leaves, the chloroplasts."),
                                  demo("Där fångar klorofyllet energin i solljuset.", "There the chlorophyll captures the energy in sunlight.")]),
                            part([demo("Växten tar upp koldioxid ur luften och vatten genom rötterna.",
                                       "The plant takes in carbon dioxide from the air and water through its roots."),
                                  demo("Med ljusets energi blir de till socker och syre.", "With the energy of the light they become sugar and oxygen."),
                                  demo("Sockret är växtens mat, och syret släpps ut genom klyvöppningarna.",
                                       "The sugar is the plant's food, and the oxygen is let out through the stomata.")]),
                            part([demo("Cellandningen", "Cellular respiration")], heading: true),
                            part([demo("I cellandningen bryts sockret ner igen.", "In cellular respiration the sugar is broken down again."),
                                  demo("Det sker i mitokondrierna, i alla levande celler.", "It happens in the mitochondria, in every living cell."),
                                  demo("Energin som frigörs använder cellen för att växa och röra sig.",
                                       "The cell uses the energy that is released to grow and to move.")]),
                          ])
    }()

    /// A102: Matteprovet, spoken with the numbers as words, shown with digits and formulas (`DrillItem.screen`).
    static let maths: Drill = {
        func item(_ q: String, _ s: String, _ l: String, shown: DrillScreenText) -> DrillItem {
            var item = DrillItem(question: q, short: s, long: l)
            item.screen = shown
            return item
        }
        return Drill(title: "Matteprovet", summary: DrillSummary(subject: "Matematik", grade: "åk 9", covers: "Geometri och historia om talen."),
                     items: [
                        item("Vad säger Pythagoras sats?", "a i kvadrat plus b i kvadrat är c i kvadrat.",
                             "a i kvadrat plus b i kvadrat är c i kvadrat. Det gäller i en rätvinklig triangel.",
                             shown: DrillScreenText(question: nil, short: "a² + b² = c².",
                                                    long: "a² + b² = c². Det gäller i en rätvinklig triangel.")),
                        item("Hur räknar man ut arean av en cirkel?", "A är pi gånger r i kvadrat.",
                             "A är pi gånger r i kvadrat. Pi är ungefär tre komma fjorton.",
                             shown: DrillScreenText(question: nil, short: "A = π · r².",
                                                    long: "A = π · r². π är ungefär 3,14.")),
                        item("När fick Sverige sin första järnväg för persontrafik?", "Artonhundrafemtiosex.",
                             "Artonhundrafemtiosex. Den gick mellan Örebro och Ervalla.",
                             shown: DrillScreenText(question: nil, short: "1856.", long: "1856. Den gick mellan Örebro och Ervalla.")),
                     ])
    }()

    /// A100: an exam whose sound could not be made at all (the voice service is out): Starta prov is grey.
    static let chemistry = Drill(title: "Kemiprovet", summary: DrillSummary(subject: "Kemi", grade: "åk 9", covers: "Syror och baser."),
                                 items: [DrillItem(question: "Vad är en syra?", short: "Ett ämne som lämnar ifrån sig vätejoner i vatten.",
                                                   long: "Ett ämne som lämnar ifrån sig vätejoner i vatten. Därför sjunker pH-värdet.")])

    /// A99: Biologiprovet with its second question a bit longer and its third very long (the server's classes).
    static var drillWithLengths: Drill {
        var copy = drill
        if copy.items.count > 2 {
            copy.items[1].lengthClass = .longer
            copy.items[2].lengthClass = .tooLong
        }
        return copy
    }

    /// A93: ChatGPT's answer for the found screen, 20 questions and one line that cannot be read.
    static let pastedAnswer: String = {
        let pairs = [
            ("Varför behöver växter ljus?", "Växter behöver ljus för fotosyntesen, där de gör socker av koldioxid och vatten. Ljuset ger energin, och sockret blir växtens mat."),
            ("Vad gör klorofyllet?", "Klorofyllet fångar ljusets energi. Det är grönt och sitter i kloroplasterna i bladens celler."),
            ("Vad är cellandning?", "Cellandning är när cellerna bryter ner socker med syre och får energi. Koldioxid och vatten blir kvar."),
            ("Varför är bladen gröna?", "Bladen är gröna för att klorofyllet tar upp rött och blått ljus men kastar tillbaka det gröna."),
        ]
        var text = "Här är dina frågor!\n\n"
        for i in 0..<20 {
            let (question, answer) = pairs[i % pairs.count]
            text += "Fråga: \(question)\nSvar: \(answer)\n\n"
        }
        return text
    }()

    static let items: [DrillItem] = [
        (demo("Varför behövs klorofyll?", "Why is chlorophyll needed?"),
         demo("Klorofyll fångar ljuset som fotosyntesen behöver.", "Chlorophyll captures the light that photosynthesis needs."),
         demo("Utan ljusets energi kan växten inte bygga socker av koldioxid och vatten.",
              "Without the energy of the light the plant cannot build sugar from carbon dioxide and water.")),
        (demo("Vad bildas vid fotosyntesen?", "What is formed in photosynthesis?"),
         demo("Socker och syre bildas av koldioxid och vatten.", "Sugar and oxygen are formed from carbon dioxide and water."),
         demo("Sockret ger växten energi och byggmaterial, och syret används av djur i cellandningen.",
              "The sugar gives the plant energy and building material, and animals use the oxygen in cellular respiration.")),
        (demo("Hur hänger fotosyntes och cellandning ihop?", "How are photosynthesis and cellular respiration connected?"),
         demo("Fotosyntesen bygger socker och cellandningen bryter ner det.", "Photosynthesis builds sugar and cellular respiration breaks it down."),
         demo("Den enas produkter är den andras råvaror, så kol och syre går runt i ett kretslopp.",
              "The products of one are the raw materials of the other, so carbon and oxygen go round in a cycle.")),
        (demo("Varför behöver cellen mitokondrier?", "Why does the cell need mitochondria?"),
         demo("Där sker cellandningen som ger cellen energi.", "That is where cellular respiration gives the cell its energy."),
         demo("Mitokondrierna gör om socker och syre till energi i form av ATP, koldioxid och vatten.",
              "The mitochondria turn sugar and oxygen into energy in the form of ATP, carbon dioxide and water.")),
        (demo("Vad är en näringskedja?", "What is a food chain?"),
         demo("Den visar vem som äter vem i ett ekosystem.", "It shows who eats whom in an ecosystem."),
         demo("Energin från solen går från växterna till växtätarna och vidare till rovdjuren, och det mesta blir värme på vägen.",
              "The energy from the sun goes from the plants to the plant-eaters and on to the predators, and most of it becomes heat on the way.")),
    ].map { DrillItem(question: $0.0, short: $0.1, long: $0.1 + " " + $0.2) }

    static let drill = Drill(title: demo("Biologiprovet", "The biology quiz"),
                             summary: DrillSummary(subject: demo("Biologi", "Biology"), grade: demo("åk 9", "year 9"),
                                                   covers: demo("Fotosyntes, cellandning, kolets kretslopp och näringskedjor.",
                                                                "Photosynthesis, cellular respiration, the carbon cycle and food chains.")),
                             items: items, questionCount: 20)

    static let history = Drill(title: demo("Historiaprovet", "The history quiz"),
                               summary: DrillSummary(subject: demo("Historia", "History"), grade: demo("åk 9", "year 9"),
                                                     covers: demo("Industriella revolutionen.", "The Industrial Revolution.")),
                               items: [
                                   DrillItem(question: "Varför började industrialiseringen i England?",
                                             short: "England hade kol, järn, kapital och kolonier som köpte varorna.",
                                             long: "England hade kol, järn, kapital och kolonier som köpte varorna. Dessutom fanns många arbetare som flyttat från landsbygden."),
                                   DrillItem(question: "Vad gjorde ångmaskinen viktig?",
                                             short: "Den gav kraft till fabriker, tåg och båtar oberoende av vatten och vind.",
                                             long: "Den gav kraft till fabriker, tåg och båtar oberoende av vatten och vind. Därför kunde fabrikerna ligga nära städerna."),
                               ])

    /// Once, before the first frame.
    static func seed(_ model: RepetitionModel, for name: String) {
        let name = resolved(name) // punkt 72
        // A173: the band is kept on the phone; a scene starts without what an earlier scene put on it.
        model.band?.clear()
        SayText.stagedChoice = nil
        SayText.stagedLater = false
        SayText.stagedReminder = false
        SayText.stagedTime = false
        SayText.stagedWheel = nil
        UserDefaults.standard.removeObject(forKey: SayHowLong.key) // a chosen length is staged only in its own scene
        UserDefaults.standard.removeObject(forKey: RepetitionModel.tempoKey) // another speed is staged only in its own scene
        for old in model.store.drills { model.store.delete(old.id) } // left by an earlier screen
        model.loadUnplayed() // read lazily, so it is read here before it is emptied
        for kept in model.unplayedTexts { model.forgetUnplayed(kept.id) } // D353: the dotted texts of an earlier screen too
        // A136: the voice, the style and "Skriv i takt" are staged only in their own scenes.
        UserDefaults.standard.removeObject(forKey: SayText.voiceKey)
        UserDefaults.standard.removeObject(forKey: SayText.inPaceKey)
        SayText.stagedStyle = nil
        SayText.stagedVoicesSheet = false
        SayText.stagedKeyboard = nil
        SayText.stagedKeyboardNumbers = false
        // Ke111 §2: the system's paste control is greyed out when there is nothing to paste. Two pictures show it
        // with a text to paste, the others without.
        if name == "repSaySimple" || name == "repSayStart" { UIPasteboard.general.string = "Fotosyntesen" } else { UIPasteboard.general.items = [] }
        // Ke111 §12 (Kelly): who reads always stands in the line under the button and in the sheet. The scenes of
        // Start have the catalog a real account has (they had none, so the line said "Nu, en gång · 120 krediter").
        if ["repSayStart", "repSaySimple", "repSayMore", "repSayWriteForMe", "repShopShort", "repSayBand", "repSayShared", "repSayLeft"].contains(name) {
            model.stageSayVoices([SayVoice(voice_id: "astrid0000000001", name: "Astrid"),
                                  SayVoice(voice_id: "elsa00000000002", name: "Elsa"),
                                  SayVoice(voice_id: "gustav000000003", name: "Gustav")], defaultName: "Astrid")
        }
        // A83: demo schools and publications instead of the server; my school is set except for the empty list.
        model.publishing = DemoPublishing(empty: name == "repSchoolsEmpty", failure: DemoPublishing.failure(for: name),
                                          noSchools: name == "repSchoolSearchNone")
        // A103/A104: no network, said before the user tries.
        if ["repSchoolsOffline", "repNewOffline", "repExamOffline", "repExamOfflineLine"].contains(name) { model.stageOffline(true) }
        model.mySchool = name == "repSchoolsEmpty" ? nil : DemoPublishing.school
        if name == "repSchoolsEmpty" { model.mySchoolAsked = true }
        // A100: a new user without exams has not started one, so no Fler lägen row (set here, scenes share defaults).
        if name == "repHomeEmpty" || name == "repOwnHomeEmpty" { UserDefaults.standard.set(false, forKey: "repetition.controlsChecked") }
        // A165 (D263): "Spela in själv" only in its own scenes, with pretend decks (nothing is recorded or played).
        model.ownOffer.close()
        model.ownOffer.serverAnswered(.credits)
        model.ownOffer.serverAnswered(.modelDown)
        model.ownDecks = ownDecks(for: name) // as in the app: always there (empty outside its own scenes)
        if name == "repOwnOffer" { model.serverRefused(.credits) }
        if name == "repOwnOfferDown" { model.serverRefused(.modelDown) }
        guard name != "repHomeEmpty", name != "repOwnHomeEmpty", name != "moreModes" else { return }
        // The newest is Start's "Nästa prov": Historia first, so Biologiprovet is on the card.
        if name != "repOwnHomeFirst" { model.store.save(history) } // A165: one quiz, so the way in shows under it
        model.store.save(drill)
        // A99: nothing left (D175); D351: in credits, as Toby's T23 reads them (b6fb2586).
        if name == "repQuotaUsedUp" { model.quota = stagedCredits(0) }
        model.stageExamRoom(nil)
        if name == "repNewNoRoom" || name == "repNewFits" { // A154: a new account's 1 500 credits, or 3 300
            var credits = DrillQuota(used: 0, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = name == "repNewFits" ? 3300 : 1500
            credits.resets_day = "1 december"
            model.quota = credits
            model.stageExamRoom(ExamRoom(perQuestion: 642, minQuestions: 3, longWords: model.longAnswerLength.words)) // K110
        }
        if name == "repLength" || name == "repLengthEdit" { model.store.save(drillWithLengths) }
        // A104: the sound is being made (no file yet, nothing wrong); the month's questions ran out for an exam.
        if name == "repSoundMaking" { model.store.save(chemistry) }
        if name == "repQuotaExam" { model.stagedQuotaExceeded.insert(history.id) }
        if name == "repHelpTryUsedUp" { model.quota = stagedCredits(0) } // D351: in credits, as every real account
        if name == "repNumbers" || name == "repNumbersEdit" { model.store.save(maths) } // A102
        if name == "repSoundProblemNone", let audio = model.audio as? DeviceVoiceDrillAudio {
            model.store.save(chemistry) // no files at all
            audio.stagedProblems[chemistry.id] = CloudDrillAudio.unavailableLine
        }
        // A168: the quiz played last is first on Start only in its own scene (one place is remembered at a time).
        model.practiceSummary = nil
        if name == "repHomeLastPlayed" {
            RepetitionProgress(drillID: history.id, index: 1, savedAt: Date()).save()
        } else if name != "repHomeStarted", name != "repHomeSoundProblem",
                  RepetitionProgress.load()?.drillID == history.id {
            RepetitionProgress.clear()
        }
        // N6: the row "Vändkort" new, or with two cards that got "Inte än" (kept on the phone only)
        model.flashcards.forget(drill.id)
        if name == "repFlashRowLeft" {
            var deck = model.flashcards.deck(for: drill)
            for known in [false, true, false] {
                deck.turn()
                deck.mark(known: known)
            }
            model.flashcards.keep(deck, for: drill.id)
        }
        if name == "repSummary" || name == "repSummaryNone" {
            let asked = name == "repSummary" ? [1, 3, 4] : []
            model.practiceSummary = PracticeSummary(.init(drill: drill, heard: drill.items.count, laps: 2, asked: asked),
                                                    origin: nil, inStore: { _ in true })
        }
        // A100: Fler lägen shows only after the first exam was started (the control check).
        if name == "repHomeNew" { UserDefaults.standard.set(false, forKey: "repetition.controlsChecked") }
        if name == "repHomeStarted" || name == "repHomeSoundProblem" {
            UserDefaults.standard.set(true, forKey: "repetition.controlsChecked")
        }
        if name == "repSoundProblem" || name == "repHomeSoundProblem", let audio = model.audio as? DeviceVoiceDrillAudio {
            audio.stagedProblems[history.id] = CloudDrillAudio.unavailableLine
            audio.stagedProblems[drill.id] = name == "repHomeSoundProblem" ? CloudDrillAudio.unavailableLine : nil
        }
        // Biologiprovet's sound is ready (silent files). Historiaprovet's is not (Kelly K4: "Delas när ljudet är
        // klart (4 av 6)"): its first question has all its files, the second only its question.
        if let audio = model.audio as? DeviceVoiceDrillAudio {
            let silence = [Int16](repeating: 0, count: 1_600)
            for item in drill.items {
                for text in [item.question, item.short, item.long] {
                    try? WAVWriter.write(samples: silence, sampleRate: 16_000, to: audio.url(text: text))
                }
            }
            let first = history.items[0]
            // Punkt 72: in the App Store pictures every quiz is ready, so no line says how much sound is left.
            let historyTexts = forAppStore ? history.items.flatMap { [$0.question, $0.short, $0.long] }
                                           : [first.question, first.short, first.long, history.items[1].question]
            for text in historyTexts {
                try? WAVWriter.write(samples: silence, sampleRate: 16_000, to: audio.url(text: text))
            }
        }
        if name == "repHomeSaid" || name == "repHomeSaidOnly" || name == "repHomeUnplayed" { // A132 (D215)
            if name == "repHomeSaid" {
                model.store.save(history)
                model.store.save(drill)
            }
            for text in ["HISTORIA – 1880–1918\nNationalism = stark kärlek till den egna nationen.", said] {
                var made = Drill.text(title: SaidText.title(text), summary: DrillSummary(subject: "", grade: "", covers: ""),
                                      parts: SaidText.parts(text).map { DrillItem.textPart($0, part: .para) })
                made.said = true
                model.store.save(made)
            }
            var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = 1236
            model.quota = credits
            // D353 (Kelly §7): a written text that a share replaced before it was played, first under Senaste with a dot.
            if name == "repHomeUnplayed" { model.keepUnplayed(demo("Fotosyntesen. Växter gör socker av ljus.", "Photosynthesis. Plants make sugar from light.")) }
            SayText.stagedForScreenshots = nil
            SayText.stagedRefusal = nil
            return
        }
        model.shop = nil
        if ["repNewNoRoom", "repNewFits", "repUnstartedTooMany", "repHelpTryUsedUp"].contains(name) { // + punkt 13, 25 // A154: "Fyll på" is offered only when there is a shop
            let shop = CreditShop(front: StagedStoreFront(), server: StagedPurchaseServer(),
                                  defaults: UserDefaults(suiteName: "screenshot-shop") ?? .standard)
            model.shop = shop
            Task { await shop.load() }
        }
        SayText.stagedRetry = false
        SayText.stagedMaterial = nil
        SayText.stagedStarting = false
        SayText.stagedMotion = false
        SayText.stagedFold = false
        SayMotion.forcedReduceMotion = false
        if name == "repMotionFold" { // A150 (Kelly Ke83): the player over Start, pulled down (the view pulls itself)
            model.store.save(history)
            model.store.save(drill)
            var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = 1236
            model.quota = credits
            model.stageSayVoices([], defaultName: "Astrid")
            SayText.stagedForScreenshots = nil
            SayText.stagedRefusal = nil
            SayText.stagedCost = nil
            stagePlaying(model, text: said, waiting: false)
            model.showsPlayer = true
            SayText.stagedFold = true
            return
        }
        if name == "repMotion" || name == "repMotionReduced" { // A150 (D231): how the card moves, recorded for Kelly
            model.store.save(history)
            model.store.save(drill)
            var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = 1236
            model.quota = credits
            model.stageSayVoices([], defaultName: "Astrid")
            UserDefaults.standard.set(true, forKey: SayText.hasPlayedKey)
            SayText.stagedForScreenshots = nil
            SayText.stagedRefusal = nil
            SayText.stagedCost = nil
            SayText.stagedMotion = true
            SayMotion.forcedReduceMotion = name == "repMotionReduced"
            return
        }
        if name == "repSayWaiting" { // A144 (D225, Kelly): after 8 s the line, and the spinner goes on
            model.store.save(history)
            model.store.save(drill)
            var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = 1236
            model.quota = credits
            SayText.stagedForScreenshots = said
            SayText.stagedCost = 120
            SayText.stagedRefusal = SayText.slowServerLine
            SayText.stagedStarting = true
            return
        }
        if name == "repSaySlow" || name == "repSayNoNet" || name == "repSayBig" { // A135 (D219.3), A139 (D222)
            model.store.save(history)
            model.store.save(drill)
            let big = name == "repSayBig"
            var credits = DrillQuota(used: big ? 0 : 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = big ? 5392 : 1236
            model.quota = credits
            SayText.stagedForScreenshots = said
            SayText.stagedCost = big ? 1251 : 120
            SayText.stagedRefusal = big ? nil : name == "repSaySlow" ? SayText.failedLine : SayText.slowLine
            SayText.stagedRetry = !big
            return
        }
        // D366: the ways Säg fails, each with its line and its next step.
        if ["repSayServerNo", "repSayLinkOffline", "repSayNoText", "repSayCut", "repSayCamera", "repSayShareFailed"].contains(name) {
            model.store.save(history)
            model.store.save(drill)
            var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = 1236
            model.quota = credits
            SayText.stagedCost = 120
            switch name {
            case "repSayServerNo": // the server said no, not about credits: Försök igen
                SayText.stagedForScreenshots = said
                SayText.stagedRefusal = SaidText.refusalLine(problem: nil, quotaExceeded: false)
                SayText.stagedRetry = true
            case "repSayLinkOffline": // a link without a network
                SayText.stagedForScreenshots = nil
                SayText.stagedMaterial = (NetworkStatus.noNetworkLine, .retry)
            case "repSayNoText": // a scanned PDF without text
                SayText.stagedForScreenshots = nil
                let name = "Biologi.pdf"
                SayText.stagedMaterial = (String(localized: "\(name) har ingen text som går att läsa. Fota sidorna i stället."), .photo)
            case "repSayShareFailed": // Schrute's `shareFailed`: what was shared could not be read
                SayText.stagedForScreenshots = nil
                model.stageShareFailed()
            case "repSayCut": // more than the server reads
                SayText.stagedForScreenshots = said
                SayText.stagedMaterial = (SayText.cutLine, nil)
            default: // the camera refused
                SayText.stagedForScreenshots = nil
                SayText.stagedMaterial = (String(localized: "EarMind får inte använda kameran. Tillåt den i Inställningar, eller välj bilder ur bildbiblioteket."), .settings)
            }
            return
        }
        if name == "repHomeSaidMarks" { // A136 (Kelly's review): the style's first word, else the voice's name
            model.store.save(history)
            model.store.save(drill)
            model.stageSayVoices([SayVoice(voice_id: "nils000000000004", name: "Nils"),
                                  SayVoice(voice_id: "astrid0000000001", name: "Astrid")], defaultName: "Astrid")
            for (text, style, voice) in [("HISTORIA – 1880–1918\nNationalism = stark kärlek till den egna nationen.", String?.none, String?.some("nils000000000004")),
                                         (said, nil, nil), ("1918: Vapenstillestånd.", "Lugnt, som en lärare", nil),
                                         ("Tre rader att kunna.", nil, "astrid0000000001")] {
                var made = Drill.text(title: SaidText.title(text), summary: DrillSummary(subject: "", grade: "", covers: ""),
                                      parts: SaidText.parts(text).map { DrillItem.textPart($0, part: .para) })
                made.said = true
                made.style = style
                made.voiceID = voice
                model.store.save(made)
            }
            var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = 1236
            model.quota = credits
            SayText.stagedForScreenshots = nil
            SayText.stagedRefusal = nil
            return
        }
        if name.hasPrefix("repShop") { // A134 (D218), A141 (D224): packs, the weekly card and the invitation
            model.store.save(history)
            model.store.save(drill)
            let short = name == "repShopShort" || name == "repShopRefused" || name.hasPrefix("repShopShortKeyboard")
            var credits = DrillQuota(used: short ? 1412 : 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = short ? 88 : 1236
            credits.resets_day = "1 december"
            credits.subscription = DrillQuota.Subscription(active: name.hasPrefix("repShopWeekly"), until: "2026-11-24T10:00:00.000Z",
                                                           week_used: name.hasPrefix("repShopWeekly") ? 3800 : 0, week_limit: 20_000)
            if name.hasPrefix("repShopWeekly") { credits.remaining = 17_436 }
            if name == "repShopWelcome" { // Ke77 §1b: a new account, only its welcome credits
                credits.remaining = 5000
                credits.gift = DrillQuota.Gift(left: 5000, welcome: 5000, invite: 0)
            }
            model.quota = credits
            let server = StagedPurchaseServer()
            server.rewarded = name == "repShopReward"
            let shopDefaults = UserDefaults(suiteName: "screenshot-shop") ?? .standard
            shopDefaults.removeObject(forKey: CreditShop.seenRewardKey)
            let front = StagedStoreFront()
            front.isEmpty = name == "repShopEmpty"
            if name.hasPrefix("repShopLaunch") { // A161: two days and four hours of the week are left
                front.hasLaunchPacks = true
                let end = Date().addingTimeInterval(2 * 86_400 + 4 * 3600 + 120)
                server.offer = LaunchOffer(startsAt: end.addingTimeInterval(-7 * 86_400), endsAt: end, percent: 65)
                shopDefaults.removeObject(forKey: CreditShop.launchSheetDayKey)
            }
            let shop = CreditShop(front: front, server: server, defaults: shopDefaults)
            model.shop = shop
            Task { await shop.load() }
            SayText.stagedForScreenshots = ["repShopShort", "repShopWeeklyHome", "repShopRefused"].contains(name)
                || name.hasPrefix("repShopShortKeyboard") ? said : nil
            // A153 (Kelly): "Fyll på" above the keyboard; in the style row Spela is greyed out instead
            if name == "repShopShortKeyboard" { SayText.stagedKeyboard = "text" }
            if name == "repShopShortKeyboardStyle" { SayText.stagedKeyboard = "style" }
            // Kelly (kop.md §2): after the server's 402 the row is the same as before it.
            SayText.stagedRefusal = name == "repShopRefused"
                ? "Det här kostar 120 krediter. Du har 88 kvar. Nya krediter den 1 december." : nil
            SayText.stagedCost = 120
            return
        }
        SayText.stagedPicked = nil
        UserDefaults.standard.removeObject(forKey: SayText.mixKey)
        SayText.stagedCompressed = nil
        // A184: after "Inte nu" the phone's own voice reads, and the same line stands under Spela.
        SayText.stagedPhoneVoice = name == "repNotesPhone" || name == "repAINotNow"
        SayText.stagedClips = name == "repSayStart"
        SayText.stagedMore = name == "repSayMore" // Ke111 §4: the sheet Uppspelning is up
        SayText.stagedAI = name == "repAISheet" || name == "repAIOverNew" || name == "repAIOverPlayer" ? "sheet" : nil // A184
        SayText.stagedTopic = name == "repSayWriteForMe" ? demo("fotosyntesen för åk 8", "photosynthesis for year 8") : nil // punkt 29
        if name == "repSayBandAdd" { // Toby T82: the band has two texts; a third is written, the keyboard is up
            model.store.save(history)
            model.store.save(drill)
            model.band?.addText(notes)
            model.band?.addText(demo("Glosor vecka 12: hund – dog, katt – cat.", "Vocabulary week 12: hund – dog, katt – cat."))
            SayText.stagedForScreenshots = demo("Mitokondrien är cellens kraftverk. Där bryts sockret ner med syre.", "The mitochondrion is the cell's power plant. There the sugar is broken down with oxygen.")
            SayText.stagedKeyboard = "text"
            return
        }
        if name == "repSayRecord" || name == "repSayVideo" || name == "repSayBand" || name == "repSayLater" || name == "repSayReminder" { // A173: the clips (A174's band)
            model.store.save(history)
            model.store.save(drill)
            SayText.stagedForScreenshots = nil
            SayText.stagedLater = name == "repSayLater"
            SayText.stagedReminder = name == "repSayReminder" // D298: it comes by its reminder
            if name == "repSayBand" || name == "repSayLater" || name == "repSayReminder" {
                model.band?.addText(notes)
                model.band?.addText(demo("Glosor vecka 12: hund – dog, katt – cat.", "Vocabulary week 12: hund – dog, katt – cat."))
            } else {
                SayText.stagedChoice = name == "repSayRecord" ? .record : .video
            }
            return
        }
        if name == "repSayStart" { // A173: the question and the three choices, Senaste under them
            model.store.save(history)
            model.store.save(drill)
            for text in [demo("Glosor vecka 12: hund – dog, katt – cat.", "Vocabulary week 12: hund – dog, katt – cat."), notes] {
                var made = Drill.text(title: SaidText.title(text), summary: DrillSummary(subject: "", grade: "", covers: ""),
                                      parts: SaidText.parts(text).map { DrillItem.textPart($0, part: .para) })
                made.said = true
                model.store.save(made)
            }
            SayText.stagedForScreenshots = nil
            return
        }
        if name == "repSayChanged" { // A173: what "Mer" hides is said on its button
            model.stageSayVoices([SayVoice(voice_id: "astrid0000000001", name: "Astrid")], defaultName: "Nils")
            UserDefaults.standard.set("astrid0000000001", forKey: SayText.voiceKey)
            UserDefaults.standard.set(1.5, forKey: RepetitionModel.tempoKey)
        }
        if name == "repSaySimple" || name == "repSayChanged" || name == "repSayShared" || name == "repSayLeft" { SayText.stagedCost = 120 } // the line under the button
        if name == "repSayShared" { // D340: a share waits; the field takes it and says what became of its own text
            let inbox = ShareInbox(root: FileManager.default.temporaryDirectory.appendingPathComponent("SceneShareInbox", isDirectory: true))
            var material = SharedMaterial()
            material.text = demo("Mitokondrien är cellens kraftverk. Där bryts sockret ner med syre.", "The mitochondrion is the cell's power plant. There the sugar is broken down with oxygen.")
            if let folder = try? inbox.begin(material.id), inbox.commit(material, in: folder) {
                model.shareInbox = inbox
                model.lookForShared()
            }
        }
        if name == "repSayTime" || name == "repSayTimeWheel" || name == "repSayLengthWheel" { // A177
            SayText.stagedTime = name != "repSayLengthWheel"
            UserDefaults.standard.set(SayHowLong.minutes(90).rawValue, forKey: SayHowLong.key)
            SayText.stagedWheel = name == "repSayTimeWheel" ? "time" : name == "repSayLengthWheel" ? "length" : nil
        }
        if name == "repSayNoEnd" { UserDefaults.standard.set(SayHowLong.untilStopped.rawValue, forKey: SayHowLong.key) }
        if name == "repNotes" || name == "repNotesPhone" || name == "repSaySimple" || name == "repSayMore" || name == "repSayWriteForMe"
            || name == "repSayShared" || name == "repSayLeft"
            || name == "repSayChanged" || name == "repSayTime" || name == "repSayNoEnd" || name == "repSayTimeWheel"
            || name == "repSayLengthWheel" || name == "repAISheet" || name == "repAINotNow" {
            // A171: notes of three parts in the field. A173: the same text in the simple card.
            model.store.save(history)
            model.store.save(drill)
            var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = 1236
            model.quota = credits
            SayText.stagedForScreenshots = notes
            if name == "repSayLeft" { // Kelly §24.5: the same text was played before and left in the middle
                var made = Drill.text(title: SaidText.title(notes), summary: DrillSummary(subject: "", grade: "", covers: ""),
                                      parts: SaidText.parts(notes).map { DrillItem.textPart($0, part: .para) })
                made.said = true
                model.store.save(made)
                let sentences = made.readingTexts
                if sentences.count > 1 {
                    let place = sentences.count / 2
                    ReadingProgress.save(made.id, sentence: place, text: sentences[place], UserDefaults.standard)
                }
            }
            return
        }
        if name.hasPrefix("repSayCompress") { // A163: a text worth shortening; Komprimera, and after it Ångra
            model.store.save(history)
            model.store.save(drill)
            var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = 1236
            model.quota = credits
            let long = demo("Fotosyntesen är den process där gröna växter använder solens ljus för att göra socker av koldioxid och vatten. "
                + "Den sker i kloroplasterna, där klorofyllet fångar ljuset. Som restprodukt bildas syre, som djur och människor andas.",
                            "Photosynthesis is the process in which green plants use the light of the sun to make sugar from carbon dioxide and water. "
                + "It happens in the chloroplasts, where the chlorophyll captures the light. Oxygen is formed as a by-product, which animals and people breathe.")
            SayText.stagedForScreenshots = long
            SayText.stagedCompressed = name == "repSayCompressed" ? MockTextShortener.firstHalf(long) : nil
            return
        }
        if name == "repSayKeyboardShort" { // A153: one row of text, nothing else on the card
            model.store.save(history)
            model.store.save(drill)
            var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = 1236
            model.quota = credits
            SayText.stagedForScreenshots = "Fotosyntes: koldioxid + vatten + ljus blir socker och syre."
            SayText.stagedRefusal = nil
            SayText.stagedCost = 59
            SayText.stagedKeyboard = "text"
            return
        }
        if ["repSayStyle", "repSayVoices", "repSayVoicesUser", "repSayPicked",
            "repSayKeyboard", "repSayKeyboardStyle", "repSayKeyboardNumbers"].contains(name) { // A136 (D220, Kelly Ke75), A140, A153
            model.store.save(history)
            model.store.save(drill)
            var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = 1236
            model.quota = credits
            // Voices under review reach the owner's account only; an ordinary user never sees "Att provlyssna".
            model.stageSayVoices([
                SayVoice(voice_id: "astrid0000000001", name: "Astrid", preview_url: "https://example.com/astrid.mp3", description: "Lugn, rikssvenska"),
                SayVoice(voice_id: "elsa00000000002", name: "Elsa", preview_url: "https://example.com/elsa.mp3", description: "Ung, glad"),
                SayVoice(voice_id: "gustav000000003", name: "Gustav", preview_url: "https://example.com/gustav.mp3", description: "Mörk, tydlig"),
                SayVoice(voice_id: "nils000000000004", name: "Nils", preview_url: "https://example.com/nils.mp3", description: "Skånska"),
                SayVoice(voice_id: "maja000000000005", name: "Maja", preview_url: "https://example.com/maja.mp3", description: "Göteborgska"),
                SayVoice(voice_id: "hindi00000000006", name: "Hindi", preview_url: "https://example.com/hindi.mp3", description: "Svenska med indisk brytning", review: true),
            ].filter { name != "repSayVoicesUser" || !$0.isUnderReview }, defaultName: "Astrid")
            if name == "repSayPicked" { // A140 (K99): no voice chosen, a style: the server chose Gustav
                SayText.stagedPicked = ("gustav000000003", demo("Mörk och tydlig, passar en lärare.", "Deep and clear, right for a teacher."))
            } else {
                UserDefaults.standard.set("astrid0000000001", forKey: SayText.voiceKey)
                UserDefaults.standard.set(true, forKey: SayText.inPaceKey)
            }
            SayText.stagedForScreenshots = said
            SayText.stagedStyle = demo("Lugnt, som en lärare", "Calm, like a teacher")
            SayText.stagedVoicesSheet = name == "repSayVoices" || name == "repSayVoicesUser"
            if name.hasPrefix("repSayKeyboard") { // A153: the keyboard comes up by itself
                SayText.stagedKeyboard = name == "repSayKeyboardStyle" ? "style" : "text"
                SayText.stagedKeyboardNumbers = name == "repSayKeyboardNumbers"
            }
            SayText.stagedRefusal = nil
            SayText.stagedCost = 120 // K92: a new voice or style is new sound
            return
        }
        if name == "repSayUnlimited" { // A133 (D216): the owner's account has no limit
            model.store.save(history)
            model.store.save(drill)
            var credits = DrillQuota(used: 0, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.unlimited = true
            model.quota = credits
            SayText.stagedForScreenshots = said
            SayText.stagedRefusal = nil
            SayText.stagedCost = nil
            return
        }
        if name == "repSayCredits" || name == "repSayCreditsShort" || name == "repCreditsSheet" { // A131 (D213)
            model.store.save(history)
            model.store.save(drill)
            var credits = DrillQuota(used: name == "repSayCreditsShort" ? 1412 : 264, limit: 1500, per: "month", resets: "2026-12-01")
            credits.unit = "chars"
            credits.remaining = name == "repSayCreditsShort" ? 88 : 1236
            credits.resets_day = "1 december"
            model.quota = credits
            SayText.stagedForScreenshots = name == "repCreditsSheet" ? nil : said
            SayText.stagedRefusal = nil
            SayText.stagedCost = 120 // K92: what the server would answer for this text
            return
        }
        if name == "repCredits" || name == "repHomeCredits" { // A117
            model.store.save(history)
            model.store.save(drill)
            model.quota = stagedCredits(1236) // D351: the sheet shows credits only
            if name == "repHomeCredits" { // Kelly G4 (A132): Start is shown in credits now (D213)
                var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
                credits.unit = "chars"
                credits.remaining = 1236
                model.quota = credits
            }
            return
        }
        if name.hasPrefix("repSay") { // A115 (D203)
            model.store.save(history)
            model.store.save(drill)
            model.quota = stagedCredits(1236)
            SayText.stagedForScreenshots = name == "repSayText" || name == "repSayRefused" ? said : nil
            // Kelly §20: the line says who reads, as in the app once the voices are here.
            if name == "repSayText" { model.stageSayVoices([SayVoice(voice_id: "astrid0000000001", name: "Astrid")], defaultName: "Astrid") }
            // A130 (D212): the server refused Spela (402), in its own words (D365: in credits).
            SayText.stagedRefusal = name == "repSayRefused"
                ? SaidText.refusalLine(problem: "Det här kostar 764 krediter. Du har 0 kvar. Nya krediter 1 december.", quotaExceeded: true)
                : nil
            if name == "repSayRefused" {
                model.quota = stagedCredits(0)
                return
            }
            guard name != "repSayText" else { return }
            let text = Drill.text(title: SaidText.title(said), summary: DrillSummary(subject: "", grade: "", covers: ""),
                                  parts: SaidText.parts(said).map { DrillItem.textPart($0, part: .para) })
            let reader = ReadingPlayer(parts: text.readingParts, audio: { _ in nil }, source: FileRepetitionAudioSource(),
                                       timer: TaskRepetitionTimer())
            // Toby (T36 after K100): the card says "Gör ljudet …" before there is any sound; after 8 s the line (D225).
            let waits = name == "repSayOnCardWaiting"
            reader.stageForScreenshot(waits ? .waitingForAudio : .reading, sentence: waits ? 0 : 1)
            let goesRound = name == "repSayPlay" || name == "repSayOnCard" || waits
            model.session.stageSaying(text, reader: reader, minutes: goesRound ? 10 : nil, lap: goesRound && !waits ? 3 : 1, waiting: waits)
            SayText.stagedWaitNote = waits ? SayText.slowServerLine : nil
            if name == "repSayOnCard" || waits { // A132 (D215.6, Ke72): it plays on the card on Start
                model.stageSayVoices([], defaultName: "Astrid") // A140 (D223): the voice that speaks is named
                var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
                credits.unit = "chars"
                credits.remaining = 1236
                model.quota = credits
            }
            return
        }
        if name.hasPrefix("repOff") { // A112 (D200): the voice service is out
            let staged = model.audio as? DeviceVoiceDrillAudio
            if name == "repOffUnstarted" {
                model.store.save(unstarted)
                staged?.stagedProblems[unstarted.id] = CloudDrillAudio.unavailableLine
                return
            }
            model.store.save(reading) // no files: the text is here, its sound is not
            staged?.stagedProblems[reading.id] = CloudDrillAudio.unavailableLine
            guard name == "repOffTextPlay" else { return }
            let reader = ReadingPlayer(parts: reading.readingParts, audio: { _ in nil }, source: FileRepetitionAudioSource(),
                                       timer: TaskRepetitionTimer())
            reader.stageForScreenshot(.waitingForAudio, sentence: 5)
            model.session.stageForScreenshot(reading, reader: reader)
            return
        }
        if name.hasPrefix("repUnstarted") || name == "repHomeUnstarted" { // A107: the newest exam
            var exam = RepetitionDemo.unstarted
            exam.startCost = 1_900 // A131 (K90): the server's number for it, as a made exam has (Ke111 §7)
            model.store.save(exam)
            if name == "repUnstartedText" { // A110
                var text = reading
                text.audioStarted = false
                model.store.save(text)
            }
            // Kelly Ke64b N1: what starting counts as, and a month that does not cover it.
            model.quota = stagedCredits(name == "repUnstartedTooMany" ? 88 : 1236)
            return
        }
        if name.hasPrefix("repText") || name == "repHomeText" { // A106: the text is the newest exam, with its sound
            model.store.save(reading)
            if name != "repTextMaking", let audio = model.audio as? DeviceVoiceDrillAudio {
                for item in reading.items {
                    try? WAVWriter.write(samples: [Int16](repeating: 0, count: 1_600), sampleRate: 16_000, to: audio.url(text: item.long))
                }
            }
            if name == "repHomeText" { UserDefaults.standard.set(true, forKey: "repetition.controlsChecked") }
            let reader = ReadingPlayer(parts: reading.readingParts, audio: { _ in nil }, source: FileRepetitionAudioSource(),
                                       timer: TaskRepetitionTimer())
            switch name {
            case "repTextPlay": reader.stageForScreenshot(.reading, sentence: 5)
            case "repTextPaused": reader.stageForScreenshot(.reading, sentence: 5, paused: true)
            case "repTextEnd": reader.stageForScreenshot(.atEnd, sentence: 10)
            case "repTextWaiting": reader.stageForScreenshot(.waitingForAudio, sentence: 7)
            case "repTextLostOutput": // D366: the AirPods' sound went
                reader.stageForScreenshot(.reading, sentence: 5, paused: true)
                reader.stagePausedForLostOutput()
            case "repTextNoSound": // D340/D366: the sound could not be made
                reader.stageForScreenshot(.reading, sentence: 5, paused: true)
                model.stageSoundCouldNotBeMade(reading.id)
            case "repTextOffline": // D366: the network went mid-text
                reader.stageForScreenshot(.waitingForAudio, sentence: 7)
                model.stageOffline(true)
            default: return
            }
            model.session.stageForScreenshot(reading, reader: reader)
            return
        }
        let player = RepetitionPlayer(count: drill.items.count, track: { _ in nil }, source: FileRepetitionAudioSource(),
                                      timer: TaskRepetitionTimer(), thinkingSeconds: 6)
        switch name {
        case "repPlayThink": player.stageForScreenshot(.thinking(1), index: 1, lap: 1)
        case "repPlayFirst":
            player.isFirstLap = true // Kelly N1: "Tryck på AirPods för svaret"
            player.stageForScreenshot(.thinking(0), index: 0)
        case "repPlayAnswer", "repAIOverPlayer": player.stageForScreenshot(.answer(1, .long), index: 1, lap: 1)
        case "repPaused": player.stageForScreenshot(.answer(1, .long), index: 1, lap: 1, paused: true)
        case "repPausedLostOutput": // D366: the AirPods' sound went mid-quiz
            player.stageForScreenshot(.answer(1, .long), index: 1, lap: 1, paused: true)
            player.stagePausedForLostOutput()
        case "repWaiting": player.stageForScreenshot(.waitingForAudio(3), index: 3)
        case "repWaitingProblem":
            // A100: the sound stopped coming mid-exam (the voice service is out): the line instead of "Gör ljud …".
            (model.audio as? DeviceVoiceDrillAudio)?.stagedProblems[drill.id] = CloudDrillAudio.unavailableLine
            player.stageForScreenshot(.waitingForAudio(3), index: 3)
        default: return
        }
        model.session.stageForScreenshot(drill, player: player)
    }

    // A165 (D263): the user's own decks as the pictures show them: the real core (A164) in a folder of its own,
    // with a silent voice, silent files for what is "recorded", and a recorder that records nothing.
    /// The deck whose screen the pictures show.
    static var ownShown: UUID?

    final class StagedOwnRecorder: OwnRecording {
        var elapsed: TimeInterval = 4
        var levelDBFS: Double? = -28
        var onLimit: (@MainActor () -> Void)?
        func start(to url: URL) async throws(OwnRecordingError) {}
        func stop() -> TimeInterval? { nil }
        func cancel() {}
    }

    static func ownDecks(for name: String) -> OwnDeckModel {
        let folder = FileManager.default.temporaryDirectory.appending(path: "screenshot-own-\(UUID().uuidString)", directoryHint: .isDirectory)
        let store = OwnDeckStore(folder: folder)
        let decks = OwnDeckModel(store: store, audio: OwnDeckAudio(store: store, voice: SilentPhoneVoice()), recorder: StagedOwnRecorder())
        ownShown = nil
        // Nothing recorded yet: the other scenes, and the two that show the way in before the first deck.
        if !name.hasPrefix("repOwn") || name == "repOwnHomeEmpty" || name == "repOwnHomeFirst" { return decks }
        // The newest deck is listed first, so the glossary is made before the biology.
        let glossary = decks.addDeck(title: demo("Engelska glosor", "Spanish vocabulary"))
        for (question, answer) in [(demo("Vad heter självständig på engelska?", "What is independent in Spanish?"), demo("Independent.", "Independiente.")),
                                   (demo("Vad heter trots att på engelska?", "What is although in Spanish?"), demo("Although.", "Aunque."))] {
            guard let card = decks.addCard(to: glossary.id, question: question, answer: answer) else { continue }
            decks.stageRecorded(.question, card: card.id, in: glossary.id, seconds: 3)
            decks.stageRecorded(.answer, card: card.id, in: glossary.id, seconds: 2)
        }
        let biology = decks.addDeck(title: demo("Biologi kapitel 3", "Biology chapter 3"))
        ownShown = biology.id
        let first = decks.addCard(to: biology.id, question: demo("Vad gör mitokondrien?", "What does the mitochondrion do?"),
                                  answer: demo("Den omvandlar näring till energi som cellen kan använda.", "It turns nutrients into energy the cell can use."))
        let second = decks.addCard(to: biology.id, question: demo("Vad är fotosyntes?", "What is photosynthesis?"),
                                   answer: demo("Växter gör socker och syre av koldioxid, vatten och ljus.",
                                                "Plants make sugar and oxygen from carbon dioxide, water and light."))
        decks.addCard(to: biology.id, question: demo("Vad är skillnaden mellan DNA och RNA?", "What is the difference between DNA and RNA?"),
                      answer: demo("DNA lagrar arvet, RNA bär ut det till cellen.", "DNA stores the genes, RNA carries them out to the cell."))
        if let first {
            decks.stageRecorded(.question, card: first.id, in: biology.id, seconds: 3)
            decks.stageRecorded(.answer, card: first.id, in: biology.id, seconds: 6)
        }
        if let second {
            decks.stageRecorded(.question, card: second.id, in: biology.id, seconds: 2)
            if name == "repOwnRecording" { // the second card's answer is being read in
                decks.stage(recording: OwnDeckModel.Target(deckID: biology.id, cardID: second.id, part: .answer))
            }
        }
        if name == "repOwnDeckNew" { ownShown = OwnDeckTidy.newDeck(in: decks).id }
        return decks
    }

    /// The check after the three presses: all arrived, or AirPods 1/2 (two presses came as play/pause, three never).
    static func stagedCheck(allWork: Bool) -> ControlCheck {
        let check = ControlCheck(hub: RemoteCommandHub(), waitSeconds: 3600, activatesAudio: false,
                                 defaults: UserDefaults(suiteName: "screenshot-controlcheck") ?? .standard)
        check.restart()
        check.received(.toggle)
        if allWork {
            check.received(.next)
            check.received(.previous)
        } else {
            check.received(.toggle)
            check.timedOut()
        }
        return check
    }

    @ViewBuilder
    static func view(_ name: String, listening: ListeningModel) -> some View {
        let name = resolved(name) // punkt 72
        if let model = listening.repetition {
            switch name {
            case "repReminderAsk":
                Color(.systemGroupedBackground).ignoresSafeArea()
                    .sheet(isPresented: .constant(true)) {
                        PracticeReminderQuestion(model: model)
                    }
            case "repReminderSettings", "repReminderDenied":
                NavigationStack {
                    Form { PracticeReminderSection(model: model, stagedDenied: name == "repReminderDenied") }
                        .navigationTitle("Inställningar")
                        .navigationBarTitleDisplayMode(.inline)
                }
            case "repUnstartedText", "repOffText": NavigationStack { DrillView(model: model, drillID: reading.id) }
            case "repOffUnstarted": NavigationStack { DrillView(model: model, drillID: unstarted.id) }
            case "repOffTextPlay": RepetitionPlayerView(model: model)
            case "repUnstarted", "repUnstartedTooMany": NavigationStack { DrillView(model: model, drillID: unstarted.id) }
            case "repUnstartedEdit": DrillItemEditor(model: model, drill: unstarted, itemID: unstarted.items[0].id)
            case "repCredits", "repCreditsSheet", "repShop", "repShopWeekly", "repShopWelcome", "repShopReward", "repShopEmpty",
                 "repShopLaunch":
                Color(.systemGroupedBackground).ignoresSafeArea()
                    .sheet(isPresented: .constant(true)) { CreditsSheet(model: model) }
            case "repSayPlay", "repSayPlayOnce": RepetitionPlayerView(model: model)
            case "repHome", "repHomeEmpty", "repHomeNew", "repHomeStarted", "repHomeSoundProblem", "repHomeText", "repHomeUnstarted",
                 "repSayText", "repSayRefused", "repHomeCredits", "repSayCredits", "repSayCreditsShort",
                 "repHomeSaid", "repHomeSaidOnly", "repHomeUnplayed", "repSayOnCard", "repSayUnlimited", "repSayStyle", "repSayVoices", "repSayVoicesUser",
                 "repOwnHome", "repOwnHomeFirst", "repOwnHomeEmpty", "repOwnOffer", "repOwnOfferDown",
                 "repSummary", "repSummaryNone", "repHomeLastPlayed", "repNotes", "repNotesPhone",
                 "repSayStart", "repSaySimple", "repSayMore", "repSayWriteForMe", "repSayRecord", "repSayVideo", "repSayBand",
                 "repSayShared", "repSayLeft", "repSayBandAdd", "repSayLater", "repSayChanged", "repSayTime", "repSayNoEnd", "repSayTimeWheel", "repSayLengthWheel",
                 "repAISheet", "repAINotNow", "repSayReminder",
                 "repShopShort", "repShopWeeklyHome", "repShopLaunchOffer", "repSayCompress", "repSayCompressed", "repSayPicked", "repSaySlow", "repSayNoNet", "repSayBig", "repHomeSaidMarks",
                 "repSayServerNo", "repSayLinkOffline", "repSayNoText", "repSayCut", "repSayCamera", "repSayShareFailed",
                 "repSayWaiting", "repShopRefused", "repSayOnCardWaiting", "repMotion", "repMotionReduced",
                 "repSayKeyboard", "repSayKeyboardStyle", "repSayKeyboardShort", "repSayKeyboardNumbers", "repShopShortKeyboard",
                 "repShopShortKeyboardStyle":
                NavigationStack { HomeView(model: listening) }
            // A165 (D263): Spela in själv, a deck's screen as the sheet it is
            case "widgetPractice": WidgetPracticeStage()
            case "widgetExam": WidgetExamStage()
            // A184: the card in Inställningar with the yes off, and on (the sheet itself comes up over Start)
            // The app's own sheet and its own cover, as they are presented in the app; the sheet about third-party
            // AI comes up in its window above them (staged as the core's question, `AIDisclosureDesk.stageSheet`).
            case "repAIOverNew":
                Color(.systemGroupedBackground).ignoresSafeArea()
                    .sheet(isPresented: .constant(true)) { NewDrillView(model: model) { _ in } }
            case "repAIOverPlayer":
                Color(.systemGroupedBackground).ignoresSafeArea()
                    .fullScreenCover(isPresented: .constant(true)) { RepetitionPlayerView(model: model) }
            case "repAIPrivacy":
                NavigationStack { ConsentView(mode: .review(grantedAt: nil) {}) }
            case "repAISettings", "repAISettingsOn":
                // The card alone, as it stands once, first in Integritet och samtycke.
                ScrollView {
                    AIDisclosureSettingsCard(isGranted: name == "repAISettingsOn") { _ in }
                        .padding(16)
                }
                .background(LumenColor.background)
            // A171: the sheet after a photo, as the phone read the page (one line it was unsure of), and an empty page
            case "repNotesCheck", "repNotesNothing":
                Color(.systemGroupedBackground).ignoresSafeArea()
                    .sheet(isPresented: .constant(true)) {
                        CheckTextSheet(staged: name == "repNotesCheck" ? NoteScan.text(from: forAppStore ? appStorePage : PretendNoteReader.page) : .none,
                                       pages: name == "repNotesCheck" ? 1 : 0)
                    }
            case "repOwnDeck", "repOwnDeckNew", "repOwnRecording":
                if let decks = model.ownDecks, let shown = ownShown {
                    Color(.systemGroupedBackground).ignoresSafeArea()
                        .sheet(isPresented: .constant(true)) {
                            NavigationStack { OwnDeckView(decks: decks, deckID: shown) {} }
                        }
                }
            case "repMotionFold": // the player as the app shows it: a cover over Start
                NavigationStack { HomeView(model: listening) }.modifier(RepetitionOverlay(model: model))
            // A106 (Kelly Ke63): a text made as an exam before D354, played in the common player
            case "repText", "repTextMaking": NavigationStack { DrillView(model: model, drillID: reading.id) }
            case "repTextPlay", "repTextPaused", "repTextEnd", "repTextWaiting", "repTextOffline", "repTextLostOutput", "repTextNoSound": RepetitionPlayerView(model: model)
            case "repTextControls":
                ControlCheckView(hub: RemoteCommandHub(), sound: nil, waitSeconds: 3600, forText: true, onStart: {}, onLater: {})
            case "repSoundProblem": NavigationStack { DrillView(model: model, drillID: history.id) }
            case "repSoundProblemNone": NavigationStack { DrillView(model: model, drillID: chemistry.id) }
            case "repQuotaUsedUp", "repNewOffline", "repNewNoRoom": NewDrillView(model: model) { _ in }
            case "repNewFits": NewDrillView(model: model, onSaved: { _ in }, stagedFits: 5)
            case "repSchoolsOffline", "repSchoolsFailed": NavigationStack { SchoolExamsView(model: model) }
            case "repSchoolSearchNone", "repSchoolSearchFailed":
                SchoolPicker(model: model, title: String(localized: "Välj skola"), selected: nil, onSkip: nil, stagedQuery: "Kungsh", onPick: { _ in })
            case "repPublishFailed":
                PublishSheet(model: model, drill: drill, stagedProblem: demo("Det gick inte att publicera just nu. Försök igen om en stund.", "Couldn't publish right now. Try again in a moment."))
            case "repSoundMaking": NavigationStack { DrillView(model: model, drillID: chemistry.id) }
            case "repQuotaExam": NavigationStack { DrillView(model: model, drillID: history.id) }
            case "repExamOffline": NavigationStack { DrillView(model: model, drillID: drill.id) }
            case "repExamOfflineLine": NavigationStack { DrillView(model: model, drillID: drill.id, showsShare: true) } // punkt 73
            case "repFlashRow", "repFlashRowLeft": NavigationStack { DrillView(model: model, drillID: drill.id) }
            case "repHelpTryUsedUp": // the pushed stack showed an empty page in the pictures (43707813309)
                NavigationStack { HelpTryView(model: model) {} }
            case "repLength": NavigationStack { DrillView(model: model, drillID: drill.id) }
            case "repLengthEdit": DrillItemEditor(model: model, drill: drillWithLengths, itemID: drill.items[2].id)
            case "repNumbers": NavigationStack { DrillView(model: model, drillID: maths.id) }
            case "repNumbersEdit": DrillItemEditor(model: model, drill: maths, itemID: maths.items[1].id)
            case "repMaterial": NewDrillView(model: model) { _ in }
            // Kelly 1.1 nästa, punkt 21: the first start's Nytt prov (Senare, Fota sidor + Fler sätt).
            case "repMaterialFirst": NewDrillView(model: model, onLater: {}) { _ in }
            case "fsWelcome": WelcomeView {}
            case "fsReadMore": DataPrivacySheet()
            case "fsNewDrill": NewDrillView(model: model, onLater: {}) { _ in }
            case "gptSteps": ChatGPTImportView(model: model) { _ in }
            case "gptFound":
                if let found = ChatGPTImport.read(pastedAnswer) {
                    ChatGPTImportView(model: model, start: .found(found)) { _ in }
                }
            case "gptWrong": ChatGPTImportView(model: model, start: .wrong) { _ in }
            case "repMakeError":
                NewDrillView(model: model, onSaved: { _ in },
                             stagedProblem: DrillMakingError.server("URLError -1005").userMessage)
            case "repList": NavigationStack { DrillView(model: model, drillID: drill.id) }
            // The line about Dela in view, before the sound is ready and after (point 60).
            case "repShare": NavigationStack { DrillView(model: model, drillID: history.id, showsShare: true) }
            case "repShareReady": NavigationStack { DrillView(model: model, drillID: drill.id, showsShare: true) }
            case "repEdit": DrillItemEditor(model: model, drill: drill, itemID: drill.items[0].id)
            case "repHelp": HelpChatView(model: model)
            case "repHelpAnswer": HelpChatView(model: model, suggestion: "Hur fungerar trycken?", askNow: true, onOpen: { _ in })
            case "repHelpTry":
                // D313 (2026-12-12): the stack pushed around the help sheet's own stack showed only the system's
                // yellow triangle in the pictures (48973957625), in light and dark. The view in a stack of its own,
                // as `repHelpTryUsedUp`; in the app it is pushed inside the help sheet (title and back button).
                NavigationStack { HelpTryView(model: model) {} }
            case "repPublish": PublishSheet(model: model, drill: drill)
            case "repSchools", "repSchoolsEmpty": NavigationStack { SchoolExamsView(model: model) }
            case "repSchoolsCards": NavigationStack { SchoolExamsView(model: model, stagedScrolled: true) } // punkt 44
            case "repPublication": PublicationView(model: model, publication: DemoPublishing.results[0])
            case "repVoice":
                NavigationStack {
                    Form { DrillVoiceChoice(voice: .constant("A")) }
                        .navigationTitle("Stämmer det här?")
                        .navigationBarTitleDisplayMode(.inline)
                }
            case "repControls":
                ControlCheckView(hub: RemoteCommandHub(), sound: nil, waitSeconds: 3600, onStart: {}, onLater: {})
            case "repControlsDone", "repControlsMissing": ControlCheckView(staged: stagedCheck(allWork: name == "repControlsDone"))
            case "repPlayThink", "repPlayFirst", "repPlayAnswer", "repPaused", "repPausedLostOutput", "repWaiting", "repWaitingProblem":
                RepetitionPlayerView(model: model)
            case "moreModes": ModeSwitchSheet(model: listening, current: .standard, onPick: { _ in }, onSleep: {})
            default: Text(verbatim: String(localized: "Okänd skärm: \(name)"))
            }
        } else {
            Text(verbatim: String(localized: "Inget repetitionsläge"))
        }
    }
}
/// A83: Publicera prov's server in the screenshots (made-up schools and exams, no account, no network).
@MainActor
final class DemoPublishing: DrillPublishingService {
    static let school = DrillSchool(code: "10000001", name: "Kungsholmens gymnasium", locality: "Stockholm")
    static let results: [DrillPublicationView] = [
        DrillPublicationView(id: "p1", title: "Biologiprovet", subject: "Biologi", school: school,
                             exam_date: DrillPublishing.dayString(Date().addingTimeInterval(5 * 86_400)), items: 20,
                             display_name: "plugghajen",
                             // A87 point 5 (Kelly P1, K65): the preview Angela Fable's section shows.
                             preview: [.init(question: "Vad är fotosyntes?", short: "Växter gör socker av ljus, vatten och koldioxid."),
                                       .init(question: "Var sker fotosyntesen?", short: "I kloroplasterna i bladens celler."),
                                       .init(question: "Vad behövs för cellandning?", short: "Socker och syre."),
                                       .init(question: "Vad är en ekosystemtjänst?", short: "Något naturen gör som vi har nytta av.")],
                             first_audio_url: "https://example.com/demo/forsta-fragan.mp3"), // shown only, never played
        DrillPublicationView(id: "p2", title: "Andra världskriget", subject: "Historia", school: school,
                             exam_date: DrillPublishing.dayString(Date().addingTimeInterval(12 * 86_400)), items: 15,
                             display_name: nil),
        DrillPublicationView(id: "p3", title: "Ekvationer", subject: "Matematik", school: school,
                             exam_date: DrillPublishing.dayString(Date().addingTimeInterval(-40 * 86_400)), items: 12,
                             display_name: nil),
    ]
    let empty: Bool
    /// A104: every call fails with this (no network, the server down).
    let failure: DrillCloudError?
    /// A104: the school search finds nothing.
    let noSchools: Bool

    init(empty: Bool, failure: DrillCloudError? = nil, noSchools: Bool = false) {
        self.empty = empty
        self.failure = failure
        self.noSchools = noSchools
    }

    static func failure(for scene: String) -> DrillCloudError? {
        switch scene {
        case "repSchoolsOffline": .offline("screenshots")
        case "repSchoolsFailed", "repSchoolSearchFailed", "repPublishFailed":
            .refused(status: 503, code: "unavailable", message: "Ingen kontakt med EarMind just nu. Försök igen om en stund.")
        default: nil
        }
    }

    func schools(matching query: String) async throws(DrillCloudError) -> [DrillSchool] {
        if let failure { throw failure }
        return noSchools ? [] : [Self.school]
    }
    func publish(drillID: String, school: DrillSchool, subject: String, examDate: Date,
                 displayName: String?) async throws(DrillCloudError) -> DrillPublicationView {
        if let failure { throw failure }
        return Self.results[0]
    }
    func unpublish(drillID: String) async throws(DrillCloudError) {}
    func search(school: DrillSchool?, subject: String?, mySchool: DrillSchool?) async throws(DrillCloudError) -> [DrillPublicationView] {
        if let failure { throw failure }
        return empty ? [] : Self.results
    }
    func importPublication(id: String) async throws(DrillCloudError) -> DrillCloudView {
        throw .offline("screenshots")
    }
    func report(publicationID: String, reason: DrillReportReason) async throws(DrillCloudError) {}
    func played(drillID: String) async {}
}
/// A170: the widget's faces as the home screen shows them (iPhone 17 Pro sizes), in the app's light or dark look.
struct WidgetPracticeStage: View {
    private let quiz = PracticeWidgetSnapshot(what: .quiz, title: RepetitionDemo.drill.title, place: 3, total: 12,
                                              drillID: nil, updatedAt: Date())
    private let said = PracticeWidgetSnapshot(what: .said, title: "", place: nil, total: nil, drillID: nil, updatedAt: Date())

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack(spacing: 20) {
                    face(quiz, medium: false)
                    face(nil, medium: false)
                }
                face(quiz, medium: true)
                face(said, medium: true)
                HStack(spacing: 20) { // point 41: the smallest iPhone's small widget
                    face(quiz, medium: false, side: 148)
                    face(nil, medium: false, side: 148)
                }
            }
            .padding(.vertical, 40)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
    }

    private func face(_ snapshot: PracticeWidgetSnapshot?, medium: Bool, side: CGFloat = 170) -> some View {
        PracticeWidgetView(snapshot: snapshot, isMedium: medium)
            .padding(16)
            .frame(width: medium ? 364 : side, height: side)
            .background(LumenColor.background, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
    }
}

/// 1.1 nästa, point 65: the faces of the widget "Nästa prov": iPhone 17 Pro's sizes first, then the smallest iPhone's.
/// (Its button is the real one and starts a quiz when it is pressed, so the pictures only look at it.)
struct WidgetExamStage: View {
    private func exam(_ name: String, days: Int, ready: Int?) -> ExamWidgetSnapshot {
        ExamWidgetSnapshot(examName: name, examDate: Calendar.current.date(byAdding: .day, value: days, to: Date()),
                           streak: 12, doneToday: true, readyPct: ready, updatedAt: Date())
    }

    var body: some View {
        let short = exam(RepetitionDemo.drill.title, days: 5, ready: 68)
        let long = exam("Engelska: The Gold Rush", days: 14, ready: nil)
        ScrollView {
            VStack(spacing: 12) {
                HStack(spacing: 20) {
                    face(short, medium: false)
                    face(nil, medium: false)
                }
                face(short, medium: true)
                HStack(spacing: 20) {
                    face(long, medium: false, side: 148)
                    face(nil, medium: false, side: 148)
                }
                face(short, medium: true, side: 148)
            }
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
    }

    private func face(_ snapshot: ExamWidgetSnapshot?, medium: Bool, side: CGFloat = 170) -> some View {
        ExamWidgetView(snapshot: snapshot, isMedium: medium)
            .padding(16)
            .frame(width: medium ? (side == 148 ? 321 : 364) : side, height: side)
            .background(LumenColor.background, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
    }
}
#endif

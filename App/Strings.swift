//
//  Strings.swift
//  Lyklabord
//
//  All user-facing copy lives here (M2 app track). Icelandic-first — this is
//  an Icelandic product — with English where it reads more naturally
//  (technical terms, brand names). Hardcoded rather than a .strings catalog
//  for now: gathering everything in one enum keeps a future localization
//  pass a single-file diff instead of a scavenger hunt.
//
//  COPY RULE — iOS UI labels are ALWAYS verbatim English. iOS is not
//  localized to Icelandic, so every Icelandic user's Settings/Files app is
//  in English. When copy quotes a system menu or toggle, name it exactly as
//  iOS shows it: "Settings", "General", "Keyboard", "Keyboards",
//  "Add New Keyboard…", "Allow Full Access", "Files", etc. Keep the
//  surrounding prose Icelandic. The same applies to other un-localized
//  third-party apps we reference (e.g. SwiftKey). The keyboard's own name,
//  "Lyklaborð", is a brand name and stays as-is. (These strings render
//  through SwiftUI's `Text(String)` overload, which does NOT parse markdown
//  — do not use `**` for emphasis here; it shows as literal asterisks.)
//

import Foundation

enum Strings {

    /// Canonical outbound URLs. Not localized — these are addresses. Kept in
    /// one place so the About links, the privacy policy, and the export
    /// file's `$schema` pointer never drift apart.
    enum Links {
        static let website = "https://lyklabord.solberg.is"
        static let githubRepo = "https://github.com/jokull/LyklabordApp"
        static let privacyPolicy = "https://lyklabord.solberg.is/privacy"
        static let exportFormat = "https://github.com/jokull/LyklabordApp/blob/main/docs/EXPORT_FORMAT.md"
        static let bin = "https://bin.arnastofnun.is"
        /// Help/FAQ page on the site ("Hjálp og algengar spurningar").
        static let help = "https://lyklabord.solberg.is/hjalp"
        /// Deep anchor into the FAQ's SwiftKey-export walkthrough — the step
        /// users actually fail (getting the file out of Microsoft's cloud).
        static let helpSwiftKey = "https://lyklabord.solberg.is/hjalp#swiftkey"
    }

    enum Tab {
        static let onboarding = "Byrjun"
        static let dictionary = "Orðasafn"
        static let settings = "Stillingar"
    }

    enum Onboarding {
        static let title = "Lyklaborð"
        /// Hero tagline, matched verbatim to the landing page (lyklabord.solberg.is).
        static let tagline = "Íslenskt lyklaborð sem skilur íslensku."
        /// Accessibility label for the keycap hero image.
        static let heroAccessibilityLabel = "Þrívíður Ð-hnappur — merki Lyklaborðs"
        static let subtitle = "Íslenskt lyklaborð sem lærir á þig, kann fallbeygingu, bætir við broddstöfum, leyfir ensku og margt fleira. Gögnin eru þín og aðeins þín - Lyklaborð geymir aukaorðin þín bara í iCloud."

        static let setupHeading = "Svona virkjarðu lyklaborðið"

        // Numbered walkthrough. iOS is in ENGLISH on every Icelandic
        // iPhone (COPY RULE above) — the quoted labels must match Settings
        // exactly so the user can pattern-match row for row.
        static let step1 = "Opnaðu „Settings“ á símanum og veldu „General“."
        static let step2 = "Veldu „Keyboard“ og svo „Keyboards“ efst."
        static let step3 = "Ýttu á „Add New Keyboard…“ og veldu Lyklaborð í listanum."
        static let step4 = "Ýttu svo aftur á Lyklaborð í listanum og kveiktu á „Allow Full Access“."

        /// Shown WITH step 4, BEFORE iOS's own scary "Full Access" dialog —
        /// the honest preemption. Keep in sync with `FullAccess.noNetworkBody`.
        static let fullAccessPreempt = "iOS sýnir þá staðlaða viðvörun sem á við um öll lyklaborð frá þriðja aðila. Hún hljómar illa — en Lyklaborð inniheldur engan netkóða og getur ekki sent neitt frá sér. Það er hægt að sannreyna þetta á GitHub þar sem kóðinn er opinn öllum."
        static let step4Detail = "Valfrjálst. Lyklaborðið skrifar, leiðréttir sjálfkrafa og kemur með uppástungur. Fullur aðgangur kveikir aðeins á samstillingu orðabókarinnar þinnar við þitt eigið iCloud (iOS lokar á titring lyklaborðs án hans)."
        static let fullAccessMoreLink = "Meira um fullan aðgang og persónuvernd"
        static let openSettingsButton = "Opna Settings"
        /// The deep-link button lands directly on Lyklaborð's own page in
        /// Settings — one tap from the "Keyboards" row. Explain the shortcut
        /// so the numbered list (which starts from the Settings root) and the
        /// button don't look like they disagree.
        static let openSettingsShortcutNote = "Hnappurinn opnar stillingasíðu Lyklaborðs beint — þar ýtirðu á „Keyboards“ og kveikir á Lyklaborð."

        // Mock Settings rows (visual anchors under the steps — styled like
        // the real English Settings rows the user needs to find).
        static let mockKeyboardsRow = "Keyboards"
        static let mockAddKeyboardRow = "Add New Keyboard…"
        static let mockLyklabordRow = "Lyklaborð"
        static let mockFullAccessRow = "Allow Full Access"

        // Done-state: the keyboard is already enabled — collapse the
        // walkthrough, celebrate quietly, keep the steps reachable.
        static let enabledTitle = "Lyklaborðið er virkt"
        static let enabledBody = "Allt klárt — Lyklaborð er uppsett á þessum síma. Prófaðu það hér fyrir neðan."
        static let showStepsButton = "Sýna uppsetningarskrefin"

        static let tryHeading = "Prófaðu núna"
        static let tryBody = "Skiptu yfir í Lyklaborð með hnettinum (🌐) og skrifaðu hér:"
        static let tryPlaceholder = "Skrifaðu eitthvað…"
        static let tryDone = "Lokið"
    }

    enum Dictionary {
        static let navigationTitle = "Orðasafn"
        static let searchPrompt = "Leita að orði"

        static let learnedSectionTitle = "Lærð orð"
        static let userAddedSectionTitle = "Mín orð"

        static let addWordButton = "Bæta við orði"
        static let addWordTitle = "Bæta við orði"
        static let addWordPlaceholder = "Nýtt orð"
        static let addWordSave = "Vista"
        static let addWordCancel = "Hætta við"
        static let addWordInvalid = "Þetta er ekki gilt stakt orð — engin bil eða tákn, að minnsta kosti einn bókstafur."

        static let deleteButton = "Eyða"
        static let undoButton = "Afturkalla"
        static func deletedMessage(_ word: String) -> String { "„\(word)“ eytt" }

        static let containerUnavailableTitle = "Sameiginleg gagnageymsla ekki tiltæk"
        static let containerUnavailableBody = "Þetta kemur venjulega fyrir í hermi (Simulator) án réttra heimilda fyrir App Group. Á alvöru tæki virkar orðasafnið eðlilega — orð sem lyklaborðið lærir birtast hér."

        static let emptyStateTitle = "Orðasafnið er tómt"
        static let emptyStateHowItWorks = "Lyklaborðið lærir orð sem þú skrifar. Orð telst lært eftir að hafa verið samþykkt tvo mismunandi daga — eða strax ef þú ýtir á það í tillögustikunni (skýrt merki um að orðið sé rétt)."
        /// Shown in the empty state ONLY while the keyboard isn't enabled
        /// yet — the empty dictionary must never dead-end; point at Byrjun.
        static let emptyStateEnableFirst = "Fyrst þarf að virkja lyklaborðið sjálft — opnaðu flipann „Byrjun“ og fylgdu skrefunum þar."
        static let emptyStatePrivacy = "Þetta gerist eingöngu á tækinu þínu. Orðasafnið fer aldrei neitt nema í þitt eigið iCloud — það sem þú skrifar á lyklaborðið fer ekki útaf tækinu, nema orðasafnið þitt og það fer bara beint á iCloud reikninginn þinn."

        static let noSearchResults = "Ekkert orð fannst"
    }

    enum SwiftKeyImport {
        static let actionTitle = "Flytja inn úr SwiftKey"
        static let sheetTitle = "Flytja inn úr SwiftKey"
        // 2026 reality check: Microsoft retired standalone SwiftKey accounts
        // (and the old data.swiftkey.com "Download your data" portal) on
        // May 31, 2026. Learned words now back up into the USER'S OWN
        // OneDrive ("Account" → "Backup & Sync" in SwiftKey, then
        // onedrive.live.com → "Apps" → "SwiftKey"). The FAQ walkthrough
        // (`Links.helpSwiftKey`) carries the full step list; this explainer
        // stays short and links there.
        static let explainer = "Þú getur flutt orðasafnið þitt úr SwiftKey yfir í Lyklaborð. SwiftKey geymir lærðu orðin þín í OneDrive: kveiktu á „Backup & Sync“ undir „Account“ í SwiftKey, sæktu svo orðasafnsskrána úr möppunni „Apps“ → „SwiftKey“ á onedrive.com og veldu hana hér."
        static let explainerNote = "Innflutt orð verða strax gild lærð orð. Orð sem þú hefur áður eytt hér verða ekki flutt inn aftur — þín eyðing gildir."
        /// Link into the site FAQ's step-by-step SwiftKey walkthrough —
        /// getting the file out of Microsoft's cloud is the step users fail.
        static let helpLink = "Nákvæmar leiðbeiningar, skref fyrir skref"
        static let chooseFileButton = "Velja skrá"
        static let cancelButton = "Hætta við"

        static let resultTitle = "Innflutningi lokið"
        static func importedMessage(_ count: String) -> String { "\(count) orð flutt inn" }
        static func skippedInvalidMessage(_ count: String) -> String { "\(count) línum sleppt (ekki gild orð)" }
        static func skippedTombstonedMessage(_ count: String) -> String { "\(count) orðum sleppt (þú hafðir eytt þeim hér)" }
        static let resultOK = "Í lagi"

        static let errorTitle = "Innflutningur mistókst"
        static let errorUnreadable = "Ekki tókst að lesa skrána. Athugaðu að þetta sé „vocabulary.txt“ úr SwiftKey-útflutningnum (SwiftKey Keyboard/Dictionary/vocabulary.txt)."
        static let errorNoAccess = "Ekki fékkst aðgangur að skránni. Prófaðu að afrita hana fyrst í Files og velja hana þaðan."
    }

    enum Settings {
        static let navigationTitle = "Stillingar"

        static let spacebarSectionTitle = "Bilslá"
        static let spacebarSectionFooter = "Hvað gerist þegar þú ýtir á bilslána meðan þú skrifar orð."
        static let spacebarModeCompleteTitle = "Klára orð"
        static let spacebarModeCompleteDetail = "Bil klárar orðið sem er í vinnslu með tillögunni í miðjunni."
        static let spacebarModePredictionTitle = "Setja alltaf inn tillögu"
        static let spacebarModePredictionDetail = "Bil setur inn tillöguna í miðjunni, jafnvel þótt ekkert sé skrifað — heil setning með bilslánni."
        static let spacebarModeSpaceTitle = "Bara bil"
        static let spacebarModeSpaceDetail = "Bil er alltaf bara bil. Leiðréttingar eru eingöngu gerðar með því að ýta á tillögustikuna."

        static let hapticSectionTitle = "Titringur og hljóð"
        static let hapticToggleTitle = "Titringur við innslátt"
        static let audioToggleTitle = "Hljóð við innslátt"
        static let hapticSectionFooter = "Titringurinn nær líka til langrar snertingar og vals á broddstöfum. iOS krefst „Allow Full Access“ til að titringur virki. Hljóðið heyrist ekki þegar síminn er stilltur á hljóðlaust."

        static let aboutSectionTitle = "Um Lyklaborð"
        static let aboutOpenSourceTitle = "Opinn hugbúnaður"
        static let aboutOpenSourceDetail = "Kóðinn er opinn og öllum aðgengilegur — hægt er að skoða nákvæmlega hvað lyklaborðið gerir."
        static let aboutBinTitle = "Beygingarlýsing íslensks nútímamáls (BÍN)"
        static let aboutBinDetail = "Beygingargögn koma frá BÍN, © Stofnun Árna Magnússonar í íslenskum fræðum (bin.arnastofnun.is). Sjá ATTRIBUTION.md í grunnkóðanum fyrir nánari skilmála."
        static let aboutNoTelemetryTitle = "Engin fjarmæling"
        static let aboutNoTelemetryDetail = "Engin notkunargögn, engin greiningargögn, engin skilaboð til neins netþjóns. Lyklaborðsviðbótin sjálf inniheldur engan netkóða."

        // Tappable trust links (v1-blocker: "audit the repo" needs a link).
        static let aboutWebsiteTitle = "Vefsíða Lyklaborðs"
        static let aboutWebsiteDetail = "lyklabord.solberg.is — kynning á lyklaborðinu og eiginleikum þess."
        static let aboutGithubTitle = "Frumkóði á GitHub"
        static let aboutGithubDetail = "Sjáðu nákvæmlega hvað lyklaborðið gerir — allt smáforritið og lyklaborðið eru opinn hugbúnaður."
        static let aboutPrivacyTitle = "Persónuverndarstefna"
        static let aboutPrivacyDetail = "Hverju er safnað, hvað er geymt og samstillt — á mannamáli. Ekkert fer af tækinu þínu nema þín eigin dulkóðaða orðabók, í þitt eigið iCloud."

        static let syncSectionTitle = "iCloud samstilling"
        static let syncToggleTitle = "iCloud samstilling"
        static let syncSectionFooter = "Orðasafnið þitt og innsláttarvenjur samstillast dulkóðuð við þitt eigið iCloud — án reiknings eða netþjóns frá okkur. Dulkóðunarlykillinn er geymdur í iCloud-lyklakippunni þinni og gögnin eru ólæsileg öllum öðrum, líka okkur."
        static let syncStatusTitle = "Staða samstillingar"

        static let syncStatusNever = "Ekki samstillt ennþá"
        static let syncStatusSyncing = "Samstilli…"
        static let syncStatusDisabled = "Samstilling er óvirk"
        static let syncStatusNotActivated = "Verður virkt í næstu útgáfu — iCloud-tengingin er ekki enn virkjuð í þessari smíð."
        static let syncOutcomeUpToDate = "Allt uppfært"
        static let syncOutcomePushed = "Sent í iCloud"
        static let syncOutcomePulled = "Sótt úr iCloud"
        static let syncOutcomeMerged = "Sameinað við iCloud"
        static let syncErrorNoAccount = "Ekki skráð inn í iCloud — skráðu þig inn í Settings"
        static let syncErrorNetwork = "Ekkert netsamband — reynt verður aftur síðar"
        static let syncErrorQuota = "iCloud-geymslan þín er full"
        static let syncErrorConflict = "Árekstur við annað tæki — reynt verður aftur síðar"
        static let syncErrorKeyUnavailable = "Bíð eftir dulkóðunarlykli úr iCloud-lyklakippunni"
        static let syncErrorCannotDecrypt = "Gögnin í iCloud eru dulkóðuð með öðrum lykli — eyddu þeim hér fyrir neðan og samstilltu svo aftur"
        static let syncErrorNewerSchema = "Gögnin í iCloud koma frá nýrri útgáfu af Lyklaborði — uppfærðu appið"
        static let syncErrorGeneric = "Samstilling mistókst — reynt verður aftur síðar"

        static let syncDeleteButton = "Eyða gögnum úr iCloud"
        static let syncDeleteConfirmTitle = "Eyða gögnum úr iCloud?"
        static let syncDeleteConfirmMessage = "Dulkóðaða afritið af orðasafninu þínu verður fjarlægt úr iCloud. Orðasafnið á þessu tæki helst óbreytt."
        static let syncDeleteConfirmAction = "Eyða"
        static let syncDeleteCancel = "Hætta við"
        static let syncDeleteDone = "Gögnum eytt úr iCloud"
        static let syncDeleteFailed = "Ekki tókst að eyða gögnunum úr iCloud"

        // Data-lifecycle section (export + delete-all).
        static let dataSectionTitle = "Gögnin mín"
        static let dataSectionFooter = "Þú ræður alfarið yfir gögnunum þínum — taktu afrit hvenær sem er, eða eyddu öllu."
    }

    /// "Export my data" — the symmetric counterpart to the SwiftKey import.
    enum DataExport {
        static let button = "Flytja út gögnin mín"
        static let footer = "Vistaðu allt sem lyklaborðið hefur lært — lærð orð og tíðni þeirra, orðin sem þú bættir við og orðin sem þú hefur eytt — sem eina læsilega skrá sem þú getur geymt eða fært annað. Þetta er spegilmyndin af SwiftKey-innflutningnum: gögnin þín eru þín til að taka með þér."
        /// Human-readable note embedded in the exported JSON file itself.
        static let fileNote = "Þessi skrá er þín persónulega Lyklaborðsorðabók: lærð og handvirkt viðbætt orð, eyðingar, tíðni orðapara og innsláttartölfræði. Hún hefur aldrei farið af tækinu þínu nema þú hafir deilt henni rétt í þessu. Sjá $schema fyrir nákvæmt snið."
        static let preparing = "Undirbý útflutning…"
        static let failed = "Ekki tókst að búa til útflutningsskrána."
        /// Base filename (before the date suffix + .json). ASCII so it's a
        /// tidy filename on every filesystem/share target.
        static let filePrefix = "Lyklabord-ordasafn"
    }

    /// "Delete all data" — the nuclear escape hatch, behind double
    /// confirmation. Deliberately contrasts SwiftKey: total and instant.
    enum DeleteAll {
        static let button = "Eyða öllum gögnum"
        static let footer = "Þetta hreinsar alla persónulegu orðabókina þína á þessu tæki — hvert einasta lærða orð, tíðni allra orðapara, innsláttartölfræðina þína — og fjarlægir einnig afritið í iCloud. Eyðingin hér er algjör og tafarlaus. Ólíkt SwiftKey er enginn reikningur á netþjóni til að elta uppi og engin bið: gögnin eru farin um leið og þú staðfestir."

        // First confirmation.
        static let confirm1Title = "Eyða öllum gögnum?"
        static let confirm1Message = "Þetta fjarlægir hvert lært orð, innsláttartölfræðina þína og iCloud-afritið. Ekki er hægt að afturkalla þetta. Orð sem þú bættir við handvirkt og eyðingarnar þínar fara líka — orðabókin byrjar tóm."
        static let confirm1Action = "Halda áfram"

        // Second confirmation.
        static let confirm2Title = "Ertu alveg viss?"
        static let confirm2Message = "Ekki er hægt að afturkalla þetta. Öllu sem Lyklaborð hefur lært á þessu tæki og í iCloud verður eytt varanlega."
        static let confirm2Action = "Eyða öllu"

        static let cancel = "Hætta við"
        static let doneTitle = "Búið"
        static let done = "Öllum gögnum eytt. Orðabókin er tóm."
        static let remoteFailed = "Gögnunum þínum á þessu tæki var eytt, en ekki tókst að fjarlægja iCloud-afritið — athugaðu nettenginguna og reyndu aftur."
        static let ok = "Í lagi"
    }

    /// Lyklaborð+ — the annual subscription unlocking the PERSONAL layer
    /// (personal vocabulary + dictionary editor + SwiftKey import + iCloud
    /// sync + per-key typo learning). The base keyboard is free forever;
    /// this copy is deliberately honest about that (honor-box open-core).
    /// Price is never hardcoded — always `Product.displayPrice`.
    enum Plus {
        static let name = "Lyklaborð+"

        // Paywall sheet
        static let paywallTagline = "Persónulega lagið ofan á ókeypis lyklaborðið."
        static let paywallIntro = "Lyklaborðið sjálft er ókeypis og verður það áfram — full íslensk og ensk leiðrétting og orðauppástungur. Lyklaborð+ bætir við laginu sem er persónulegt fyrir þig."

        static let featureVocabTitle = "Persónulegt orðasafn"
        static let featureVocabDetail = "Lyklaborðið lærir orðin þín — nöfn, slangur, fagorð — og þú stýrir safninu í orðabókarritlinum, með innflutningi úr SwiftKey."
        static let featureTouchTitle = "Lærir ásláttinn þinn"
        static let featureTouchDetail = "Lyklaborðið lærir hvar fingurnir þínir lenda í raun og veru á lyklunum og verður nákvæmara fyrir þig með tímanum."
        static let featureSyncTitle = "iCloud samstilling"
        static let featureSyncDetail = "Orðasafnið þitt fylgir þér dulkóðað á milli tækja — í þínu eigin iCloud, án reiknings hjá okkur."

        static func subscribeButton(_ price: String) -> String {
            "Gerast áskrifandi — \(price) á ári"
        }
        static let subscribeButtonNoPrice = "Gerast áskrifandi"
        static let priceLoading = "Sæki verð úr App Store…"
        static let priceUnavailable = "Ekki tókst að sækja verð úr App Store — athugaðu netsamband og reyndu aftur."
        static let purchaseFailed = "Kaupin tókust ekki og ekkert var gjaldfært. Reyndu aftur."
        static let purchasePending = "Beðið eftir samþykki (til dæmis „Ask to Buy“). Áskriftin virkjast sjálfkrafa um leið og kaupin eru staðfest."
        static let restoreButton = "Endurheimta kaup"
        /// Offer-code redemption (Apple offer codes — the "coupon" path for
        /// press, friends, community giveaways). System sheet handles the rest.
        static let redeemButton = "Innleysa kóða"
        static let restoreFailed = "Ekki tókst að endurheimta kaup — athugaðu netsamband og reyndu aftur."
        static let restoreNothingFound = "Engin fyrri kaup fundust á þessum App Store reikningi."
        static let legalFooter = "Áskriftin endurnýjast sjálfkrafa árlega þar til henni er sagt upp — það er hægt hvenær sem er í App Store stillingunum þínum."
        static let termsLinkTitle = "Skilmálar (Apple Standard EULA)"
        static let privacyLinkTitle = "Persónuverndarstefna"
        static let closeButton = "Loka"
        static let thanksTitle = "Takk fyrir stuðninginn!"
        static let thanksBody = "Lyklaborð+ er virkt — persónulega orðasafnið þitt, innsláttarlærdómurinn og iCloud samstillingin eru í gangi."

        // Settings section
        static let settingsSectionTitle = "Áskrift"
        static let statusRowTitle = "Lyklaborð+"
        static let statusEntitled = "Virk áskrift"
        static func statusEntitledUntil(_ date: String) -> String {
            "Virk áskrift — endurnýjast \(date)"
        }
        static let statusNotEntitled = "Engin áskrift"
        static let statusUnknown = "Athuga stöðu…"
        static let statusDebugNote = "Þróunarsmíð (DEBUG): allir eiginleikar opnir án áskriftar."
        static let learnMoreButton = "Kynntu þér Lyklaborð+"
        static let manageButton = "Stjórna eða segja upp áskrift"
        static let settingsFooter = "Lyklaborð+ opnar persónulega lagið: orðasafnið þitt, innsláttarlærdóm og iCloud samstillingu. Grunnlyklaborðið er ókeypis og opinn hugbúnaður — áskriftin styður áframhaldandi þróun."

        // Locked-feature surfaces
        static let lockedDictionaryTitle = "Orðasafnið er hluti af Lyklaborð+"
        static let lockedDictionaryBody = "Lyklaborðið sjálft heldur áfram að virka ókeypis að fullu. Með Lyklaborð+ virkjast persónulega orðasafnið þitt — og allt sem lyklaborðið hefur þegar lært af innslættinum þínum er geymt og virkjast um leið og þú gerist áskrifandi."
        static let lockedSyncFooter = "iCloud samstilling orðasafnsins er hluti af Lyklaborð+."
    }

    /// Honest Full Access explainer, shown in onboarding and Settings.
    enum FullAccess {
        static let title = "Fullur aðgangur"

        static let worksWithoutTitle = "Innsláttur virkar að fullu án fulls aðgangs"
        static let worksWithoutBody = "Þú getur skrifað, notað sjálfvirka leiðréttingu og fengið orðauppástungur þótt slökkt sé á fullum aðgangi — ekkert við innsláttinn sjálfan þarfnast hans. Lyklaborðið er fullkomlega nothæft á þennan hátt."

        static let enablesTitle = "Hvað fullur aðgangur gerir"
        static let enablesBody = "Með því að veita fullan aðgang geta lyklaborðið og þetta smáforrit deilt sömu orðabók, þannig að orð sem þú lærir við innslátt birtast hér og samstillast við iCloud. Það gerir einnig kleift að kveikja á snertiviðbragði (titringi) við innslátt — iOS lokar á titringsvélina fyrir öll lyklaborð frá þriðja aðila þar til fullur aðgangur er veittur; þetta er takmörkun sem við ráðum ekki við, ekki val sem við tókum."

        static let noNetworkTitle = "Það tengist samt aldrei netinu"
        static let noNetworkBody = "Fullur aðgangur bætir engri nettengingu við lyklaborðið. Viðbótin inniheldur engan netkóða yfirhöfuð, hvort sem kveikt er á honum eða ekki — þú getur lesið frumkóðann og staðfest það."
        static let viewSourceLink = "Skoða frumkóðann á GitHub"

        static let passwordTitle = "Í lykilorðareitum muntu stuttlega sjá eigið lyklaborð Apple"
        static let passwordBody = "Þegar þú velur lykilorðareit eða annan öruggan reit, skiptir iOS yfir í kerfislyklaborðið og til baka af sjálfu sér. Þetta er öryggisregla í iOS sem á við um öll lyklaborð frá þriðja aðila — þetta er eðlilegt, ekki villa."

        static let uninstallTitle = "Ef þú eyðir smáforritinu"
        static let uninstallBody = "Að eyða Lyklaborði fjarlægir öll gögn þess af þessu tæki tafarlaust. Ef þú notar iCloud-samstillingu verður afrit af orðabókinni þinni eftir í þínu eigin iCloud þar til þú eyðir því — ef þú setur smáforritið upp aftur endurheimtist það. Til að hreinsa allt, þar með talið iCloud, notaðu „Eyða öllum gögnum“ áður en þú fjarlægir smáforritið."
    }

    #if DEVELOPER_RECORDING && DEBUG
    /// Recording UI is compiled exclusively into the Developer configuration.
    enum Developer {
        static let sectionTitle = "Þróunarhamur"
        static let sectionFooter = "Taktu upp villu á upptökusvæðinu og sendu hana ef þú vilt. Upptökustúdíó tekur aðeins upp á þessu svæði. Dagleg þróunarupptaka er sér stilling hér að ofan. Slökkt sjálfkrafa eftir 10 mínútur og um leið og þú ferð úr forritinu."
        static let recorderRow = "Upptökustúdíó"
        static let recorderRowDetail = "Taka upp innslátt á upptökusvæði til greiningar."

        static let padTitle = "Upptökusvæði"
        static let startButton = "Hefja upptöku"
        static let stopButton = "Stöðva"
        static let recordingActive = "Tek upp"
        static let recordingIdle = "Tilbúið að taka upp"
        static let startPromptTitle = "Hefja upptöku fyrst?"
        static let startPromptBody = "Til að skrifa á upptökusvæðið þarf að hefja upptöku. Textinn þinn er aðeins tekinn upp hér og aðeins sendur ef þú velur það sjálf/ur."
        static let cancelButton = "Hætta við"

        static let sessionsButton = "Upptökur"
        static let sessionsTitle = "Upptökur"
        /// VoiceOver label for the icon-only share button on a session row.
        static let shareButton = "Deila upptöku"
        static let emailButton = "Senda upptöku í tölvupósti"
        static let emailBody = "Hér er upptaka úr Lyklaborði. Viðhengin innihalda textann sem var skrifaður á upptökusvæðinu og greiningargögn lyklaborðsins."
        static let doneButton = "Lokið"
        static let sessionsEmptyTitle = "Engar upptökur"
        static let sessionsEmptyBody = "Hefðu upptöku og skrifaðu á svæðinu til að búa til upptöku."

        // iCloud Drive OTA sync state (per-session indicator).
        static let syncUploaded = "Í iCloud Drive"
        static let syncPending = "Afritar…"
        static let syncLocalOnly = "Aðeins í tæki"
        static let syncUnavailable = "iCloud ekki tiltækt"
        static let syncUnavailableNote = "iCloud Drive er ekki tiltækt — upptökur haldast aðeins í tækinu og er hægt að deila handvirkt."

        static let unavailableTitle = "App Group ekki tiltækt"
        static let unavailableBody = "Upptaka þarf sameiginlega App Group gagnageymslu. Þetta virkar á tæki með réttum heimildum."
    }
    #endif
}

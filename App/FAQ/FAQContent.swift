import Foundation

/// Una domanda frequente. `answer` accetta il Markdown semplice (grassetto, `codice`).
struct FAQItem: Identifiable {
    let id: String
    let symbol: String
    let question: String
    let answer: String
}

struct FAQSection: Identifiable {
    let id: String
    let title: String
    let items: [FAQItem]
}

enum FAQContent {
    static let sections: [FAQSection] = [
        FAQSection(id: "use", title: "Usare Lume", items: [
            FAQItem(
                id: "widget",
                symbol: "rectangle.grid.2x2",
                question: "Come aggiungo il widget di Lume?",
                answer: """
                1. Tieni premuto su uno spazio vuoto della schermata Home, finché le icone tremano.
                2. Su iOS 18 e successivi tocca **Modifica** in alto, poi **Aggiungi widget**. Su iOS 17 tocca **+** in alto a sinistra.
                3. Cerca **Lume**.
                4. Scegli la misura e tocca **Aggiungi widget**.

                Il widget mostra i social che hai scelto, nello stesso ordine della Home: un tocco e il social si apre direttamente in Lume. Quello grande ha anche «Incolla un link».

                Su iOS 17 il widget piccolo apre il primo social con qualsiasi tocco: per scegliere usa il medio o il grande. Da iOS 18 ogni icona apre il suo social.
                """
            ),
            FAQItem(
                id: "fullscreen",
                symbol: "arrow.up.to.line",
                question: "Come torno alla Home di Lume da un social?",
                answer: """
                I social si aprono a schermo intero, dal carosello della Home, dal widget o dalla notifica della schermata di blocco.

                Per tornare alla Home di Lume scorri verso l'alto dal bordo in basso dello schermo. Un secondo scorrimento chiude l'app, come sempre su iPhone.
                """
            ),
            FAQItem(
                id: "openLink",
                symbol: "link",
                question: "Cos'è «Incolla un link»?",
                answer: """
                Se qualcuno ti manda il link di un post, di un video o di un profilo, copialo e tocca «Incolla un link» (nel widget grande o sulla schermata di blocco). Lume lo apre nel social giusto, con i filtri attivi, invece che nell'app originale.

                Funziona con i link di Instagram, YouTube, X, Reddit, Facebook e Snapchat.
                """
            ),
        ]),
        FAQSection(id: "how", title: "Come funziona", items: [
            FAQItem(
                id: "filters",
                symbol: "sparkles",
                question: "Come fa Lume a nascondere Reels e Shorts?",
                answer: """
                Lume apre ogni social nella sua versione web, dentro un browser tutto suo. Prima che la pagina compaia, aggiunge piccole regole che nascondono Reels, Shorts, Esplora, post suggeriti e sponsorizzati, e fermano la navigazione verso quelle sezioni.

                Messaggi, profili, ricerca e post restano come sono. Resti collegato perché ogni social conserva i suoi cookie sul telefono, come in Safari.
                """
            ),
            FAQItem(
                id: "perPlatform",
                symbol: "square.grid.2x2",
                question: "Cosa sparisce e cosa resta, social per social?",
                answer: Platform.allCases
                    .map { "**\($0.title)**\nResta: \($0.keeps).\nSparisce: \($0.hides)." }
                    .joined(separator: "\n\n")
            ),
            FAQItem(
                id: "nextReel",
                symbol: "hand.tap",
                question: "Posso guardare un reel che mi mandano in chat?",
                answer: """
                Sì. Un tocco sullo schermo genera un clic, uno scorrimento no: Lume lascia aprire un reel solo se ci hai appena toccato sopra, per esempio in chat.

                Se l'indirizzo passa a un altro reel senza un tocco, vuol dire che stai scorrendo: Lume ti riporta all'ultima pagina normale. Uno Short di YouTube si apre nel player classico.
                """
            ),
        ]),
        FAQSection(id: "block", title: "Blocco e routine", items: [
            FAQItem(
                id: "shield",
                symbol: "lock.shield",
                question: "Come funziona il blocco delle app originali?",
                answer: """
                Lume usa Screen Time: al posto delle app che scegli compare una schermata dai toni caldi che ti ricorda che lo stesso social ti aspetta in Lume. Il sistema passa a Lume le app scelte come codici anonimi, quindi Lume non sa nemmeno quali sono.

                Tocca «Vai su Lume» sulla schermata di blocco: arriva una notifica, la tocchi e il social si apre in Lume. Serve questo passaggio perché le estensioni di Screen Time non possono aprire un'app direttamente, ed è per questo che Lume chiede il permesso alle notifiche.
                """
            ),
            FAQItem(
                id: "pairing",
                symbol: "link.badge.plus",
                question: "A cosa serve «Collega le tue app»?",
                answer: """
                Screen Time passa a Lume le app scelte come codici anonimi: Lume non sa che quel codice è Instagram. Collegando ogni app al suo social glielo dici tu: così la schermata di blocco nomina il social giusto e la notifica lo apre direttamente.

                Puoi cambiare i collegamenti quando vuoi dalla scheda **Blocco**.
                """
            ),
            FAQItem(
                id: "postMode",
                symbol: "square.and.arrow.up",
                question: "Cos'è la Modalità post?",
                answer: """
                Dal web non sempre si possono pubblicare video o storie. La Modalità post sblocca le app originali per 10 minuti, poi il blocco torna da solo, anche con Lume chiusa.

                Dietro le quinte: Screen Time accetta solo intervalli di almeno 15 minuti. Lume ne controlla uno da 16 e usa l'avviso «sta per finire» per rimettere il blocco dopo 10 minuti esatti. Lo fa una piccola estensione che il sistema sveglia quando serve.
                """
            ),
            FAQItem(
                id: "night",
                symbol: "moon.stars",
                question: "Cosa sono la Modalità notte e le routine?",
                answer: """
                Una routine è una fascia oraria in cui Lume chiude i social con una schermata calma. La Notte, dalle 23 alle 7, è già pronta.

                Nella scheda **Benessere**, alla voce Routine, puoi accenderla, spegnerla, cambiarne gli orari e i giorni, o creare altre routine (per esempio durante lo studio o il lavoro).
                """
            ),
        ]),
        FAQSection(id: "social", title: "Social e account", items: [
            FAQItem(
                id: "accounts",
                symbol: "person.2",
                question: "Posso usare più account sullo stesso social?",
                answer: """
                Sì, fino a 10 per social. Ognuno ha uno spazio tutto suo con cookie separati, come se fosse un browser diverso: resti collegato a tutti e scegli quale si apre dal foglio **I tuoi account**, senza rifare il login. Tutto resta sul telefono.
                """
            ),
            FAQItem(
                id: "audio",
                symbol: "headphones",
                question: "YouTube continua a suonare in background?",
                answer: """
                Sì: l'audio continua quando blocchi lo schermo o passi a un'altra app, comodo per musica e podcast. Se preferisci che si fermi, puoi spegnere l'opzione nella scheda **Tu**, alla voce YouTube.
                """
            ),
            FAQItem(
                id: "snapchat",
                symbol: "flask",
                question: "Perché Snapchat è «sperimentale»?",
                answer: """
                Snapchat per web è pensato per i computer. Lume si presenta come Safari per Mac per farlo partire, ma su iPhone alcune parti possono non funzionare bene. Se ti serve qualcosa che manca, usa la Modalità post per aprire l'app vera per qualche minuto.
                """
            ),
            FAQItem(
                id: "publish",
                symbol: "photo.on.rectangle",
                question: "Posso pubblicare foto, video e storie?",
                answer: """
                Dal web Instagram carica le foto, ma non sempre video o storie. Per quelli c'è la Modalità post, che riapre l'app vera per 10 minuti.
                """
            ),
            FAQItem(
                id: "notifications",
                symbol: "bell.badge",
                question: "Ricevo le notifiche dei messaggi?",
                answer: """
                Non da Lume. Una pagina web chiusa non riceve nulla, e per le notifiche servirebbe un server che legge i tuoi messaggi: Lume non ce l'ha, apposta.

                Puoi lasciare attive le notifiche delle app originali, ma con il blocco attivo iOS potrebbe non mostrarle: provalo sul tuo telefono prima di contarci.
                """
            ),
            FAQItem(
                id: "google",
                symbol: "person.crop.circle.badge.exclamationmark",
                question: "Il login con Google su YouTube non funziona",
                answer: """
                Google a volte rifiuta l'accesso dai browser integrati nelle app. YouTube funziona lo stesso anche senza login: puoi cercare e guardare video normalmente.
                """
            ),
            FAQItem(
                id: "risk",
                symbol: "checkmark.shield",
                question: "I social possono accorgersene?",
                answer: """
                Vedono accessi dal sito mobile, come da Safari. Lume si limita a nascondere elementi della pagina e non compie mai azioni sul tuo account, quindi il rischio è basso.
                """
            ),
        ]),
        FAQSection(id: "privacy", title: "Privacy", items: [
            FAQItem(
                id: "data",
                symbol: "hand.raised",
                question: "Lume raccoglie i miei dati?",
                answer: """
                No. Non esiste un account Lume, non c'è un server e non c'è nessun tracciamento. Il login avviene direttamente sul sito del social, come in Safari.

                Le statistiche, come il tempo passato su ogni social e i contenuti bloccati, sono calcolate e salvate solo sul telefono. Il codice è open source: chiunque può controllare che sia davvero così.
                """
            ),
        ]),
        FAQSection(id: "fix", title: "Se qualcosa non va", items: [
            FAQItem(
                id: "reappeared",
                symbol: "wrench.and.screwdriver",
                question: "Qualcosa che doveva sparire è ricomparso",
                answer: """
                I social cambiano spesso la loro interfaccia, e ogni tanto una regola smette di funzionare. Per aggiustarla serve un Mac:

                1. In Safari sul Mac: Impostazioni → Avanzate → *Mostra funzionalità per sviluppatori web*.
                2. Con l'iPhone collegato e Lume aperta: Safari → **Sviluppo → il tuo iPhone → Lume**.
                3. Ispeziona l'elemento che non dovrebbe esserci e aggiorna il selettore nel file del social in `Scripts/` (per esempio `Scripts/instagram.js`). Nella console, i messaggi `[Lume]` dicono cosa è stato bloccato.

                Regola d'oro: aggancia i selettori ai link o ai nomi dei componenti, mai alle classi CSS, che cambiano a ogni versione.
                """
            ),
        ]),
    ]
}

# Lume

I tuoi social, senza il loop. Lume apre Instagram, YouTube, X, Reddit, Facebook e Snapchat
in un browser suo e toglie i video a scorrimento infinito: messaggi, profili, ricerca e post
restano; Reels, Shorts, "Per te", Esplora, suggeriti e sponsorizzati spariscono.

**Open source, senza account e senza server.** Lume non ha un login suo, non manda dati a
nessuno e non traccia niente: statistiche, routine e preferenze restano sul telefono.

| Social | Resta | Sparisce |
|---|---|---|
| Instagram | messaggi, storie, profili, ricerca, pubblicazione | Reels, Esplora, suggeriti, sponsorizzati, live, shopping |
| YouTube | ricerca, iscrizioni, video normali, audio in background | Shorts, consigli in Home (opzionale), pubblicità |
| X | Seguiti, messaggi, profili, ricerca | "Per te", tendenze, chi seguire, sponsorizzati, Grok |
| Reddit | le tue community, post, messaggi | r/popular, r/all, consigliati, promossi |
| Facebook | gruppi, profili, eventi | Reels, Watch, sponsorizzati |
| Snapchat *(sperimentale)* | chat web | Spotlight, Discover |

## Funzioni
- **Come l'app vera, senza il loop.** Ogni social si apre a schermo intero: niente barre di Lume, solo una
  pillola in alto con il tempo della sessione. Scorri dal bordo in basso per tornare alla Home di Lume.
- **Reel senza il loop.** Nel feed i reel restano ma non partono da soli (sembrano foto: un tocco e partono come
  video normali); un reel che ti mandano si apre come post normale, senza un "successivo" da scorrere.
- **Blocco delle app originali** con Screen Time: aprendo Instagram compare "Instagram ti aspetta in Lume";
  con "Vai su Lume" una notifica ti porta dritto lì. **Collega le tue app** dice a Lume quale social aprire.
- **Modalità post**: 10 minuti per pubblicare dall'app vera, con conto alla rovescia nella Dynamic Island.
- **Widget** per la schermata Home con i tuoi social, e **Incolla un link** per i link che ti mandano.
- **Routine e Modalità notte**: fasce orarie in cui Lume mostra una schermata calma al posto dei social,
  con "ancora 5 minuti" da tenere premuto.
- **Home** con la "luce di oggi" e i tuoi social; **Benessere** con gli ultimi 7 giorni, i contenuti tolti di mezzo e le routine.
- **Più account per social** (fino a 10), ognuno con cookie suoi.
- **Onboarding**, domande frequenti, avvisi gentili quando qualcosa viene bloccato, vibrazioni leggere,
  tema chiaro/scuro automatico.

## Installazione sul tuo iPhone

Serve un Mac con Xcode 26 o successivo (lo chiede Apple per caricare sull'App Store) e un iPhone con iOS 17 o successivo.

1. **La tua firma.** Copia `Config/Local.example.xcconfig` in `Config/Local.xcconfig` (è escluso da git)
   e metti i tuoi valori:
   - `APP_BUNDLE_ID`: un identificativo tuo, per esempio `com.tuonome.lume`
   - `DEVELOPMENT_TEAM`: il tuo Team ID (developer.apple.com → Account → Membership details)
2. **Genera il progetto** dal Terminale, dentro questa cartella:
   ```sh
   brew install xcodegen
   xcodegen generate
   open Lume.xcodeproj
   ```
3. **Collega l'iPhone**, sceglilo come destinazione in alto in Xcode e premi ▶︎ (Cmd+R).
   La prima volta l'iPhone chiede di attivare la *Modalità sviluppatore*
   (Impostazioni → Privacy e sicurezza → Modalità sviluppatore).
4. Al primo avvio Lume ti guida: scegli i social, la Modalità notte, il blocco delle app originali.

Con il Developer Program a pagamento l'app installata dura un anno, non 7 giorni.

### Se la firma dà errore
- *"Family Controls"*: per i target `Lume`, `LumeShieldConfig`, `LumeShieldAction` e `LumeMonitor`
  apri **Signing & Capabilities** e controlla che compaiano **Family Controls** e **App Groups**
  (`group.<il tuo bundle id>`). Se mancano, aggiungile con **+ Capability**. In sviluppo non serve chiedere
  niente ad Apple; l'autorizzazione speciale serve solo per pubblicare sull'App Store o su TestFlight.
- *Bundle ID già usato*: scegline un altro in `Config/Local.xcconfig` e rigenera con `xcodegen generate`.

## Come funziona

| Strato | Dove | Cosa fa |
|---|---|---|
| 1. Contenitore | `App/Web/` | Una `WKWebView` per social e account, con cookie persistenti e user agent da Safari mobile (da computer per Snapchat) |
| 2. Filtro visivo | `Scripts/*.js` | CSS + `MutationObserver` iniettati a inizio pagina: nascondono schede, post suggeriti e sponsorizzati |
| 3. Blocco navigazione | `Scripts/common.js`, `App/Rules.swift` | Intercetta `history.pushState` e i caricamenti veri. Reel singolo → post normale (`/reel/ID` → `/p/ID`); scorrere al successivo: no. `/shorts/ID` → `/watch?v=ID` |
| 4. Ponte con l'app | `Lume.post()` in `common.js`, `App/Web/WebModel.swift` | Gli script avvisano l'app di ogni blocco: avviso a schermo, vibrazione, statistiche |
| 5. Blocco app originali | `Shared/Shield.swift`, `Extensions/` | Screen Time: scudo sulle app scelte, schermata personalizzata, Modalità post di 10 minuti, Live Activity |
| 6. Benessere | `App/Routines/`, `App/Usage/`, `App/Home/` | Routine con schermata calma, tempo per social e contenuti bloccati, tutto in locale |

### Reel senza il loop
- **Nel feed** i reel restano, ma non partono da soli: `Lume.calmVideos` ferma la riproduzione automatica e
  mostra un ▶︎; un tocco li fa partire come video normali. Il feed resta pieno e si carica più in fretta
  (prima i post con reel venivano nascosti e Instagram continuava a caricarne altri).
- **Un reel che ti mandano** si apre come post normale (`/reel/ID` → `/p/ID`): lo guardi, ma non c'è un
  "successivo". Se Instagram rimanda indietro al reel, Lume lo lascia passare una volta, senza giri in tondo.
- **Il trucco del tocco**: un tocco genera un evento `click`, uno scorrimento no. Se l'indirizzo passa a un altro
  reel senza tocco, stai scorrendo: Lume ti riporta all'ultima pagina normale. Vale anche per Facebook.
- **Leggerezza**: gli script lavorano a gruppi (al massimo ogni 200 ms) e leggono ogni post poche volte
  (`Lume.each`), invece di rileggere tutto il feed a ogni modifica della pagina.

### La Modalità post
Screen Time accetta solo intervalli di almeno 15 minuti. Lume ne monitora uno da 16
e usa l'avviso "sta per finire" per riattivare lo scudo dopo 10 minuti esatti.
Lo fa l'estensione `LumeMonitor`, che il sistema sveglia anche con Lume chiusa.

## Test

```sh
node Tests/JS/rules.test.js     # regole di navigazione e filtri degli script
sh Tests/swift-tests.sh         # regole Swift, routine, statistiche (compilati per il Mac)
```

## Quando qualcosa ricompare

Instagram, YouTube e gli altri cambiano spesso l'interfaccia. Per aggiustare:

1. Sul Mac: Safari → Impostazioni → Avanzate → *Mostra funzionalità per sviluppatori web*.
2. Con l'iPhone collegato e Lume aperta: Safari → **Sviluppo → [il tuo iPhone] → Lume**.
3. Ispeziona l'elemento che non dovrebbe esserci e aggiorna il selettore in `Scripts/<social>.js`.
   Nella console i messaggi `[Lume]` dicono cosa è stato bloccato. Aggiungi un test in `Tests/JS/`.

Regola d'oro: aggancia i selettori ai **link** (`a[href^="/reels/"]`), agli attributi stabili
(`data-testid`, `aria-label`) o ai nomi dei componenti (`ytm-…`), mai alle classi CSS generate.

## Verso Android
Gli script in `Scripts/` non dipendono da iOS: parlano con l'app solo tramite `Lume.post(msg)`,
che su iOS usa `window.webkit.messageHandlers.lume` e su Android userà
`window.LumeAndroid.postMessage(json)` (un oggetto esposto con `addJavascriptInterface`).
Un'app Android con una `WebView` può quindi riusarli così come sono, insieme ai test.
Il blocco delle app originali invece andrà rifatto con gli strumenti di Android.

## Limiti noti
- **Pubblicare**: Instagram dal web carica foto ma non sempre video o storie. Per quello
  c'è la Modalità post, che riapre l'app vera per 10 minuti.
- **Notifiche dei messaggi**: una web view chiusa non riceve nulla e Lume non ha un server, apposta.
  Puoi lasciare attive le notifiche dell'app originale, ma con lo scudo attivo iOS potrebbe non mostrarle.
- **Login Google su YouTube**: Google a volte rifiuta l'accesso dai browser integrati nelle app.
  YouTube funziona comunque anche senza login.
- **Snapchat** per web è pensato per i computer: sul telefono può rifiutare l'accesso.
  In quel caso Lume lo dice invece di mostrare una pagina rotta.
- **"Apri Lume" sulla schermata di blocco** invia una notifica da toccare: le estensioni
  di Screen Time non possono aprire app direttamente. Serve il permesso alle notifiche.
- I siti vedono accessi dal sito mobile, come da Safari: nascondere elementi è a basso rischio.
  Non aggiungere automazioni che compiano azioni sugli account.

## Struttura
```
project.yml                      configurazione XcodeGen (5 target)
Config/                          firma: Signing.xcconfig + il tuo Local.xcconfig (escluso da git)
App/                             app SwiftUI
  Design/                        colori, caratteri, componenti, avvisi, vibrazioni
  Navigation/                    barra (Home · Benessere · Blocco · Tu), social a schermo intero, link lume://
  Home/  Wellbeing/  Stats/      Home, Benessere (statistiche + routine)
  Shield/  Settings/             Blocco (Screen Time, app collegate), Tu (impostazioni)
  Web/  Accounts/                web view a schermo intero, ponte con gli script, più account
  Routines/  Usage/              routine e statistiche
  Onboarding/  FAQ/              primo avvio e domande frequenti
  LiveActivity/                  avvio e chiusura del conto alla rovescia
Scripts/                         common.js + regole per ogni social
Shared/                          scudo Screen Time (app + LumeMonitor)
Extensions/ShieldConfiguration   aspetto della schermata di blocco
Extensions/ShieldAction          pulsanti della schermata di blocco
Extensions/Monitor               rimette lo scudo a fine Modalità post
Extensions/LiveActivity          widget: lanciatore dei social + conto alla rovescia nella Dynamic Island
Tests/                           test degli script (node) e della logica Swift (swiftc)
docs/                            informativa privacy e materiali per l'App Store
```

## Licenza
Copyright © 2026 Alessandro Lo Verso.

Lume è software libero: puoi usarlo, studiarlo, modificarlo e ridistribuirlo secondo la
[GNU General Public License v3.0](LICENSE). Chi distribuisce una versione modificata deve
pubblicarne il codice con la stessa licenza: Lume e le sue copie restano aperte.

## Marchi
Lume non è affiliata a Meta, Google, X, Reddit o Snap. Instagram, YouTube, X, Reddit, Facebook e
Snapchat sono marchi dei rispettivi proprietari; Lume ne apre i siti pubblici e non usa i loro loghi.

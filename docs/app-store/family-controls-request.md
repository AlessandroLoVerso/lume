# Richiesta del permesso Family Controls (distribuzione)

Verificato il 2026-10-21 sulla documentazione Apple (link in fondo). Le parti **[NON VERIFICATO]**
sono quelle che non ho potuto controllare, di solito perché la pagina richiede l'accesso all'account.

## Perché serve

Lume usa `com.apple.developer.family-controls` in **quattro** target. In sviluppo funziona già
(basta la capability in Xcode); per **TestFlight e App Store** serve che Apple assegni il permesso al tuo
account. Senza, l'archivio per la distribuzione non si firma con Family Controls.

| Target | Bundle ID | Family Controls | Serve la richiesta? |
|---|---|---|---|
| Lume (app) | `$(APP_BUNDLE_ID)` | sì | **sì** |
| LumeShieldConfig | `$(APP_BUNDLE_ID).shieldconfig` | sì | **sì** |
| LumeShieldAction | `$(APP_BUNDLE_ID).shieldaction` | sì | **sì** |
| LumeMonitor | `$(APP_BUNDLE_ID).monitor` | sì | **sì** |
| LumeLiveActivity | `$(APP_BUNDLE_ID).liveactivity` | no (solo App Group) | no |

Apple, testuale: *"If your app includes a Screen Time API app extension such as Device Activity Monitor,
Device Activity Report, Shield Action, or Shield Configuration, submit the same request for the
extension."* → **quattro richieste**, una per bundle ID.

## Chi può farla

**Solo l'Account Holder** del team (*"Required role: Account Holder"*; *"your Apple Developer Account
Holder must request permission"*). Se sei iscritto come persona singola, l'Account Holder sei tu.

## Prima di iniziare

1. Developer Program attivo (a pagamento).
2. Bundle ID definitivo scelto in `Config/Local.xcconfig` (`APP_BUNDLE_ID`). Dopo il primo caricamento
   del build il bundle ID non si può più cambiare in App Store Connect.
3. Gli **App ID espliciti** dei quattro target devono esistere in *Certificates, Identifiers & Profiles*.
   Il modo più semplice: in Xcode, con firma automatica, fai una build sul tuo iPhone di tutti i target —
   Xcode registra gli identificativi da solo. In alternativa li crei a mano in
   [Identifiers](https://developer.apple.com/account/resources/identifiers/list).
4. Tieni pronto il testo della sezione "Testo da incollare" qui sotto.

## Passi (strada 1: scheda "Capability Requests" — consigliata)

Per **ognuno** dei quattro App ID:

1. Vai su [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources/) →
   **Identifiers** nella barra laterale.
2. Clicca il nome dell'identificativo (es. `com.tuonome.lume`).
3. Apri la scheda **Capability Requests**.
4. Trova **Family Controls** e premi **Request**.
5. Compila e invia il modulo. **[NON VERIFICATO]** i campi esatti del modulo: la pagina richiede l'accesso.
   Di solito chiede una descrizione dell'app e dell'uso delle API Screen Time: usa il testo qui sotto.
6. Ripeti per `.shieldconfig`, `.shieldaction`, `.monitor`.

## Passi (strada 2: modulo diretto)

Apple indica anche il modulo **"Family Controls distribution"** a questo indirizzo:
<https://developer.apple.com/contact/request/family-controls-distribution>
(richiede l'accesso con l'Apple Account dell'Account Holder). Va inviato per l'app e, con la stessa
richiesta, per ogni estensione. **[NON VERIFICATO]** se il modulo permetta di elencare più bundle ID
in un unico invio: nel dubbio, invia una richiesta per ogni bundle ID o usa la strada 1.

## Controllare lo stato

1. Certificates, Identifiers & Profiles → **Identifiers** → l'App ID → **Capability Requests**.
2. Premi **Status** accanto a Family Controls.
3. Quando è approvata, la capability risulta **Assigned**.
4. Premi il pulsante info accanto alla capability e controlla che **Provisioning Support** elenchi
   le distribuzioni che ti servono (App Store e, se vuoi, Ad Hoc). Apple dice che questo permesso
   supporta profili di sviluppo, Ad Hoc e App Store.

## Esito e tempi

- Apple *"reviews your app, and if it's approved, adds the entitlement to your developer account using
  managed capabilities"*.
- **Tempi: Apple non pubblica una durata.** [NON VERIFICATO, solo esperienze di altri sviluppatori sui
  forum Apple, febbraio–aprile 2026] attese di oltre due settimane; in un caso l'app è stata approvata
  prima delle estensioni, che sono rimaste in attesa più a lungo. La risposta di un ingegnere Apple (DTS)
  in quel thread: aprire una richiesta di supporto tecnico indicando **Team ID e bundle ID**.
- Consiglio pratico: invia le quattro richieste lo stesso giorno, appena gli App ID esistono, e nel
  frattempo prepara scheda, screenshot e informativa.

## Testo da incollare

Il modulo è di Apple, quindi in inglese; la versione italiana è per te.

### English (da incollare)

```text
Lume is an open-source (GPL-3.0) digital-wellbeing app for individuals, iOS 17+. It opens the mobile websites of the user's own social networks (Instagram, YouTube, X, Reddit, Facebook, Snapchat) in a filtered WKWebView that hides short-video feeds, recommended feeds and sponsored posts, while keeping messages, profiles, search and posting.

We use the Screen Time APIs only for self-management by the device owner, with AuthorizationCenter.requestAuthorization(for: .individual):
- FamilyActivityPicker: the user chooses which original social apps to shield. Selections stay as opaque tokens on the device.
- ManagedSettings (main app): applies the shield to the selected apps.
- Shield Configuration extension: shows a custom block screen ("Open <network> in Lume").
- Shield Action extension: when the user taps the button, it posts a local notification that opens the same network inside Lume.
- Device Activity Monitor extension: "Post Mode" removes the shield for 10 minutes so the user can publish from the original app, then re-applies it automatically, even if Lume is not running.

There is no parental or child-account use. Lume has no account, no server, no analytics and no third-party SDKs; no Screen Time data or any other user data leaves the device. The user can revoke authorization at any time in Settings > Screen Time.

Bundle IDs: <APP_BUNDLE_ID> (app), <APP_BUNDLE_ID>.shieldconfig (Shield Configuration), <APP_BUNDLE_ID>.shieldaction (Shield Action), <APP_BUNDLE_ID>.monitor (Device Activity Monitor).
Source code: <GITHUB REPO URL>
```

### Italiano (per riferimento)

```text
Lume è un'app open source (GPL-3.0) per il benessere digitale, per uso personale, iOS 17+. Apre i siti web mobili dei social dell'utente (Instagram, YouTube, X, Reddit, Facebook, Snapchat) in una WKWebView filtrata che nasconde i video brevi a scorrimento, i feed consigliati e i post sponsorizzati, lasciando messaggi, profili, ricerca e pubblicazione.

Usiamo le API di Screen Time solo per l'autogestione del proprietario del dispositivo, con AuthorizationCenter.requestAuthorization(for: .individual):
- FamilyActivityPicker: l'utente sceglie quali app originali bloccare. Le scelte restano token opachi sul dispositivo.
- ManagedSettings (app principale): applica lo scudo alle app scelte.
- Estensione Shield Configuration: mostra una schermata di blocco personalizzata ("<social> ti aspetta in Lume", con i pulsanti "Vai su Lume" e "Incolla un link").
- Estensione Shield Action: al tocco del pulsante invia una notifica locale che apre lo stesso social in Lume.
- Estensione Device Activity Monitor: la "Modalità post" toglie lo scudo per 10 minuti per pubblicare dall'app originale e poi lo rimette da sola, anche con Lume chiusa.

Nessun uso parentale o per account di minori. Lume non ha account, server, strumenti di analisi o SDK di terze parti; nessun dato di Screen Time o altro dato dell'utente lascia il dispositivo. L'utente può revocare l'autorizzazione in qualsiasi momento da Impostazioni > Screen Time.
```

## Dopo l'approvazione

1. **Xcode, firma automatica** (già impostata in `project.yml`: `CODE_SIGN_STYLE: Automatic`).
   Apple: *"If your Xcode project already includes the Family Controls capability for development and
   you use automatic signing, Xcode automatically updates your app to use this capability for
   distribution."* Non serve cambiare gli `.entitlements` (hanno già `com.apple.developer.family-controls = true`).
2. Se Xcode usa ancora un profilo vecchio: Xcode → Settings → Accounts → il tuo team → *Download Manual
   Profiles*, oppure togli e rimetti la spunta "Automatically manage signing" sul target. **[NON
   VERIFICATO]** che serva: è il rimedio abituale, non un passo della documentazione.
3. In Xcode scegli la destinazione **Any iOS Device (arm64)** → **Product → Archive**.
4. Nell'Organizer: **Distribute App → App Store Connect → Upload**. Ricorda: dal 28 aprile 2026 i
   caricamenti devono essere fatti con **Xcode 26 o successivo, SDK iOS 26** (sul tuo Mac c'è Xcode 26.3).
5. Prima di caricare, la scheda dell'app deve esistere in App Store Connect con lo stesso bundle ID
   (vedi `checklist.md`).

## Fonti
- [Requesting the Family Controls entitlement — Apple Developer Documentation](https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement)
- [Capability Requests — Account Help (ruolo richiesto: Account Holder; passi e stato)](https://developer.apple.com/help/account/capabilities/capability-requests/)
- [Provisioning with managed capabilities — Account Help](https://developer.apple.com/help/account/reference/provisioning-with-managed-capabilities)
- [Configuring Family Controls — Xcode documentation](https://developer.apple.com/documentation/xcode/configuring-family-controls)
- [Modulo Family Controls distribution (richiede login)](https://developer.apple.com/contact/request/family-controls-distribution)
- [Forum: "Family Controls Entitlement Request Pending Over 2 Weeks" (febbraio 2026, aneddotico)](https://developer.apple.com/forums/thread/815612)
- [Forum: "Family controls distribution request (timeline info)" (marzo–aprile 2026, aneddotico)](https://developer.apple.com/forums/thread/820811)
- [Upcoming requirements — Xcode 26 / SDK iOS 26 dal 28 aprile 2026](https://developer.apple.com/news/upcoming-requirements/)

# Checklist per pubblicare Lume 1.0

Ordine consigliato, verificato il 2026-10-21 sulle pagine Apple (Fonti in fondo).
**Lo fai tu** = azioni sull'account Apple, firme, invii. **Posso farlo io** = lavoro locale
(testi, screenshot dal simulatore, archivio) che preparo e ti lascio da controllare e caricare.

Legenda dei file: `listing-it.md`, `listing-en.md`, `review-notes.md`, `family-controls-request.md`
in `docs/app-store/`; `docs/privacy.md`.

---

### 0. Da sistemare nel codice prima dell'invio (trovato rileggendo il progetto)
- [ ] **Privacy manifest mancante** — *Posso farlo io.* Lume usa `UserDefaults` (anche nell'App Group),
  che è una "required reason API": dal 1° maggio 2024 App Store Connect **non accetta** build senza il
  motivo dichiarato. Serve `PrivacyInfo.xcprivacy` nell'app (e nelle estensioni che usano `UserDefaults`)
  con `NSPrivacyAccessedAPICategoryUserDefaults` → `CA92.1` e `1C8F.1`, `NSPrivacyTracking = false`,
  nessun dato raccolto.
- [ ] **Link all'informativa dentro l'app** — *Posso farlo io.* Linea guida 5.1.1(i): il link deve stare
  anche nell'app, "facilmente accessibile" (per esempio in Tu → Aiuto). Ora c'è la pagina Privacy in Tu → Aiuto, ma `PrivacyView.policyURL` è ancora `nil`: va messo l'URL pubblicato.
- [ ] README: "Xcode 16 o successivo" — per caricare su App Store Connect serve **Xcode 26+ con SDK iOS 26**
  (obbligatorio dal 28 aprile 2026). Sul Mac c'è Xcode 26.3: va bene. *Posso farlo io* (solo testo).

### 1. Apple Developer Program — *Lo fai tu*
- [ ] Iscrizione a pagamento attiva (individuale va bene). Sei l'**Account Holder**.
- [ ] App Store Connect → **Business**: firma l'accordo più recente. Apple: senza, non puoi creare app.
- [ ] Per un'app gratuita non servono dati bancari/fiscali per l'accordo a pagamento. **[NON VERIFICATO]**
  in dettaglio per il tuo caso: controlla cosa chiede la sezione Business.

### 2. Bundle ID e App ID — *Posso farlo io (con il tuo account in Xcode)*
- [ ] Scegli il bundle ID definitivo in `Config/Local.xcconfig` (non si cambia più dopo il primo build caricato).
- [ ] Build firmata sul tuo iPhone: con la firma automatica Xcode registra i 5 App ID
  (app + `.shieldconfig`, `.shieldaction`, `.monitor`, `.liveactivity`) e l'App Group.

### 3. Permesso Family Controls (distribuzione) — *Lo fai tu*
- [ ] Segui `family-controls-request.md`: **4 richieste** (app, `.shieldconfig`, `.shieldaction`,
  `.monitor`), solo l'Account Holder, da *Identifiers → [App ID] → Capability Requests* oppure dal modulo
  <https://developer.apple.com/contact/request/family-controls-distribution>.
- [ ] Attendi lo stato **Assigned** su tutti e quattro. Tempi non pubblicati da Apple (sui forum: settimane).
- Nel frattempo puoi fare i passi 4–9.

### 4. Informativa privacy su GitHub Pages — *Lo fai tu (pubblicazione); il testo è pronto*
- [ ] Completa in `docs/privacy.md`: data "In vigore dal", email di contatto, URL del repo. *(Posso farlo io se mi dai i valori.)*
- [ ] Il repository deve essere pubblico (con un account GitHub gratuito, Pages funziona sui repo pubblici).
- [ ] GitHub → repo → **Settings → Pages → Build and deployment → Source: Deploy from a branch** →
  branch `main`, cartella **`/docs`** → Save.
- [ ] Controlla che si apra `https://alessandroloverso.github.io/lume/privacy/` (la pagina ha `permalink: /privacy/`).
- Nota: verranno pubblicati anche gli altri file di `docs/` (testi della scheda, note): sono comunque nel
  repo pubblico. Se non li vuoi sul sito, spostali fuori da `docs/` o escludili.

### 5. Scheda dell'app in App Store Connect — *Lo fai tu*
- [ ] Apps → **+** → **New App**: piattaforma iOS, nome (vedi `listing-it.md`), lingua principale
  **Italiano**, bundle ID, SKU (es. `lume-ios`), accesso utenti.
- [ ] **Informazioni app**: sottotitolo, categoria (Produttività + Utility), **URL privacy**,
  licenza (EULA standard di Apple va bene).
- [ ] Pagina della versione 1.0: testo promozionale, descrizione, parole chiave, URL di supporto
  (deve portare a un contatto reale), URL di marketing, copyright `2026 Alessandro Lo Verso`.
- [ ] **Stato di trader UE (DSA)**: alla prima app ti chiede se sei un "trader". Per un progetto
  gratuito senza scopo commerciale probabilmente no, ma la valutazione è tua (Apple non decide al
  posto tuo). Se sei trader, indirizzo, telefono ed email compaiono sulla pagina dell'app in UE.
  Valuta tu: non è consulenza legale.

### 6. Screenshot — *Posso farlo io (dal simulatore); li carichi tu*
Requisiti attuali di Apple per un'app solo iPhone:
- [ ] **Obbligatorio:** almeno 1 screenshot (massimo 10) per **"iPhone with Dynamic Island (medium display)"**:
  **1206 × 2622** o **1179 × 2556** px in verticale (iPhone 17 / 17 Pro / 16 / 15 …).
  Il simulatore **iPhone 17 Pro** produce esattamente 1206 × 2622.
- [ ] Consigliato: anche **"iPhone with Dynamic Island (large display)"**: **1320 × 2868**, 1290 × 2796
  o 1260 × 2736 (iPhone 17 Pro Max, Air…). Se non lo carichi, Apple usa versioni scalate di altre misure.
- [ ] Formato `.png` o `.jpeg`, **senza trasparenza** (alpha). Devono mostrare l'app in uso, non solo
  il logo o il login (linea guida 2.3.3) e adatti a tutte le età (2.3.8).
- [ ] Niente loghi dei social nelle cornici o nei testi sovrapposti. I siti dentro l'app si vedono per
  forza: scegli schermate senza volti o contenuti di persone riconoscibili (per esempio Home di Lume,
  Benessere, Routine, scheda Blocco, YouTube con una ricerca neutra).
- Nota: per le app compilate con SDK iOS 27.1+ da aprile 2027 serviranno anche screenshot "iPhone Duo";
  per Lume 1.0 non serve.
- [ ] iPad: non serve (`TARGETED_DEVICE_FAMILY = 1`, solo iPhone).

### 7. App Privacy — *Lo fai tu (2 minuti)*
- [ ] App Store Connect → App Privacy → **"No, we do not collect data from this app"** → pubblica.
  Motivazione in `docs/privacy.md` (appendice). Ruoli: Account Holder, Admin o App Manager.

### 8. Classificazione per età — *Lo fai tu (risposte pronte)*
- [ ] Informazioni app → Age Rating: risposte in `listing-it.md`. Risultato atteso **13+**
  (Australia 16+). Sistema attuale 4+/9+/13+/16+/18+.

### 9. Prezzo e disponibilità — *Lo fai tu*
- [ ] Prezzo **gratis**, nessun acquisto in-app.
- [ ] Paesi: tutti, oppure solo Italia per iniziare (l'app è in italiano).

### 10. Conformità all'esportazione — *già fatto*
- [x] `ITSAppUsesNonExemptEncryption = false` in `Lume-Info.plist`: Lume usa solo la crittografia di
  sistema (HTTPS di WebKit). Con questa chiave App Store Connect non fa domande sull'esportazione al
  caricamento. **[NON VERIFICATO]** se anche le estensioni debbano avere la chiave: di solito basta l'app.

### 11. Archivio e caricamento — *Posso farlo io l'archivio; il caricamento lo confermi tu*
Solo dopo il passo 3 (Family Controls **Assigned**) e il passo 5 (scheda creata).
- [ ] `xcodegen generate`, poi in Xcode destinazione **Any iOS Device (arm64)** → **Product → Archive**.
  Firma automatica: Xcode usa da solo il permesso Family Controls per la distribuzione.
- [ ] Organizer → **Distribute App → App Store Connect → Upload**. Serve Xcode 26+ (c'è il 26.3).
- [ ] Attendi l'email "processing complete" di App Store Connect.
- [ ] Per ogni nuovo caricamento aumenta `CURRENT_PROJECT_VERSION` in `project.yml`.

### 12. TestFlight — *Lo fai tu (inviti); ti preparo il testo "Cosa testare"*
- [ ] **Tester interni** (fino a 100 utenti del tuo App Store Connect): subito, senza revisione.
- [ ] **Tester esterni** (fino a 10.000): il primo build passa una revisione beta di Apple.
- [ ] Prova sul tuo iPhone **dal build TestFlight**: Screen Time, schermata di blocco, notifica,
  Modalità post e Live Activity (sul simulatore non si possono provare).
- Un build TestFlight scade dopo 90 giorni.

### 13. Invio per la revisione — *Lo fai tu*
- [ ] Versione 1.0 → **Build**: scegli il build caricato.
- [ ] **App Review Information**: "Sign-in required" **disattivato**; contatto (telefono con prefisso
  `+39`); **Notes** = il blocco in `review-notes.md` (≤ 4000 byte, ora circa 3200).
- [ ] Rilascio: manuale (consigliato per la prima) o automatico.
- [ ] **Add for Review** → **Submit for Review**.
- [ ] Se arriva un rifiuto, rispondi in App Store Connect; i rischi più probabili e le risposte sono
  in `review-notes.md` (linee guida 5.2.2 servizi di terzi, 4.2 funzionalità minima, 5.2.3 audio di YouTube).

---

## Fonti
- [Screenshot specifications — App Store Connect Help](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
- [Add a new app — App Store Connect Help](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app)
- [App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/) · [Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/)
- [Age ratings values and definitions](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/)
- [App privacy details on the App Store](https://developer.apple.com/app-store/app-privacy-details/)
- [Describing use of required reason API](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
- [Requesting the Family Controls entitlement](https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement) · [Capability Requests](https://developer.apple.com/help/account/capabilities/capability-requests/)
- [Upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds) · [Upcoming requirements (Xcode 26 / SDK iOS 26)](https://developer.apple.com/news/upcoming-requirements/)
- [TestFlight overview](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview)
- [Submit an app](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app)
- [EU Digital Services Act trader requirements](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/)
- [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- [GitHub Pages — configuring a publishing source](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)

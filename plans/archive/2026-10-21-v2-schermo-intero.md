# Lume v2 — come l'app di riferimento, dagli screenshot

Stato: **completato** · 2026-10-21 · resta la prova sull'iPhone e la richiesta Family Controls · segue `plans/archive/2026-10-21-v1-funzioni.md`

## Decisioni
- D1 Barra in basso come l'app di riferimento: **Notte · Statistiche · Home · Blocco · Impostazioni**; i social escono dalla barra
  e si aprono **solo a schermo intero** (carosello della Home, widget, schermata di blocco, link).
- D2 Icone: **simboli di Lume** (niente loghi ufficiali: linea guida App Store 5.2).
- D3 TikTok: **no, per ora**.
- D4 Schermata di blocco: "Apri <social> in Lume" · "Tocca qui sotto per aprirlo"; pulsanti "Apri <social>" e
  "Apri un link"; fondo scuro con l'icona di Lume. Il tocco manda una notifica che apre quel social in Lume.
- D5 "Abbina le tue app": ogni app scelta in Screen Time si abbina a un social (onboarding + scheda Blocco).
- D6 Dentro un social: solo una pillola in alto (tempo della sessione · contenuti bloccati) con un menu;
  scorrere dal bordo in basso torna alla Home di Lume (primo scorrimento; il secondo è di iOS).
- D7 Widget lanciatore per la schermata Home + pagina dell'onboarding che spiega come aggiungerlo e lo verifica
  (`WidgetCenter`). "Apri un link in Lume": incolli un link di un social e si apre filtrato.
- D8 Account come l'app di riferimento: foglio "Gestisci account", fino a 10 per social.
- D9 App Store: preparo testi, informativa privacy, note per la revisione e la guida alla richiesta del permesso
  **Family Controls (distribuzione)**. Richiesta ad Apple e caricamento li approva/fa l'utente.

## Contratti
- `SocialPresenter.shared` (App/Navigation): `open(_:url:)`, `close()`, `openLink(_:) -> Bool`, `showLinkSheet()`.
- Link: `lume://open/<social>`, `lume://link?url=<url>`, `lume://paste`. Notifiche: `userInfo["lume.open"] = <social>`
  oppure `userInfo["lume.action"] = "link"`.
- `SharedPrefs` (Shared, App Group): social attivi per il widget. `AppPairing` (Shared): token Screen Time → social.
- `Platform.from(url:)`: a quale social appartiene un link.

## Chi fa cosa
| Parte | File | Chi |
|---|---|---|
| Contratti, barra, schermo intero, link, impostazioni, project.yml | App/Navigation, App/Web, App/Settings, App/LumeSettings.swift, Shared/SharedPrefs.swift | lead |
| Schermata di blocco, abbinamento, scheda Blocco | Extensions/Shield*, Shared/AppPairing.swift, App/Shield | agente |
| Home tipo l'app di riferimento, Statistiche, foglio account | App/Home, App/Stats, App/Accounts/AccountsView.swift | agente |
| Widget lanciatore, onboarding (widget, abbinamento, niente "barra"), FAQ | Extensions/LiveActivity (nuovi file), App/Onboarding, App/FAQ | agente |
| Testi App Store, privacy, note revisione, guida Family Controls | docs/ | agente |

## Verifica
`node Tests/JS/rules.test.js`, `sh Tests/swift-tests.sh`, build firmata `generic/platform=iOS`, giro sul simulatore
(Home, carosello, social a schermo intero, scorrimento dal basso, link, widget nella galleria), installazione sull'iPhone.
Non verificabile sul simulatore: schermata di blocco reale, notifica, abbinamento con token veri.

## Fuori ambito
TikTok, loghi ufficiali, notifiche push dei social, filtro AI, iPad/Mac, invio ad Apple senza conferma.

## Avanzamento
| Fase | Stato |
|---|---|
| Contratti e scheletri | ✅ `c6ba21d` |
| Blocco, Home+Statistiche, widget+onboarding, documenti App Store (4 agenti) | ✅ |
| Schermo intero, link, impostazioni, privacy manifest, pagina Privacy (lead) | ✅ |
| Revisione: 12 problemi corretti (2 agenti + lead) + 3 trovati sul simulatore | ✅ |

## Resoconto
- Verifica: JS 36/36, Swift 36/36, build simulatore e iPhone; sul simulatore: Home con carosello, Instagram a schermo
  intero, scorrimento dal basso → Home, Blocco, Statistiche, link `lume://link` → Reddit su r/swift.
- Trovati sul simulatore e corretti: fasce nere sopra/sotto la pagina, tempo di Reddit gonfiato (sessione mai chiusa:
  `onChange` dopo `onDisappear` non arriva), colore della pagina sbagliato (web view trasparente + theme-color di Reddit).
- Non verificabile qui: schermata di blocco reale, notifiche, abbinamento con token veri, widget sulla schermata Home.

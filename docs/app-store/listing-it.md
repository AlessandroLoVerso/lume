# Scheda App Store — Italiano

Testi pronti da incollare in App Store Connect (lingua principale: **Italiano**).
I conteggi sono calcolati sul testo esatto dei blocchi (caratteri Unicode; per le parole chiave
anche i byte UTF-8, perché il limite di Apple è in byte).

Regole di Apple seguite qui (vedi Fonti):
- Nome 2–30 caratteri, sottotitolo ≤ 30, testo promozionale ≤ 170, descrizione ≤ 4000, parole chiave ≤ 100 byte.
- Sottotitolo: non deve citare altre app (linea guida 2.3.7) → nessun nome di social nel sottotitolo.
- Parole chiave: "Names of other apps or companies aren't allowed" → nessun nome di social o di funzioni
  con marchio (Reels, Shorts…). Non ripetere il nome dell'app né quello dello sviluppatore.
- Descrizione: dice con quali **siti web** funziona Lume, più una riga di non affiliazione. Le funzioni
  con marchio altrui sono descritte con parole generiche ("video brevi a scorrimento infinito").
- Linea guida 2.5.1: se usi un framework, dillo nella descrizione → Screen Time è citato.

---

## Nome dell'app (≤ 30)

Proposta principale:
```text
Lume: social senza scroll
```
Caratteri: 25 / 30

Alternative (il nome deve essere unico sull'App Store: se "Lume" da solo è già preso, usa una di queste):
```text
Lume – Social senza loop
```
Caratteri: 24 / 30

```text
Lume: meno scroll, più tempo
```
Caratteri: 28 / 30

```text
Lume
```
Caratteri: 4 / 30

> Non ho potuto verificare quali nomi siano già occupati: App Store Connect lo dice solo quando crei
> la scheda. Il nome sotto l'icona sul telefono resta comunque "Lume" (`CFBundleDisplayName`).

## Sottotitolo (≤ 30)

```text
I tuoi social, senza il loop
```
Caratteri: 28 / 30

Alternative:
```text
Niente video infiniti
```
Caratteri: 21 / 30

```text
Social filtrati, tempo tuo
```
Caratteri: 26 / 30

## Testo promozionale (≤ 170)

Si può cambiare in qualsiasi momento senza nuova revisione.
```text
Messaggi, profili e ricerca restano; video infiniti, feed consigliati e post sponsorizzati spariscono. Senza account, senza server: tutto resta sul tuo iPhone.
```
Caratteri: 159 / 170

## Descrizione (≤ 4000)

```text
Lume apre i siti web dei tuoi social in un browser tutto suo e toglie la parte che ti tiene incollato allo schermo. Messaggi, profili, ricerca e pubblicazione restano; i video brevi a scorrimento infinito, i feed "consigliati", i post suggeriti e quelli sponsorizzati spariscono.

FUNZIONA CON I SITI WEB DI
• Instagram: messaggi, storie, profili e ricerca sì; video a scorrimento, Esplora, suggeriti e sponsorizzati no.
• YouTube: ricerca, iscrizioni e video normali sì, anche con l'audio in background; video brevi verticali, consigli in Home (opzionale) e pubblicità no.
• X: Seguiti, messaggi, profili e ricerca sì; il feed algoritmico, le tendenze e i suggerimenti no.
• Reddit: le tue community, i post e i messaggi sì; Popolari, r/all, consigliati e promossi no.
• Facebook: gruppi, profili ed eventi sì; video a scorrimento e sponsorizzati no.
• Snapchat (sperimentale): la chat del sito web.

UN VIDEO SÌ, IL LOOP NO
Se un amico ti manda un video in chat, si apre. Se poi provi a scorrere al successivo, Lume ti riporta alla conversazione.

BLOCCA LE APP ORIGINALI CON SCREEN TIME
Con il tuo permesso, Lume usa Screen Time di Apple per mettere uno scudo sulle app che scegli tu. Quando le apri trovi una schermata ambra di Lume: tocchi «Vai su Lume» e sei nello stesso social, filtrato. Le app scelte restano private: Lume non sa nemmeno quali sono.

MODALITÀ POST
Devi pubblicare una storia o un video dall'app vera? Sbloccala per 10 minuti, con il conto alla rovescia nella Dynamic Island. Poi si riblocca da sola.

ROUTINE E MODALITÀ NOTTE
Scegli le fasce orarie in cui al posto dei social trovi una schermata calma. Se proprio ti serve, "ancora 5 minuti" si ottiene tenendo premuto.

BENESSERE, SOLO TUO
Nella scheda Benessere: il tempo di oggi per ogni social, gli ultimi 7 giorni, i contenuti bloccati. Tutto calcolato e salvato sul telefono.

E POI
• Fino a 10 account per social, ognuno con il suo accesso separato.
• Un widget per la schermata Home: un tocco e sei nel social, già filtrato.
• Incolla un link: copi il link di un post o di un video e si apre già filtrato.
• Tema chiaro e scuro automatico, avvisi gentili, vibrazioni leggere.

PRIVACY, DAVVERO
Lume non ha un account suo, non ha server, non ha pubblicità né strumenti di analisi. Non raccoglie dati: preferenze, statistiche e routine restano sul tuo iPhone. Le password le inserisci direttamente sui siti dei social, come in Safari.

OPEN SOURCE
Lume è software libero con licenza GPL-3.0: il codice è pubblico e chiunque può controllare cosa fa.

DA SAPERE
• Lume mostra i siti web dei social, non le loro app: alcune funzioni esistono solo nelle app (per esempio alcune pubblicazioni di video). Per quelle c'è la Modalità post.
• Lume non riceve notifiche dei messaggi: servirebbe un server, e Lume apposta non ce l'ha.
• Il blocco delle app originali richiede l'autorizzazione di Screen Time.

Lume è un progetto indipendente e non è affiliato, sponsorizzato o approvato da Meta, Google, X, Reddit o Snap. Instagram, YouTube, X, Reddit, Facebook e Snapchat sono marchi dei rispettivi proprietari.
```
Caratteri: 3083 / 4000

## Parole chiave (≤ 100 byte, separate da virgola, senza spazi)

```text
dipendenza,tempo,schermo,concentrazione,blocco,filtro,feed,detox,digitale,benessere,notte,focus
```
Caratteri: 95 · Byte UTF-8: 95 / 100

Note: niente accenti (ogni lettera accentata vale 2 byte), niente nomi di social o di funzioni con marchio,
niente "Lume" (il nome è già indicizzato). Se cambi il nome dell'app, togli dalle parole chiave le parole
già presenti nel nome o nel sottotitolo: "scroll" è stato tolto perché sta già nel nome proposto; se scegli "Lume" da solo puoi aggiungerlo (resti sotto i 100 byte solo togliendo un'altra parola, per esempio "focus").

## Categoria

- **Principale: Produttività** — "app che rendono un processo più organizzato o efficiente".
- **Secondaria: Utility** — Apple cita esplicitamente "web browsing" tra gli esempi.
- Alternativa per la secondaria: **Stile di vita**.
- Sconsigliata: **Salute e fitness** — per le app disponibili in UE/SEE, Regno Unito o USA con questa
  categoria Apple richiede la dichiarazione "Regulated Medical Device Status".
- Sconsigliata: **Social network** — potrebbe far pensare a un'app ufficiale dei social.

## Classificazione per età (questionario attuale, sistema 4+/9+/13+/16+/18+)

| Domanda | Risposta | Perché |
|---|---|---|
| Parental Controls | No | Lume è uno strumento per sé stessi, non per genitori (dare "Sì" non alza comunque l'età: è nella fascia 4+). |
| Age Assurance | No | Nessuna verifica dell'età. |
| Unrestricted Web Access | No | Lume apre solo i domini dei sei social; i link verso altri siti si aprono in Safari (`Rules.swift` → `.openExternally`). Se la revisione non è d'accordo, rispondi Sì → 16+. |
| User-Generated Content | Sì | I siti mostrano contenuti degli utenti. |
| Social Media | Sì | Lume mostra feed e interazioni dei social → **13+**. |
| Messaging and Chat | Sì | Messaggi dei social. |
| Advertising | No | Lume non mostra pubblicità (anzi la nasconde). |
| Temi maturi, medicina/benessere, sessualità, violenza, attività basate sul caso | Nessuno / No | Lume non ha contenuti propri di questo tipo. |
| Made for Kids | No | |

Risultato atteso: **13+** (in Australia **16+**, per la regola regionale sui social media).
Nota: i siti possono mostrare qualunque contenuto degli utenti; Lume non ne aggiunge.

## Novità della versione 1.0

Apple: il campo "What's New" **non è disponibile per la prima versione**. Testo pronto per la 1.0.1:
```text
Prima versione di Lume: social filtrati, blocco delle app originali con Screen Time, Modalità post, routine, statistiche sul telefono e widget.
```
Caratteri: 143 / 4000

## URL

| Campo | Valore | Obbligatorio |
|---|---|---|
| URL di supporto | `https://github.com/AlessandroLoVerso/lume/issues` | Sì — Apple chiede che porti a **informazioni di contatto reali** (per esempio un'email) |
| URL di marketing | `https://github.com/AlessandroLoVerso/lume` | No |
| URL della privacy (Informazioni app) | `https://alessandroloverso.github.io/lume/privacy/` (vedi `docs/privacy.md`) | Sì |

Consiglio: aggiungi un'email di contatto al README o alla pagina GitHub Pages, così l'URL di supporto
soddisfa la richiesta di "contact information".

## Copyright

Apple aggiunge da sola il simbolo ©: scrivi solo
```text
2026 Alessandro Lo Verso
```

## Prezzo

Gratis, nessun acquisto in-app.

---

## Fonti
- [App information — App Store Connect Help (nome, sottotitolo, privacy policy URL, categorie)](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/)
- [Platform version information — App Store Connect Help (testo promozionale, descrizione, parole chiave, URL, copyright, What's New)](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/)
- [App Review Guidelines (2.3.7, 2.5.1, 5.2.1)](https://developer.apple.com/app-store/review/guidelines/)
- [Choosing a category](https://developer.apple.com/app-store/categories/)
- [Age ratings values and definitions](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/)

// Lume — regole per Instagram (www.instagram.com, versione mobile).
//
// Se Instagram cambia l'interfaccia e qualcosa ricompare, si interviene qui:
// apri la pagina da Safari sul Mac (Sviluppo → iPhone → Lume) e aggiorna i selettori.
(() => {
  const L = window.Lume;
  const cfg = L.config;

  // Testi cercati dentro i post. Ci sono entrambe le lingue, così non serve forzare l'inglese.
  const SUGGESTED = ['Suggested for you', 'Suggeriti per te', 'Suggested posts', 'Post suggeriti',
                     'Suggested reels', 'Reel suggeriti'];
  const SPONSORED = ['Sponsored', 'Sponsorizzato'];
  const INBOX = '/direct/inbox/';

  // ---------- 1. Nascondere ----------
  // Ci si aggancia ai link (stabili), non alle classi CSS (generate a caso da Instagram).
  const css = [`
    /* Tab Reels nella barra in basso e nei profili */
    a[href="/reels/"], a[href^="/reels/"], a[href$="/reels/"],
    /* Dirette e negozio */
    a[href*="/live/"], a[href="/shop"], a[href^="/shop/"], a[href^="/shop?"], a[href="/shopping"], a[href*="/shopping/"] { display: none !important; }
  `];
  if (cfg.hideFeed) {
    css.push(`html[data-lume-path="home"] main article { display: none !important; }`);
  }
  L.addStyle(css.join('\n'));

  // ---------- 2. Bloccare la navigazione ----------
  // Feed dei Reels: /reels/ e le pagine audio (/reels/audio/…), che sono una griglia di reel.
  const isReelFeed = (p) => p === '/reels' || p === '/reels/' || p.startsWith('/reels/audio/');
  // Un reel singolo: /reel/ID, /reels/ID o /<utente>/reel/ID (stessa regola di App/Rules.swift).
  const reelId = (p) => {
    const m = p.match(/^\/(?:[^/]+\/)?reels?\/([\w-]+)\/?$/);
    return m && m[1] !== 'audio' ? m[1] : null;
  };
  const isReelView = (p) => reelId(p) !== null;
  // Reel che Instagram ha rimandato da /p/ID a /reel/ID: quel post non è una pagina "di ritorno".
  const bounced = new Set();

  // Reel aperti come post normali: ci ricordiamo quale e da dove, per qualche secondo.
  // Sta in sessionStorage perché il passaggio a /p/ID ricarica la pagina (e questo script).
  const CONVERTED_KEY = 'lume.reelPost';
  const CONVERTED_MS = 5000;
  let convertedMem = null;
  const readConverted = () => {
    let c = convertedMem;
    try { const raw = sessionStorage.getItem(CONVERTED_KEY); if (raw) c = JSON.parse(raw); } catch (e) { /* niente */ }
    return c && Date.now() - c.at < CONVERTED_MS ? c : null;
  };
  const writeConverted = (c) => {
    convertedMem = c;
    try {
      if (c) sessionStorage.setItem(CONVERTED_KEY, JSON.stringify(c));
      else sessionStorage.removeItem(CONVERTED_KEY);
    } catch (e) { /* niente */ }
  };

  // Dove tornare se provi a scorrere verso un altro reel: l'ultima pagina "normale"
  // (di solito la chat da cui l'hai aperto). Il post nato da un reel non conta: vale la pagina di prima.
  let exitTo = INBOX;
  L.onRoute((loc) => {
    if (isReelView(loc.pathname) || isReelFeed(loc.pathname)) return;
    const post = loc.pathname.match(/^\/p\/([\w-]+)\/?$/);
    if (post && bounced.has(post[1])) return;
    const c = readConverted();
    if (c && loc.pathname === `/p/${c.id}/`) exitTo = c.exit;
    else exitTo = loc.pathname + loc.search;
  });

  L.guard((url, ctx) => {
    if (!url.hostname.endsWith('instagram.com')) return null;
    const p = url.pathname;

    // Il feed infinito dei Reels: mai.
    if (isReelFeed(p)) return { to: exitTo, what: 'Reel' };

    // Esplora → solo la ricerca.
    if (p.startsWith('/explore') && !p.startsWith('/explore/search')) return { to: '/explore/search/', what: 'Esplora' };

    if (isReelView(p)) {
      const id = reelId(p);
      // Instagram ci riporta da /p/ID a /reel/ID appena convertito: lo lasciamo fare una volta,
      // altrimenti si rimbalzerebbe all'infinito.
      const c = readConverted();
      if (id && c && c.id === id) { writeConverted(null); return null; }
      // Stesso rimbalzo, ma la conversione l'ha fatta l'app (link da fuori, widget): siamo già sul post.
      if (id && location.pathname.replace(/\/$/, '') === `/p/${id}`) {
        bounced.add(id);
        if (exitTo.replace(/\/$/, '') === `/p/${id}`) exitTo = INBOX;
        return null;
      }
      // Ci arrivi scorrendo dal reel precedente: niente tocco → torni indietro.
      if (!ctx.initial && !L.consumeTap(1200)) return { to: exitTo, what: 'Reel' };
      // Toccato (es. in chat) o link aperto: si apre come post normale, senza scorrimento verticale.
      if (id) {
        writeConverted({ id, at: Date.now(), exit: exitTo });
        return { to: `/p/${id}/`, what: 'ReelPost' };
      }
    }
    return null;
  });

  // ---------- 3. Pulire il feed (sponsorizzati = pubblicità, suggeriti) ----------
  // I post con un reel restano: il video sta fermo come una foto e parte solo se lo tocchi.
  // Le etichette ("Sponsorizzato", "Suggeriti per te") possono stare fuori dall'intestazione:
  // si legge tutto il post, ma solo quando cresce e al massimo 4 volte, mai a ogni giro.
  const contains = (text, words) => words.some((w) => text.includes(w));

  L.sweep(() => L.each('article', (post) => {
    const text = post.textContent || '';
    if (contains(text, SPONSORED)) { L.hide(post, 'sponsorizzato'); return true; }
    if (contains(text, SUGGESTED)) { L.hide(post, 'suggerito'); return true; }
    return false;
  }, { recheck: 3 }));

  // ---------- 4. Reel fermi, video al tocco ----------
  // Solo nel feed della Home: nei post aperti, nelle storie e nei messaggi i video funzionano come sempre.
  L.calmVideos('article', { when: () => location.pathname === '/' });
})();

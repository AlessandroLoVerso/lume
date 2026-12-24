// Lume — regole per Facebook (m.facebook.com, www.facebook.com).
//
// Facebook genera le classi CSS a caso: ci si aggancia a link, role e aria-label.
(() => {
  const L = window.Lume;
  const cfg = L.config;

  const SPONSORED = ['Sponsorizzato', 'Sponsored'];

  // ---------- 1. Nascondere ----------
  const css = [`
    /* Video (Watch) e Reels nei menu */
    a[href="/watch"], a[href^="/watch/"], a[href^="/watch?"],
    a[href$="facebook.com/watch"], a[href*="facebook.com/watch/"], a[href*="facebook.com/watch?"],
    a[href="/reels"], a[href^="/reels/"],
    a[href$="facebook.com/reels"], a[href*="facebook.com/reels/"], a[href*="facebook.com/reels?"],
    /* Etichetta "Sponsorizzato" come link */
    a[aria-label="Sponsorizzato"], a[aria-label="Sponsored"] { display: none !important; }
  `];
  if (cfg.hideFeed) {
    css.push(`
    html[data-lume-path="home"] [role="feed"],
    html[data-lume-path="home.php"] [role="feed"],
    html[data-lume-path="home"] [data-pagelet^="Feed"],
    html[data-lume-path="home.php"] [data-pagelet^="Feed"] { display: none !important; }
    `);
  }
  L.addStyle(css.join('\n'));

  // ---------- 2. Navigazione ----------
  const isWatch = (p) => /^\/watch(\/|$)/.test(p);
  const isReelFeed = (p) => p === '/reels' || p === '/reels/';
  const isReelView = (p) => /^\/reel\/[^/]+/.test(p);

  // Come su Instagram: se scorri verso un altro reel torni all'ultima pagina normale.
  let exitTo = '/';
  L.onRoute((loc) => {
    const p = loc.pathname;
    if (!isWatch(p) && !isReelFeed(p) && !isReelView(p)) exitTo = p + loc.search;
  });

  L.guard((url, ctx) => {
    const p = url.pathname;
    if (isWatch(p)) return { to: '/', what: 'Video' };
    if (isReelFeed(p)) return { to: exitTo, what: 'Reels' };
    // Un singolo reel: sì se ci hai toccato sopra o se è il link che hai aperto.
    if (isReelView(p)) {
      if (ctx.initial) return null;
      if (!L.consumeTap(1200)) return { to: exitTo, what: 'Reel' };
    }
    return null;
  });

  // ---------- 3. Pulire il feed (sponsorizzati) ----------
  const isSponsored = (unit) => {
    if (unit.querySelector('a[aria-label="Sponsorizzato"], a[aria-label="Sponsored"]')) return true;
    for (const label of unit.querySelectorAll('span, a')) {
      if (SPONSORED.includes((label.textContent || '').trim())) return true;
    }
    return false;
  };

  // I post con un reel restano (il video sta fermo, vedi sotto). Ogni post si controlla
  // al massimo 3 volte, quando cresce, invece che a ogni giro.
  const UNITS = '[role="article"], article, [data-pagelet^="FeedUnit"]';
  L.sweep(() => L.each(UNITS, (unit) => {
    if (!isSponsored(unit)) return false;
    L.hide(unit, 'sponsorizzato');
    return true;
  }, { recheck: 2 }));

  // ---------- 4. Video fermi, partono al tocco ----------
  // Nel feed (Home, gruppi, profili) i video e i reel non partono da soli. Il reel singolo
  // aperto con un tocco e le storie restano come sono: lì il video è ciò che hai scelto.
  // Solo dove si scorre un feed (Home, gruppi): nei post e nei video aperti di proposito si guarda normalmente.
  L.calmVideos(UNITS, { when: () => /^\/($|home\.php|groups(\/|$))/.test(location.pathname) });
})();

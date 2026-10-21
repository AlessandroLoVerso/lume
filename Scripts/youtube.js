// Lume — regole per YouTube (m.youtube.com).
//
// I nomi ytm-* sono i componenti della versione mobile del sito. Se YouTube li rinomina,
// trovali con l'ispettore di Safari sul Mac e aggiornali qui.
(() => {
  const L = window.Lume;
  const cfg = L.config;

  // ---------- 1. Nascondere gli Shorts ovunque ----------
  const css = [`
    /* Tab Shorts nella barra in basso */
    ytm-pivot-bar-item-renderer:has(.pivot-shorts),
    ytm-pivot-bar-item-renderer:has(a[href="/shorts"]),
    /* Scaffali e schede Shorts in home, ricerca, canali e video correlati */
    ytm-reel-shelf-renderer,
    ytm-shorts-lockup-view-model,
    ytm-shorts-lockup-view-model-v2,
    grid-shelf-view-model:has(ytm-shorts-lockup-view-model),
    grid-shelf-view-model:has(ytm-shorts-lockup-view-model-v2),
    ytm-rich-section-renderer:has(ytm-reel-shelf-renderer),
    ytm-rich-section-renderer:has(ytm-shorts-lockup-view-model),
    ytm-rich-section-renderer:has(ytm-shorts-lockup-view-model-v2),
    ytm-rich-item-renderer:has(a[href^="/shorts/"]),
    ytm-video-with-context-renderer:has(a[href^="/shorts/"]),
    ytm-compact-video-renderer:has(a[href^="/shorts/"]),
    /* Tab "Shorts" nella pagina di un canale e qualsiasi link rimasto */
    a[href$="/shorts"],
    a[href^="/shorts/"] { display: none !important; }
  `, `
    /* Pubblicità: video sponsorizzati, banner e spazi pubblicitari */
    ytm-promoted-sparkles-web-renderer,
    ytm-promoted-sparkles-text-search-renderer,
    ytm-promoted-video-renderer,
    ytm-companion-ad-renderer,
    ytm-display-ad-renderer,
    ytm-in-feed-ad-layout-renderer,
    ytm-banner-promo-renderer,
    ytm-mealbar-promo-renderer,
    ad-slot-renderer,
    ytm-ad-slot-renderer,
    ytm-rich-item-renderer:has(ad-slot-renderer),
    ytm-rich-item-renderer:has(ytm-ad-slot-renderer),
    ytm-rich-section-renderer:has(ytm-statement-banner-renderer) { display: none !important; }
  `];

  // ---------- 2. Home senza consigli (resta la barra di ricerca in alto) ----------
  if (cfg.hideHomeFeed) {
    css.push(`html[data-lume-path="home"] ytm-browse { display: none !important; }`);
  }
  L.addStyle(css.join('\n'));

  // ---------- 3. Navigazione ----------
  L.guard((url) => {
    // /shorts/ID → /watch?v=ID: stesso video, player normale, niente scorrimento verticale.
    const short = url.pathname.match(/^\/shorts\/([^/?#]+)/);
    if (short) return { to: `/watch?v=${short[1]}`, what: 'Short' };

    // Tab Shorts di un canale → pagina principale del canale.
    const channel = url.pathname.match(/^(\/(?:@[^/]+|channel\/[^/]+|c\/[^/]+))\/shorts\/?$/);
    if (channel) return { to: channel[1], what: 'Shorts' };

    return null;
  });

  // ---------- 4. Audio in background ----------
  // iOS mette in pausa i video quando la pagina risulta nascosta (app in background).
  // Facciamo credere al sito che sia sempre visibile: la riproduzione continua.
  if (cfg.backgroundAudio !== false) {
    const always = (name, value) => {
      try { Object.defineProperty(document, name, { configurable: true, get: () => value }); }
      catch (e) { console.warn('[Lume] impossibile ridefinire', name, e); }
    };
    always('hidden', false);
    always('webkitHidden', false);
    always('visibilityState', 'visible');
    always('webkitVisibilityState', 'visible');
    // Fermiamo l'evento in cattura, prima che arrivi agli ascoltatori di YouTube.
    const stop = (e) => { e.stopImmediatePropagation(); };
    for (const type of ['visibilitychange', 'webkitvisibilitychange']) {
      window.addEventListener(type, stop, true);
      document.addEventListener(type, stop, true);
    }
  }
})();

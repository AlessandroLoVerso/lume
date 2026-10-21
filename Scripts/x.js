// Lume — regole per X (x.com, twitter.com, mobile.twitter.com).
//
// X genera le classi CSS a caso: ci si aggancia solo a data-testid, aria-label, role e link.
(() => {
  const L = window.Lume;
  const cfg = L.config;

  // Etichette che segnano un post sponsorizzato (testo isolato, non dentro una frase).
  const PROMOTED = ['Promoted', 'Ad', 'Sponsorizzato', 'Promosso'];

  // ---------- 1. Nascondere ----------
  L.addStyle(`
    /* Tendenze e "Cosa sta succedendo" */
    [data-testid="trend"],
    [aria-label*="Trend"],
    [aria-label*="Tendenze"],
    /* "Chi seguire" */
    aside[aria-label*="follow"],
    aside[aria-label*="seguire"],
    /* Grok */
    a[href="/i/grok"],
    a[href^="/i/grok"] { display: none !important; }
  `);

  // ---------- 2. Navigazione ----------
  // Le schede di Esplora (Per te, Di tendenza, Notizie…) sono feed infiniti: resta la ricerca.
  L.guard((url) => {
    if (/^\/explore\/tabs\/.+/.test(url.pathname)) return { to: '/explore', what: 'Tendenze' };
    return null;
  });

  // ---------- 3. Home su "Seguiti" invece di "Per te" ----------
  // Una volta per pagina: se poi l'utente torna su "Per te" a mano, lo lasciamo fare.
  const followingOnly = cfg.followingOnly !== false;
  let homeDone = false;
  L.onRoute(() => { homeDone = false; });

  const switchToFollowing = () => {
    if (!followingOnly || homeDone || location.pathname !== '/home') return;
    const list = document.querySelector('[data-testid="primaryColumn"] [role="tablist"]')
      || document.querySelector('[role="tablist"]');
    if (!list) return;
    const tabs = list.querySelectorAll('[role="tab"]');
    if (tabs.length < 2) return;
    homeDone = true;
    if (tabs[0].getAttribute('aria-selected') === 'true') tabs[1].click();
  };

  // ---------- 4. Pulire la timeline ----------
  const isPromoted = (post) => {
    if (post.querySelector('[data-testid="placementTracking"]')) return true;
    for (const span of post.querySelectorAll('span')) {
      if (PROMOTED.includes((span.textContent || '').trim())) return true;
    }
    return false;
  };

  L.sweep(() => {
    switchToFollowing();
    for (const post of document.querySelectorAll('article:not([data-lume-hidden])')) {
      if (!isPromoted(post)) continue;
      // Nascondiamo la cella intera della timeline, se c'è, così non resta uno spazio vuoto.
      L.hide(post.closest('[data-testid="cellInnerDiv"]') || post, 'sponsorizzato');
      if (!post.dataset.lumeHidden) post.dataset.lumeHidden = 'sponsorizzato';
    }
  });
})();

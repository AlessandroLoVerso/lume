// Lume — regole per Reddit (www.reddit.com, reddit.com, sito mobile vecchio e nuovo).
//
// Il nuovo Reddit usa componenti con nomi stabili (shreddit-…): ci si aggancia a quelli,
// ai link e agli attributi, mai alle classi CSS.
(() => {
  const L = window.Lume;
  const cfg = L.config;

  const PROMOTED = ['Promoted', 'Sponsorizzato', 'Promosso'];
  const hidePopular = cfg.hidePopular !== false;

  // /r/popular e /r/all, con o senza sottopercorso ("/r/allergies" invece è un sub normale).
  const isPopular = (p) => /^\/r\/(popular|all)(\/|$)/i.test(p);

  // ---------- 1. Nascondere ----------
  const css = [`
    /* Post sponsorizzati */
    shreddit-ad-post,
    shreddit-comments-page-ad,
    [promoted],
    [data-promoted="true"],
    /* Consigli e caroselli di tendenza */
    community-recommendation,
    [slot*="trending"],
    [id*="trending"] { display: none !important; }
  `];
  if (hidePopular) {
    css.push(`
    /* Link a Popolari e r/all */
    a[href="/r/popular"], a[href="/r/popular/"], a[href^="/r/popular/"], a[href^="/r/popular?"],
    a[href="/r/all"], a[href="/r/all/"], a[href^="/r/all/"], a[href^="/r/all?"],
    a[href*="reddit.com/r/popular"], a[href$="reddit.com/r/all"], a[href*="reddit.com/r/all/"] { display: none !important; }
    `);
  }
  L.addStyle(css.join('\n'));

  // ---------- 2. Navigazione ----------
  L.guard((url) => {
    if (hidePopular && isPopular(url.pathname)) return { to: '/', what: 'Popolari' };
    return null;
  });

  // ---------- 3. Pulire il feed ----------
  const isPromoted = (post) => {
    for (const label of post.querySelectorAll('span, p')) {
      if (PROMOTED.includes((label.textContent || '').trim())) return true;
    }
    return false;
  };

  L.sweep(() => {
    for (const post of document.querySelectorAll('shreddit-post:not([data-lume-hidden]), article:not([data-lume-hidden])')) {
      if (isPromoted(post)) L.hide(post, 'sponsorizzato');
    }
    // Carosello di consigli: lo stesso componente mostra anche le gallerie di foto
    // dentro un post, che invece vanno lasciate.
    for (const carousel of document.querySelectorAll('shreddit-gallery-carousel:not([data-lume-hidden])')) {
      if (!carousel.closest('shreddit-post')) L.hide(carousel, 'consigliati');
    }
  });
})();

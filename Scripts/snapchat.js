// Lume — regole per Snapchat (web.snapchat.com, www.snapchat.com, accounts.snapchat.com).
//
// Snapchat Web serve per chat e snap; Spotlight è il feed di video brevi e resta fuori.
(() => {
  const L = window.Lume;

  // Frasi con cui Snapchat rifiuta il browser (in minuscolo).
  const UNSUPPORTED = ['unsupported browser', 'browser non supportato', "isn't supported",
                       'isn’t supported', 'is not supported', 'non è supportato'];

  // ---------- 1. Nascondere ----------
  L.addStyle(`
    /* Spotlight, Discover e storie pubbliche */
    a[href*="/spotlight"],
    a[href*="/discover"],
    a[href*="story.snapchat.com"],
    a[href*="/stories/"] { display: none !important; }
  `);

  // ---------- 2. Navigazione ----------
  L.guard((url) => {
    if (/^\/spotlight(\/|$)/.test(url.pathname)) {
      return { to: 'https://web.snapchat.com/', what: 'Spotlight' };
    }
    return null;
  });

  // ---------- 3. Browser non supportato ----------
  // L'app nativa può reagire (es. cambiare user agent o spiegare il problema).
  let reported = false;
  const checkUnsupported = () => {
    if (reported) return;
    const text = ((document.body && document.body.textContent) || '').toLowerCase();
    if (location.pathname.toLowerCase().includes('unsupported') || UNSUPPORTED.some((t) => text.includes(t))) {
      reported = true;
      L.unsupported();
    }
  };
  L.onRoute(checkUnsupported);
  L.sweep(checkUnsupported);
})();

// Lume — utilità comuni, iniettate in ogni pagina prima dello script della piattaforma.
//
// L'app nativa definisce prima window.__LUME__ = { platform: "instagram" | "youtube" | "x" |
// "reddit" | "facebook" | "snapchat", ...opzioni della piattaforma }.
//
// Offre agli script delle piattaforme:
//   Lume.config            opzioni scelte nelle Impostazioni (window.__LUME__)
//   Lume.platform          nome della piattaforma corrente
//   Lume.addStyle(css)     CSS che resta applicato anche se la pagina riscrive il DOM
//   Lume.guard(fn)         regola di navigazione: fn(url, ctx) → null | percorso | URL | 'back'
//                          | { to, what } (what = cosa è stato bloccato, es. 'Reel')
//   Lume.onRoute(fn)       chiamata a ogni cambio di pagina consentito
//   Lume.sweep(fn)         chiamata quando il DOM cambia: la prima volta subito (al frame dopo),
//                          poi al massimo una volta ogni ~200 ms anche se la pagina cambia di continuo
//   Lume.each(sel, fn, { recheck, key })
//                          fn(el, giro) una volta per elemento (marcato con data-lume-<key>, di
//                          base data-lume-seen); se l'elemento poi cresce, fino a `recheck` altre
//                          volte. fn può restituire true per dire "finito, non ripassare"
//   Lume.calmVideos(sel, { when })
//                          i video dentro `sel` (quando when() è vero) non partono da soli: restano
//                          fermi con un pulsante ▶︎ e partono solo dopo un tocco
//   Lume.hide(el, motivo)  nasconde un elemento e lo marca (e lo conta per l'app)
//   Lume.tappedRecently()  true se l'utente ha toccato lo schermo da poco
//   Lume.consumeTap()      come sopra, ma il tocco vale per una sola apertura
//   Lume.post(msg)         messaggio all'app nativa (iOS, in futuro Android)
//   Lume.unsupported()     avvisa l'app che il sito rifiuta il browser (una volta per pagina)
//
// Messaggi all'app: { type: 'blocked', what, to } · { type: 'hidden', count } · { type: 'unsupported' }
(() => {
  if (window.Lume) return;

  const config = window.__LUME__ || {};
  const guards = [];
  const routeListeners = [];
  const sweeps = [];

  let lastTap = 0;
  let lastHref = location.href;
  let lastAllowed = location.href;

  // ---------- Messaggi all'app nativa ----------
  // Non deve mai rompere la pagina: qualsiasi errore viene ignorato.
  const post = (msg) => {
    try {
      const ios = window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.lume;
      if (ios && typeof ios.postMessage === 'function') { ios.postMessage(msg); return; }
      const android = window.LumeAndroid;
      if (android && typeof android.postMessage === 'function') android.postMessage(JSON.stringify(msg));
    } catch (e) { /* niente: l'app potrebbe non ascoltare */ }
  };

  let unsupportedSent = false;
  const unsupported = () => {
    if (unsupportedSent) return;
    unsupportedSent = true;
    console.log('[Lume] il sito dice che il browser non è supportato');
    post({ type: 'unsupported' });
  };

  // Un tocco produce un "click"; uno scorrimento no. Serve a distinguere
  // "ho aperto quel reel" da "sono scivolato al reel successivo".
  addEventListener('click', () => { lastTap = Date.now(); }, true);

  // ---------- Percorso corrente come attributo su <html>, per il CSS ----------
  const pathKey = (path) => (path === '/' || path === '') ? 'home' : (path.split('/')[1] || 'home');
  const markPath = () => {
    const root = document.documentElement;
    if (root) root.dataset.lumePath = pathKey(location.pathname);
  };

  // ---------- Regole di navigazione ----------
  // Una regola può rispondere con una stringa o con { to, what }: qui diventa sempre un oggetto.
  const normalize = (verdict) => {
    if (!verdict) return null;
    if (typeof verdict === 'string') return { to: verdict, what: 'Pagina' };
    if (typeof verdict === 'object' && typeof verdict.to === 'string' && verdict.to) {
      return { to: verdict.to, what: verdict.what || 'Pagina' };
    }
    return null;
  };

  const verdictFor = (url, ctx = {}) => {
    for (const guard of guards) {
      try {
        const verdict = normalize(guard(url, ctx));
        if (verdict) return verdict;
      } catch (e) {
        console.warn('[Lume] errore in una regola', e);
      }
    }
    return null;
  };

  const leaveTo = (verdict) => {
    const destination = verdict.to === 'back' ? lastAllowed : verdict.to;
    console.log('[Lume] bloccato:', verdict.what, '→', destination);
    post({ type: 'blocked', what: verdict.what, to: destination });
    location.replace(destination);
  };

  const routeChanged = () => {
    lastHref = location.href;
    lastAllowed = location.href;
    markPath();
    for (const fn of routeListeners) {
      try { fn(location); } catch (e) { console.warn('[Lume] errore onRoute', e); }
    }
  };

  // Le web app cambiano pagina con history.pushState senza ricaricare:
  // lo intercettiamo PRIMA che avvenga.
  for (const method of ['pushState', 'replaceState']) {
    const original = history[method];
    history[method] = function (state, title, url) {
      if (url != null) {
        const target = new URL(url, location.href);
        if (target.pathname !== location.pathname) {
          const verdict = verdictFor(target);
          if (verdict) { leaveTo(verdict); return; }
        }
      }
      const result = original.apply(this, arguments);
      if (location.href !== lastHref) routeChanged();
      return result;
    };
  }

  // Tasto indietro/avanti e qualsiasi altro cambio sfuggito.
  const checkCurrent = () => {
    if (location.href === lastHref) return;
    const verdict = verdictFor(new URL(location.href));
    if (verdict) leaveTo(verdict); else routeChanged();
  };
  addEventListener('popstate', checkCurrent);
  setInterval(checkCurrent, 700);

  // ---------- CSS persistente ----------
  let cssText = '';
  let styleEl = null;
  const ensureStyle = () => {
    if (!cssText) return;
    const parent = document.head || document.documentElement;
    if (!parent) return;
    if (!styleEl) {
      styleEl = document.createElement('style');
      styleEl.id = 'lume-style';
    }
    if (styleEl.textContent !== cssText) styleEl.textContent = cssText;
    if (!styleEl.isConnected) parent.appendChild(styleEl);
  };

  const addStyle = (css) => { cssText += '\n' + css; ensureStyle(); };

  // ---------- Conteggio degli elementi nascosti ----------
  // Un solo messaggio per giro di sweep, e solo se qualcosa è stato nascosto davvero.
  // Il CSS non si conta: non sappiamo quanti elementi colpisce.
  let hiddenCount = 0;
  let inSweep = false;
  let flushQueued = false;
  const flushHidden = () => {
    flushQueued = false;
    if (hiddenCount > 0) post({ type: 'hidden', count: hiddenCount });
    hiddenCount = 0;
  };

  // ---------- Osservatore del DOM ----------
  // Instagram & co. cambiano il DOM decine di volte al secondo: gli sweep si raggruppano.
  // Il primo giro dopo una pausa parte al frame successivo, quelli dopo al massimo ogni SWEEP_GAP ms.
  const SWEEP_GAP = 200;
  let scheduled = false;
  let lastRun = -Infinity;
  const runSweeps = () => {
    scheduled = false;
    lastRun = Date.now();
    ensureStyle();
    markPath();
    inSweep = true;
    for (const fn of sweeps) {
      try { fn(); } catch (e) { console.warn('[Lume] errore sweep', e); }
    }
    inSweep = false;
    flushHidden();
  };
  const observer = new MutationObserver(() => {
    if (scheduled) return;
    scheduled = true;
    const wait = lastRun + SWEEP_GAP - Date.now();
    if (wait <= 0) requestAnimationFrame(runSweeps);
    else setTimeout(runSweeps, wait);
  });

  // ---------- Ogni elemento una volta (o poche) ----------
  // Rileggere tutto il testo di ogni post a ogni giro è ciò che rende lenta la pagina.
  // Qui ogni elemento passa una volta; se cresce (es. l'etichetta "Sponsorizzato" arriva dopo)
  // ripassa, ma al massimo `recheck` volte. La "taglia" è il numero di discendenti: costa poco.
  const sizes = new WeakMap();
  // I pulsanti ▶︎ di Lume non contano: non sono contenuto del sito.
  const sizeOf = (el) => (el.getElementsByTagName ? el.getElementsByTagName('*').length : 0) -
    (el.querySelectorAll ? el.querySelectorAll('[data-lume-badge]').length : 0);
  const each = (selector, fn, opts = {}) => {
    const key = opts.key || 'seen';
    const prop = 'lume' + key[0].toUpperCase() + key.slice(1);
    const max = 1 + Math.max(0, opts.recheck || 0);
    for (const el of document.querySelectorAll(selector)) {
      if (el.dataset.lumeHidden) continue;
      const mark = el.dataset[prop];
      if (mark === 'done') continue;
      const visits = Number(mark) || 0;
      const size = sizeOf(el);
      if (visits > 0 && size <= (sizes.get(el) || 0)) continue;   // non è cresciuto: niente da rileggere
      sizes.set(el, size);
      el.dataset[prop] = String(visits + 1);
      let finished = false;
      try { finished = fn(el, visits) === true; } catch (e) { console.warn('[Lume] errore each', e); }
      if (finished || visits + 1 >= max) el.dataset[prop] = 'done';
    }
  };

  // ---------- Video fermi finché non li tocchi ----------
  // Nel feed i video (reel compresi) non partono da soli: sembrano foto, con un pulsante ▶︎.
  // Un tocco sul pulsante o sul video lo fa partire lì, come un video normale, e ferma gli altri.
  // Tre difese: play() rifiutato, evento "play" (autoplay del browser) fermato, preload='none'.
  const calmScopes = [];
  const allowed = new Set();
  const badges = new WeakMap();   // video → pulsante
  const badgeVideo = new WeakMap(); // pulsante → video
  let realPlay = null;

  const calmScopeOf = (el) => {
    if (!el || el.tagName !== 'VIDEO' || !el.closest) return null;
    for (const s of calmScopes) {
      let on = false;
      try { on = s.when(); } catch (e) { on = false; }
      if (!on) continue;
      const scope = el.closest(s.selector);
      if (scope) return scope;
    }
    return null;
  };
  const isCalm = (video) => !allowed.has(video) && !!calmScopeOf(video);

  const refreshBadge = (video) => {
    const badge = badges.get(video);
    if (badge) badge.setAttribute('data-lume-on', (!allowed.has(video) && video.paused) ? '1' : '0');
  };

  const startVideo = (video) => {
    for (const other of [...allowed]) {
      if (other === video) continue;
      allowed.delete(other);
      try { other.pause(); } catch (e) { /* niente */ }
      refreshBadge(other);
    }
    allowed.add(video);
    video.dataset.lumeCalm = 'play';
    try { if (video.preload === 'none') video.preload = 'auto'; } catch (e) { /* niente */ }
    try {
      const r = (realPlay || video.play).call(video);
      if (r && typeof r.catch === 'function') r.catch(() => {});
    } catch (e) { /* niente */ }
    refreshBadge(video);
  };

  const calmVideo = (video) => {
    if (video.dataset.lumeCalm) {
      // Il sito ha ridisegnato il contenitore e ha tolto il pulsante: lo rimettiamo.
      const badge = badges.get(video);
      if (badge && !badge.isConnected && video.parentElement) video.parentElement.appendChild(badge);
      return;
    }
    video.dataset.lumeCalm = 'fermo';
    try {
      video.autoplay = false;
      video.removeAttribute('autoplay');
      // Senza copertina un video con preload='none' resterebbe nero: lo lasciamo solo se c'è il poster.
      if (video.getAttribute('poster')) video.preload = 'none';
    } catch (e) { /* niente */ }
    if (!video.paused && !allowed.has(video)) { try { video.pause(); } catch (e) { /* niente */ } }
    const badge = document.createElement('div');
    badge.setAttribute('data-lume-badge', '');
    badge.setAttribute('role', 'button');
    badge.setAttribute('aria-label', 'Riproduci video');
    badge.textContent = '▶︎';
    badges.set(video, badge);
    badgeVideo.set(badge, video);
    for (const type of ['play', 'playing', 'pause', 'ended']) {
      video.addEventListener(type, () => refreshBadge(video));
    }
    if (video.parentElement) video.parentElement.appendChild(badge);
    refreshBadge(video);
  };

  const hitVideo = (video, e, target) => {
    if (target === video) return true;
    if (typeof e.clientX !== 'number' || !video.getBoundingClientRect) return false;
    const r = video.getBoundingClientRect();
    return r.width > 0 && e.clientX >= r.left && e.clientX <= r.right && e.clientY >= r.top && e.clientY <= r.bottom;
  };

  const INTERACTIVE = 'button, a, input, label, select, textarea, [role="button"], [role="link"]';

  const onCalmClick = (e) => {
    const target = e && e.target;
    if (!target || !target.closest) return;
    const badge = target.closest('[data-lume-badge]');
    let video = badge ? badgeVideo.get(badge) : null;
    // Un controllo del sito sopra il video (audio, persone taggate, frecce del carosello) deve
    // funzionare: lo lasciamo passare. Un link che avvolge tutto il video invece no: quello è il video.
    const control = !badge && target.closest(INTERACTIVE);
    if (!video) {
      for (const s of calmScopes) {
        const scope = target.closest(s.selector);
        if (!scope) continue;
        for (const v of scope.querySelectorAll('video')) {
          if (control && !control.contains(v)) continue;
          if (isCalm(v) && hitVideo(v, e, target)) { video = v; break; }
        }
        if (video) break;
      }
    }
    if (!video || allowed.has(video)) return;
    // Il tocco serve a far partire il video: non deve arrivare al sito (che aprirebbe il post).
    e.preventDefault && e.preventDefault();
    e.stopPropagation && e.stopPropagation();
    startVideo(video);
  };

  const installCalm = () => {
    const Media = window.HTMLMediaElement;
    if (Media && Media.prototype && typeof Media.prototype.play === 'function') {
      realPlay = Media.prototype.play;
      Media.prototype.play = function () {
        if (!isCalm(this)) return realPlay.apply(this, arguments);
        refreshBadge(this);
        const msg = 'Lume: il video parte solo con un tocco';
        const err = typeof DOMException === 'function'
          ? new DOMException(msg, 'NotAllowedError')
          : Object.assign(new Error(msg), { name: 'NotAllowedError' });
        return Promise.reject(err);
      };
    }
    // L'attributo autoplay non passa da play(): lo fermiamo quando parte.
    // "play" non risale il DOM, ma in fase di cattura arriva comunque al document.
    document.addEventListener('play', (e) => {
      const video = e && e.target;
      if (video && isCalm(video)) { try { video.pause(); } catch (err) { /* niente */ } refreshBadge(video); }
    }, true);
    addEventListener('click', onCalmClick, true);
    addStyle(`
    [data-lume-badge] {
      position: absolute; inset: 0; margin: auto; width: 56px; height: 56px; z-index: 2;
      display: flex; align-items: center; justify-content: center; box-sizing: border-box;
      padding-left: 4px; border-radius: 50%; background: rgba(245, 166, 35, 0.92); color: #fff;
      font: 600 22px/1 -apple-system, system-ui, sans-serif; box-shadow: 0 2px 10px rgba(0, 0, 0, 0.25);
      pointer-events: auto; cursor: pointer; -webkit-tap-highlight-color: transparent;
    }
    [data-lume-badge][data-lume-on="0"] { display: none !important; }
    `);
    sweeps.push(() => {
      for (const s of calmScopes) {
        let on = false;
        try { on = s.when(); } catch (e) { on = false; }
        if (!on) continue;
        const sel = s.selector.split(',').map((x) => x.trim() + ' video').join(', ');
        for (const video of document.querySelectorAll(sel)) calmVideo(video);
      }
    });
  };

  const calmVideos = (selector, opts = {}) => {
    if (!calmScopes.length) installCalm();
    calmScopes.push({ selector, when: typeof opts.when === 'function' ? opts.when : () => true });
  };

  window.Lume = {
    config,
    platform: config.platform || null,
    post,
    unsupported,
    tappedRecently: (ms = 1500) => Date.now() - lastTap < ms,
    // Come tappedRecently, ma "consuma" il tocco: vale per una sola apertura.
    consumeTap: (ms = 1500) => {
      const recent = Date.now() - lastTap < ms;
      lastTap = 0;
      return recent;
    },
    guard: (fn) => { guards.push(fn); },
    onRoute: (fn) => { routeListeners.push(fn); },
    sweep: (fn) => { sweeps.push(fn); },
    addStyle: (css) => addStyle(css),
    each,
    calmVideos,
    hide: (el, reason) => {
      if (!el || el.dataset.lumeHidden) return;
      // Un contenitore e il post al suo interno sono un solo contenuto: si conta una volta.
      const nested = (el.parentElement && el.parentElement.closest('[data-lume-hidden]')) ||
        (el.querySelector && el.querySelector('[data-lume-hidden]'));
      el.dataset.lumeHidden = reason || 'lume';
      el.style.setProperty('display', 'none', 'important');
      if (!nested) hiddenCount++;
      // Nascosto fuori da uno sweep: il messaggio parte comunque, raggruppato.
      if (!inSweep && !flushQueued) { flushQueued = true; Promise.resolve().then(flushHidden); }
    },
  };

  // ---------- Avvio ----------
  // In microtask: parte dopo che lo script della piattaforma (nello stesso blocco)
  // ha registrato le sue regole.
  Promise.resolve().then(() => {
    const verdict = verdictFor(new URL(location.href), { initial: true });
    if (verdict && verdict.to !== 'back') {
      console.log('[Lume] bloccato:', verdict.what, '→', verdict.to);
      post({ type: 'blocked', what: verdict.what, to: verdict.to });
      location.replace(verdict.to);
      return;
    }
    routeChanged();
    const start = () => {
      observer.observe(document.documentElement, { childList: true, subtree: true });
      runSweeps();
    };
    if (document.documentElement) start();
    else document.addEventListener('DOMContentLoaded', start, { once: true });
  });
})();

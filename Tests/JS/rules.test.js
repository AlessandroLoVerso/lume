// Test delle regole di Scripts/*.js in un ambiente finto (niente browser, niente dipendenze).
// Uso, dalla cartella del progetto: node Tests/JS/rules.test.js
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const assert = require('assert');

const dir = path.join(__dirname, '../../Scripts');
const read = (n) => fs.readFileSync(path.join(dir, n + '.js'), 'utf8');

// ---------- Mini DOM ----------
// Abbastanza per gli script: albero, attributi, dataset, textContent, querySelector(All),
// closest e matches con selettori semplici (tag, [attr], [attr="v"], ^= *= $=, :not(...),
// discendenti, liste con la virgola). Selettori non supportati (es. :has) → errore.
const camel = (s) => s.replace(/-([a-z])/g, (_, c) => c.toUpperCase());

class El {
  constructor(tag, attrs = {}) {
    this.tagName = tag.toUpperCase();
    this.attrs = { ...attrs };
    this.dataset = {};
    this.children = [];
    this.parent = null;
    this.text = '';
    this.clicked = 0;
    this.styles = {};
    this.style = { setProperty: (k, v) => { this.styles[k] = v; } };
    this.listeners = {};
    this.textReads = 0;
  }
  setAttribute(name, v) {
    if (name.startsWith('data-')) this.dataset[camel(name.slice(5))] = String(v);
    else this.attrs[name] = String(v);
  }
  removeAttribute(name) {
    if (name.startsWith('data-')) delete this.dataset[camel(name.slice(5))];
    delete this.attrs[name];
  }
  addEventListener(type, fn) { (this.listeners[type] ||= []).push(fn); }
  getElementsByTagName(tag) {
    return this.descendants().filter((c) => !c.isText && (tag === '*' || c.tagName === tag.toUpperCase()));
  }
  // Rettangolo finto per i tocchi "sopra il video": h('video', { rect: [x, y, w, h] }).
  getBoundingClientRect() {
    const [left, top, width, height] = this.attrs.rect || [0, 0, 0, 0];
    return { left, top, width, height, right: left + width, bottom: top + height };
  }
  getAttribute(name) {
    if (name.startsWith('data-')) {
      const v = this.dataset[camel(name.slice(5))];
      if (v !== undefined) return v;
    }
    return name in this.attrs ? String(this.attrs[name]) : null;
  }
  get id() { return this.getAttribute('id'); }
  set id(v) { this.attrs.id = v; }
  get parentElement() { return this.parent; }
  contains(node) { for (let n = node; n; n = n.parent) if (n === this) return true; return false; }
  appendChild(child) { child.parent = this; this.children.push(child); return child; }
  append(...kids) { for (const k of kids) this.appendChild(typeof k === 'string' ? text(k) : k); return this; }
  get textContent() { this.textReads++; return this.text + this.children.map((c) => c.textContent).join(''); }
  set textContent(v) { this.text = v; this.children = []; }
  get isConnected() {
    let n = this;
    while (n.parent) n = n.parent;
    return n.tagName === 'HTML';
  }
  click() { this.clicked++; }
  descendants() { return this.children.flatMap((c) => [c, ...c.descendants()]); }
  matches(sel) { return parseList(sel).some((chain) => matchChain(this, chain)); }
  querySelectorAll(sel) {
    const list = parseList(sel);
    return this.descendants().filter((el) => list.some((chain) => matchChain(el, chain)));
  }
  querySelector(sel) { return this.querySelectorAll(sel)[0] || null; }
  closest(sel) {
    for (let n = this; n; n = n.parent) if (n.matches(sel)) return n;
    return null;
  }
}
// Nodo di testo: un elemento senza tag che non viene mai selezionato.
const text = (s) => { const t = new El('#text'); t.text = s; t.isText = true; return t; };
const h = (tag, attrs = {}, ...kids) => new El(tag, attrs).append(...kids);

const splitTop = (s, sep) => {
  const out = []; let depth = 0, quote = null, cur = '';
  for (const ch of s) {
    if (quote) { if (ch === quote) quote = null; cur += ch; continue; }
    if (ch === '"' || ch === "'") quote = ch;
    else if (ch === '[' || ch === '(') depth++;
    else if (ch === ']' || ch === ')') depth--;
    if (depth === 0 && sep.test(ch)) { if (cur.trim()) out.push(cur.trim()); cur = ''; continue; }
    cur += ch;
  }
  if (cur.trim()) out.push(cur.trim());
  return out;
};
const parseCompound = (s) => {
  const m = s.match(/^([a-zA-Z][\w-]*|\*)?(.*)$/);
  const parts = { tag: m[1] && m[1] !== '*' ? m[1].toUpperCase() : null, attrs: [], nots: [] };
  let rest = m[2];
  while (rest) {
    let a;
    if ((a = rest.match(/^\[\s*([\w-]+)\s*(?:([~^$*|]?=)\s*(?:"([^"]*)"|'([^']*)'|([^\]\s]+)))?\s*\]/))) {
      parts.attrs.push({ name: a[1], op: a[2], value: a[3] ?? a[4] ?? a[5] });
      rest = rest.slice(a[0].length);
    } else if ((a = rest.match(/^:not\((.*?)\)(?=$|[[:])/))) {
      parts.nots.push(parseCompound(a[1]));
      rest = rest.slice(a[0].length);
    } else {
      throw new Error('selettore non supportato dal finto DOM: ' + s);
    }
  }
  return parts;
};
const parseList = (sel) => splitTop(sel, /,/).map((c) => splitTop(c, /\s/).map(parseCompound));
const matchCompound = (el, c) => {
  if (el.isText) return false;
  if (c.tag && el.tagName !== c.tag) return false;
  for (const { name, op, value } of c.attrs) {
    const v = el.getAttribute(name);
    if (v === null) return false;
    if (!op) continue;
    if (op === '=' && v !== value) return false;
    if (op === '^=' && !v.startsWith(value)) return false;
    if (op === '$=' && !v.endsWith(value)) return false;
    if (op === '*=' && !v.includes(value)) return false;
  }
  return !c.nots.some((n) => matchCompound(el, n));
};
const matchChain = (el, chain) => {
  if (!matchCompound(el, chain[chain.length - 1])) return false;
  let i = chain.length - 2;
  for (let n = el.parent; n && i >= 0; n = n.parent) if (matchCompound(n, chain[i])) i--;
  return i < 0;
};

// ---------- Ambiente finto ----------
function makeEnv(startUrl, config = {}, { bridge = 'ios', storage = new Map() } = {}) {
  const listeners = {};
  const docListeners = {};
  const replaced = [];
  const messages = [];
  const events = [];                          // messaggi e redirect nell'ordine in cui avvengono
  // Copia via JSON, come fa WKWebView (e così gli oggetti appartengono a questo contesto).
  const record = (m) => { const copy = JSON.parse(JSON.stringify(m)); messages.push(copy); events.push(['post', copy.type]); };
  const frames = [];
  let observerFn = null;
  // Orologio e timer finti: il tempo passa solo con env.advance(ms).
  const clock = { t: Date.now() };
  const timers = [];
  class FakeDate extends Date { static now() { return clock.t; } }
  const runFrames = () => { while (frames.length) frames.shift()(); };
  const advance = (ms) => {
    const end = clock.t + ms;
    for (;;) {
      timers.sort((a, b) => a.at - b.at);
      const next = timers[0];
      if (!next || next.at > end) break;
      timers.shift();
      clock.t = Math.max(clock.t, next.at);
      next.fn();
      runFrames();
    }
    clock.t = end;
    runFrames();
  };
  let url = new URL(startUrl);
  const location = {
    get href() { return url.href; },
    get pathname() { return url.pathname; },
    get search() { return url.search; },
    get hostname() { return url.hostname; },
    replace(to) { replaced.push(to); events.push(['replace', to]); url = new URL(to, url.href); },
  };
  const history = {
    pushState(_s, _t, to) { url = new URL(to, url.href); },
    replaceState(_s, _t, to) { url = new URL(to, url.href); },
  };
  const html = new El('html');
  const head = html.appendChild(new El('head'));
  const body = html.appendChild(new El('body'));
  // Video finto: play/pause, eventi "play"/"pause" (prima la cattura sul document, poi il video).
  class Media extends El {
    constructor(tag, attrs = {}) {
      super(tag, attrs);
      this.paused = true;
      this.plays = 0;
      this.preload = attrs.preload || 'auto';
      this.autoplay = 'autoplay' in attrs;
    }
    fire(type) {
      const ev = { type, target: this };
      (docListeners[type] || []).filter((l) => l.opts === true).forEach((l) => l.fn(ev));
      (this.listeners[type] || []).forEach((fn) => fn(ev));
    }
    play() { this.paused = false; this.plays++; this.fire('play'); return Promise.resolve(); }
    pause() { if (!this.paused) { this.paused = true; this.fire('pause'); } }
  }
  const make = (tag, attrs) => (tag === 'video' ? new Media(tag, attrs) : new El(tag, attrs));
  const sessionStorage = {
    getItem: (k) => (storage.has(k) ? storage.get(k) : null),
    setItem: (k, v) => { storage.set(k, String(v)); },
    removeItem: (k) => { storage.delete(k); },
  };
  const document = {
    documentElement: html, head, body,
    hidden: true, visibilityState: 'hidden',
    createElement: (tag) => make(tag),
    querySelectorAll: (sel) => html.querySelectorAll(sel),
    querySelector: (sel) => html.querySelector(sel),
    addEventListener: (type, fn, opts) => { (docListeners[type] ||= []).push({ fn, opts }); },
  };
  const ctx = {
    location, history, document, URL, JSON, console: { log() {}, warn: console.warn },
    Promise, Date: FakeDate, HTMLMediaElement: Media, sessionStorage,
    addEventListener: (type, fn, opts) => { (listeners[type] ||= []).push({ fn, opts }); },
    setInterval() {},
    setTimeout: (fn, ms = 0) => { const t = { at: clock.t + ms, fn }; timers.push(t); return t; },
    clearTimeout: (t) => { const i = timers.indexOf(t); if (i >= 0) timers.splice(i, 1); },
    requestAnimationFrame: (fn) => { frames.push(fn); },
    MutationObserver: class { constructor(fn) { observerFn = fn; } observe() {} },
  };
  ctx.window = ctx;
  if (bridge === 'ios') ctx.webkit = { messageHandlers: { lume: { postMessage: record } } };
  if (bridge === 'android') ctx.LumeAndroid = { postMessage: (s) => record(JSON.parse(s)) };
  vm.createContext(ctx);
  const env = {
    ctx, replaced, messages, events, location, document, body, listeners, docListeners, storage, advance, runFrames,
    // Elemento di questo ambiente (i <video> sono HTMLMediaElement finti con play/pause).
    el: (tag, attrs = {}, ...kids) => make(tag, attrs).append(...kids),
    // Un tocco su un elemento: passa dagli ascoltatori "click" di window come un evento vero.
    click(target, extra = {}) {
      const ev = { target, prevented: false, stopped: false, ...extra,
        preventDefault() { ev.prevented = true; }, stopPropagation() { ev.stopped = true; } };
      (listeners.click || []).forEach((l) => l.fn(ev));
      return ev;
    },
    load(platform) {
      const cfg = { platform, ...config };
      vm.runInContext(`window.__LUME__ = ${JSON.stringify(cfg)};\n${read('common')}\n${read(platform)}`, ctx);
    },
    tap() { (listeners.click || []).forEach((l) => l.fn()); },
    push(to) { ctx.history.pushState(null, '', to); },
    // Tasto indietro: l'indirizzo cambia senza pushState, poi arriva "popstate".
    back(to) { url = new URL(to, url.href); (listeners.popstate || []).forEach((l) => l.fn()); },
    // Simula una modifica del DOM: l'osservatore pianifica uno sweep (al frame dopo, o al più
    // tardi dopo 200 ms se ce n'è appena stato uno) e lasciamo passare quel tempo.
    notify() { observerFn && observerFn([]); },
    mutate() { env.notify(); runFrames(); advance(200); },
    css() { return head.querySelector('style').textContent; },
    // true se una regola del CSS iniettato nasconde l'elemento (selettori non supportati ignorati).
    cssHides(el) {
      const rules = env.css().replace(/\/\*[\s\S]*?\*\//g, '').split('}');
      for (const rule of rules) {
        const [selectors, decl] = rule.split('{');
        if (!decl || !/display:\s*none/.test(decl)) continue;
        for (const s of splitTop(selectors, /,/)) {
          let ok = false;
          try { ok = el.matches(s.replace(/^html\[data-lume-path="([^"]+)"\]\s*/, (m, k) =>
            html.dataset.lumePath === k ? '' : '__mai__ ')); } catch (e) { continue; }
          if (ok) return true;
        }
      }
      return false;
    },
    hidden: (el) => !!el.dataset.lumeHidden,
  };
  return env;
}
const tick = () => new Promise((r) => setTimeout(r, 0));
const blocked = (e) => e.messages.filter((m) => m.type === 'blocked');

const tests = [];
const test = (name, fn) => tests.push([name, fn]);

// ---------- Instagram ----------
test('IG: /reels/ al primo caricamento → inbox', async () => {
  const e = makeEnv('https://www.instagram.com/reels/'); e.load('instagram'); await tick();
  assert.deepStrictEqual(e.replaced, ['/direct/inbox/']);
});
test('IG: link diretto a un reel singolo → aperto come post (/p/ID/, ReelPost)', async () => {
  for (const p of ['/reel/ABC/', '/reel/ABC', '/reels/ABC/']) {
    const e = makeEnv('https://www.instagram.com' + p); e.load('instagram'); await tick();
    assert.deepStrictEqual(e.messages, [{ type: 'blocked', what: 'ReelPost', to: '/p/ABC/' }], p);
    assert.deepStrictEqual(e.replaced, ['/p/ABC/'], p);
  }
});
test('IG: reel toccato in chat → post normale; scorrendo al successivo → torna alla chat', async () => {
  const e = makeEnv('https://www.instagram.com/direct/t/123/'); e.load('instagram'); await tick();
  e.tap(); e.push('/reel/AAA/');
  assert.strictEqual(e.location.pathname, '/p/AAA/');
  assert.deepStrictEqual(e.replaced, ['/p/AAA/']);
  e.push('/reel/BBB/');                       // nessun tocco: è uno scorrimento
  assert.deepStrictEqual(e.replaced, ['/p/AAA/', '/direct/t/123/']);
  assert.deepStrictEqual(blocked(e).map((m) => m.what), ['ReelPost', 'Reel']);
});
test('IG: il tocco vale per una sola apertura', async () => {
  const e = makeEnv('https://www.instagram.com/direct/t/9/'); e.load('instagram'); await tick();
  e.tap(); e.push('/reel/A/'); e.push('/reel/B/');
  assert.deepStrictEqual(e.replaced, ['/p/A/', '/direct/t/9/']);
});
test('IG: anti-rimbalzo — Instagram torna da /p/ID a /reel/ID: consentito una volta', async () => {
  const storage = new Map();                  // sessionStorage condiviso tra le "ricariche"
  const a = makeEnv('https://www.instagram.com/direct/t/1/', {}, { storage }); a.load('instagram'); await tick();
  a.tap(); a.push('/reel/R1/');
  assert.deepStrictEqual(a.replaced, ['/p/R1/']);
  // La pagina si ricarica su /p/R1/ e Instagram ci rimanda (senza tocco) a /reel/R1/.
  const b = makeEnv('https://www.instagram.com/p/R1/', {}, { storage }); b.load('instagram'); await tick();
  b.push('/reel/R1/');
  assert.deepStrictEqual(b.replaced, []);
  // Da lì, scorrere a un altro reel riporta alla chat di prima (non al post convertito).
  b.push('/reel/R2/');
  assert.deepStrictEqual(blocked(b), [{ type: 'blocked', what: 'Reel', to: '/direct/t/1/' }]);
  // Redirect del server: la pagina riparte direttamente da /reel/ID → consentito, niente giro infinito.
  const c = makeEnv('https://www.instagram.com/direct/t/2/', {}, { storage }); c.load('instagram'); await tick();
  c.tap(); c.push('/reel/R3/');
  const d = makeEnv('https://www.instagram.com/reel/R3/', {}, { storage }); d.load('instagram'); await tick();
  assert.deepStrictEqual(d.replaced, []);
});
test('IG: anti-rimbalzo vale solo ~5 s (da un\'altra pagina si converte di nuovo)', async () => {
  const e = makeEnv('https://www.instagram.com/direct/t/1/'); e.load('instagram'); await tick();
  e.tap(); e.push('/reel/Z/');
  e.advance(6000);
  e.push('/direct/t/1/');
  e.tap(); e.push('/reel/Z/');
  assert.deepStrictEqual(e.replaced, ['/p/Z/', '/p/Z/']);
});
test('IG: rimbalzo dopo una conversione fatta dall\'app (link da fuori): niente giro in tondo', async () => {
  // L'app ha già caricato /p/Q/ al posto di /reel/Q/; Instagram rimanda al reel senza tocco.
  const e = makeEnv('https://www.instagram.com/p/Q/'); e.load('instagram'); await tick();
  e.push('/reel/Q/');
  assert.deepStrictEqual(e.replaced, [], 'il rimbalzo passa');
  // Scorrendo al reel successivo non si torna al post (che rimbalzerebbe ancora), ma ai messaggi.
  e.push('/reel/R/');
  assert.deepStrictEqual(e.replaced, ['/direct/inbox/']);
});
test('IG: Esplora → solo ricerca', async () => {
  const e = makeEnv('https://www.instagram.com/'); e.load('instagram'); await tick();
  e.push('/explore/');
  assert.deepStrictEqual(e.replaced, ['/explore/search/']);
});
test('IG: /explore/search/ consentito', async () => {
  const e = makeEnv('https://www.instagram.com/'); e.load('instagram'); await tick();
  e.push('/explore/search/');
  assert.deepStrictEqual(e.replaced, []);
});
test('IG: profilo e messaggi consentiti', async () => {
  const e = makeEnv('https://www.instagram.com/'); e.load('instagram'); await tick();
  e.push('/someuser/'); e.push('/direct/inbox/');
  assert.deepStrictEqual(e.replaced, []);
});
test('IG: messaggi "blocked" con what Reel / Esplora, prima del redirect', async () => {
  const e = makeEnv('https://www.instagram.com/reels/'); e.load('instagram'); await tick();
  assert.deepStrictEqual(e.messages, [{ type: 'blocked', what: 'Reel', to: '/direct/inbox/' }]);
  assert.deepStrictEqual(e.events, [['post', 'blocked'], ['replace', '/direct/inbox/']]);
  const f = makeEnv('https://www.instagram.com/direct/t/1/'); f.load('instagram'); await tick();
  f.push('/reel/X/');
  f.push('/explore/');
  assert.deepStrictEqual(blocked(f), [
    { type: 'blocked', what: 'Reel', to: '/direct/t/1/' },
    { type: 'blocked', what: 'Esplora', to: '/explore/search/' },
  ]);
  assert.deepStrictEqual(f.events.map((x) => x[0]), ['post', 'replace', 'post', 'replace']);
});
test('IG: nasconde dirette, negozio e post sponsorizzati', async () => {
  const e = makeEnv('https://www.instagram.com/'); e.load('instagram'); await tick();
  for (const href of ['/live/abc/', '/shop', '/shop/', '/shop/xyz/', '/shop?ref=tab', '/shopping/xyz/', '/someuser/live/']) {
    assert.ok(e.cssHides(h('a', { href })), href);
  }
  // Un profilo che inizia per "shop" non è il negozio.
  for (const href of ['/someuser/', '/shopify/', '/shop.anna/p/ABC/']) {
    assert.ok(!e.cssHides(h('a', { href })), href);
  }
  const ad = h('article', {}, h('span', {}, 'Sponsorizzato'));
  const ok = h('article', {}, h('span', {}, 'ciao'));
  e.body.append(ad, ok); e.mutate();
  assert.ok(e.hidden(ad)); assert.ok(!e.hidden(ok));
});

test('IG: i post con un reel restano; suggeriti e sponsorizzati no (anche se l\'etichetta arriva dopo)', async () => {
  const e = makeEnv('https://www.instagram.com/'); e.load('instagram'); await tick();
  const reel = h('article', {}, h('header', {}, 'amico'), h('a', { href: '/reel/R/' }, 'video'));
  const late = h('article', {}, h('header', {}, 'brand'));
  const sugg = h('article', {}, h('header', {}, 'Suggested for you'));
  e.body.append(reel, late, sugg); e.mutate();
  assert.ok(!e.hidden(reel)); assert.ok(!e.hidden(late)); assert.ok(e.hidden(sugg));
  late.children[0].append(h('span', {}, 'Sponsored'));    // l'etichetta compare dopo
  e.mutate();
  assert.ok(e.hidden(late)); assert.ok(!e.hidden(reel));
});
test('IG: il testo dei post si legge poco (solo quando cresce, al massimo 4 volte per post)', async () => {
  const e = makeEnv('https://www.instagram.com/'); e.load('instagram'); await tick();
  const caption = h('div', {}, 'una didascalia lunghissima');
  const post = h('article', {}, h('header', {}, 'amico'), caption);
  e.body.append(post); e.mutate();
  for (let i = 0; i < 10; i++) { e.mutate(); }              // il post non cambia: nessuna rilettura
  assert.strictEqual(caption.textReads, 1, 'letto una volta sola');
  const bare = h('article', {}, h('span', {}, 'senza intestazione'));
  e.body.append(bare);
  for (let i = 0; i < 10; i++) { bare.append(h('div', {}, 'commento ' + i)); e.mutate(); }   // cresce sempre
  assert.ok(bare.textReads <= 4, 'letture: ' + bare.textReads);
  assert.strictEqual(bare.dataset.lumeSeen, 'done');
});
test('IG: "Sponsorizzato" fuori dall\'intestazione viene trovato lo stesso', async () => {
  const e = makeEnv('https://www.instagram.com/'); e.load('instagram'); await tick();
  const post = h('article', {}, h('header', {}, 'marchio'), h('div', {}, h('span', {}, 'Sponsorizzato')));
  e.body.append(post); e.mutate();
  assert.ok(e.hidden(post));
});
test('IG: un pulsante del sito sopra il video (audio) funziona e non fa partire il video', async () => {
  const e = makeEnv('https://www.instagram.com/'); e.load('instagram'); await tick();
  const v = e.el('video', { poster: 'p.jpg', rect: [0, 100, 300, 300] });
  const mute = h('button', { 'aria-label': 'Audio' });
  const post = h('article', {}, h('header', {}, 'amico'), h('div', {}, v, mute));
  e.body.append(post); e.mutate();
  const ev = e.click(mute, { clientX: 280, clientY: 380 });
  assert.ok(!ev.prevented && !ev.stopped, 'il tocco arriva a Instagram');
  assert.ok(v.paused); assert.strictEqual(v.plays, 0);
});
test('IG: il ▶︎ di Lume non consuma le riletture del post', async () => {
  const e = makeEnv('https://www.instagram.com/'); e.load('instagram'); await tick();
  const v = e.el('video', { poster: 'p.jpg', rect: [0, 0, 300, 300] });
  const post = h('article', {}, h('header', {}, 'amico'), h('div', {}, v));
  e.body.append(post); e.mutate(); e.mutate(); e.mutate();
  assert.notStrictEqual(post.dataset.lumeSeen, 'done', 'il pulsante non conta come crescita');
});
test('IG: reel nel feed fermi con ▶︎; partono al tocco e fermano gli altri', async () => {
  const e = makeEnv('https://www.instagram.com/'); e.load('instagram'); await tick();
  const v1 = e.el('video', { autoplay: '', poster: 'p.jpg', rect: [0, 100, 300, 300] });
  const v2 = e.el('video', { rect: [0, 600, 300, 300] });
  const box1 = h('div', {}, v1);
  const a1 = h('article', {}, h('header', {}, 'amico'), box1);
  const a2 = h('article', {}, h('header', {}, 'altro'), h('div', {}, v2));
  e.body.append(a1, a2); e.mutate();
  // Fermi, senza autoplay; preload='none' solo se c'è la copertina (senza resterebbe nero).
  assert.strictEqual(v1.autoplay, false); assert.strictEqual(v1.getAttribute('autoplay'), null);
  assert.strictEqual(v1.preload, 'none'); assert.strictEqual(v2.preload, 'auto');
  const badge = box1.querySelector('[data-lume-badge]');
  assert.ok(badge, 'pulsante ▶︎ sul video');
  assert.strictEqual(badge.getAttribute('data-lume-on'), '1');
  assert.ok(e.css().includes('[data-lume-badge]') && /pointer-events:\s*auto/.test(e.css()));
  // Il sito prova a farlo partire: rifiutato.
  let refused = null;
  await v1.play().catch((err) => { refused = err.name; });
  assert.strictEqual(refused, 'NotAllowedError'); assert.ok(v1.paused); assert.strictEqual(v1.plays, 0);
  // Autoplay del browser (non passa da play()): fermato appena parte.
  v2.paused = false; v2.fire('play');
  assert.ok(v2.paused);
  // Tocco sul pulsante: parte, il pulsante sparisce, il tocco non arriva a Instagram.
  const ev = e.click(badge);
  assert.ok(ev.stopped && ev.prevented);
  assert.strictEqual(v1.plays, 1); assert.ok(!v1.paused);
  assert.strictEqual(badge.getAttribute('data-lume-on'), '0');
  await v1.play();                             // ora il sito può farlo ripartire
  assert.strictEqual(v1.plays, 2);
  // Tocco sull'area del secondo video (sopra c'è un livello del sito): parte e ferma il primo.
  const overlay = h('div', {}); a2.append(overlay);
  e.click(overlay, { clientX: 50, clientY: 700 });
  assert.ok(!v2.paused); assert.ok(v1.paused);
  assert.strictEqual(badge.getAttribute('data-lume-on'), '1');
  // Un tocco altrove nel post (es. "mi piace") non fa partire niente.
  const v3 = e.el('video', { rect: [0, 1000, 300, 300] });
  const like = h('button', {});
  e.body.append(h('article', {}, h('div', {}, v3), like)); e.mutate();
  const off = e.click(like, { clientX: 10, clientY: 50 });
  assert.ok(v3.paused && !off.stopped);
});
test('IG: video normali su post, storie e messaggi', async () => {
  const p = makeEnv('https://www.instagram.com/p/ABC/'); p.load('instagram'); await tick();
  const v = p.el('video', { autoplay: '' });
  p.body.append(h('article', {}, h('div', {}, v))); p.mutate();
  await v.play();
  assert.strictEqual(v.plays, 1); assert.ok(!v.querySelector('[data-lume-badge]') && !v.parent.querySelector('[data-lume-badge]'));
  const s = makeEnv('https://www.instagram.com/stories/amico/1/'); s.load('instagram'); await tick();
  const sv = s.el('video'); s.body.append(h('section', {}, sv)); s.mutate();
  await sv.play(); assert.strictEqual(sv.plays, 1);
  // Home, ma il video non è in un post del feed (es. storie in cima): normale.
  const hm = makeEnv('https://www.instagram.com/'); hm.load('instagram'); await tick();
  const top = hm.el('video'); hm.body.append(h('div', {}, top)); hm.mutate();
  await top.play(); assert.strictEqual(top.plays, 1);
});

// ---------- YouTube ----------
test('YT: /shorts/ID al primo caricamento → /watch?v=ID', async () => {
  const e = makeEnv('https://m.youtube.com/shorts/xyz123'); e.load('youtube'); await tick();
  assert.deepStrictEqual(e.replaced, ['/watch?v=xyz123']);
});
test('YT: pushState verso /shorts/ID → /watch?v=ID', async () => {
  const e = makeEnv('https://m.youtube.com/'); e.load('youtube'); await tick();
  e.push('/shorts/abc');
  assert.deepStrictEqual(e.replaced, ['/watch?v=abc']);
});
test('YT: tab Shorts di un canale → pagina del canale', async () => {
  const e = makeEnv('https://m.youtube.com/'); e.load('youtube'); await tick();
  e.push('/@canale/shorts');
  assert.deepStrictEqual(e.replaced, ['/@canale']);
});
test('YT: /watch consentito', async () => {
  const e = makeEnv('https://m.youtube.com/'); e.load('youtube'); await tick();
  e.push('/watch?v=abc');
  assert.deepStrictEqual(e.replaced, []);
});
test('YT: what Short / Shorts', async () => {
  const e = makeEnv('https://m.youtube.com/'); e.load('youtube'); await tick();
  e.push('/shorts/abc');
  e.push('/@canale/shorts');
  assert.deepStrictEqual(blocked(e).map((m) => [m.what, m.to]), [['Short', '/watch?v=abc'], ['Shorts', '/@canale']]);
});
test('YT: nasconde le pubblicità', async () => {
  const e = makeEnv('https://m.youtube.com/'); e.load('youtube'); await tick();
  for (const tag of ['ytm-promoted-sparkles-web-renderer', 'ytm-promoted-video-renderer',
    'ytm-companion-ad-renderer', 'ad-slot-renderer', 'ytm-ad-slot-renderer']) {
    assert.ok(e.cssHides(h(tag)), tag);
  }
  assert.ok(!e.cssHides(h('ytm-video-with-context-renderer')));
});
test('YT: audio in background (predefinito) → pagina sempre visibile', async () => {
  const e = makeEnv('https://m.youtube.com/'); e.load('youtube'); await tick();
  assert.strictEqual(e.document.hidden, false);
  assert.strictEqual(e.document.visibilityState, 'visible');
  for (const type of ['visibilitychange', 'webkitvisibilitychange']) {
    const l = (e.listeners[type] || [])[0];
    assert.ok(l && l.opts === true, 'ascoltatore in cattura su window per ' + type);
    let stopped = false;
    l.fn({ stopImmediatePropagation: () => { stopped = true; } });
    assert.ok(stopped);
  }
});
test('YT: backgroundAudio false → visibilità intatta', async () => {
  const e = makeEnv('https://m.youtube.com/', { backgroundAudio: false }); e.load('youtube'); await tick();
  assert.strictEqual(e.document.hidden, true);
  assert.ok(!e.listeners.visibilitychange);
});

// ---------- Ponte con l'app (common.js) ----------
test('Sweep raggruppati: il primo subito, poi al massimo uno ogni 200 ms', async () => {
  const e = makeEnv('https://example.test/'); e.load('youtube'); await tick();
  let runs = 0;
  e.ctx.Lume.sweep(() => { runs++; });
  e.advance(1000);
  for (let i = 0; i < 20; i++) e.notify();    // tante modifiche nello stesso istante
  e.runFrames();
  assert.strictEqual(runs, 1, 'il primo giro parte al frame dopo');
  for (let i = 0; i < 20; i++) e.notify();    // il sito continua a cambiare
  e.runFrames(); e.advance(150);
  assert.strictEqual(runs, 1, 'non prima di 200 ms');
  e.advance(50);
  assert.strictEqual(runs, 2);
  e.advance(5000);
  assert.strictEqual(runs, 2, 'senza modifiche niente giri');
});
test('Lume.each: una volta per elemento, poi solo se cresce e al massimo recheck volte', async () => {
  const e = makeEnv('https://example.test/'); e.load('youtube'); await tick();
  const seen = [];
  const run = () => e.ctx.Lume.each('section', (el, visit) => { seen.push([el.attrs.id, visit]); return el.attrs.id === 'stop'; }, { recheck: 2 });
  const a = h('section', { id: 'a' });
  const stop = h('section', { id: 'stop' });
  e.body.append(a, stop);
  run(); run();                               // la seconda volta niente: non sono cambiati
  assert.deepStrictEqual(seen, [['a', 0], ['stop', 0]]);
  for (let i = 0; i < 5; i++) { a.append(h('span')); stop.append(h('span')); run(); }
  assert.deepStrictEqual(seen, [['a', 0], ['stop', 0], ['a', 1], ['a', 2]]);
  assert.strictEqual(a.dataset.lumeSeen, 'done'); assert.strictEqual(stop.dataset.lumeSeen, 'done');
  // Chiave diversa: contatore indipendente.
  e.ctx.Lume.each('section', () => {}, { key: 'altro' });
  assert.strictEqual(a.dataset.lumeAltro, 'done');
});
test('Ponte: Lume.platform e messaggio "hidden" unico per giro di sweep', async () => {
  const e = makeEnv('https://www.instagram.com/'); e.load('instagram'); await tick();
  assert.strictEqual(e.ctx.Lume.platform, 'instagram');
  e.messages.length = 0;
  e.body.append(h('article', {}, 'Sponsored'), h('article', {}, 'Suggeriti per te'), h('article', {}, 'normale'));
  e.mutate();
  assert.deepStrictEqual(e.messages, [{ type: 'hidden', count: 2 }]);
  e.mutate();                                 // niente di nuovo: nessun messaggio
  assert.strictEqual(e.messages.length, 1);
});
test('Ponte: guard che restituisce una stringa → what "Pagina"; "back" → ultima pagina consentita', async () => {
  const e = makeEnv('https://example.test/a'); e.load('youtube'); await tick();
  e.ctx.Lume.guard((u) => u.pathname === '/vietato' ? '/altrove' : u.pathname === '/indietro' ? 'back' : null);
  e.push('/vietato');
  e.push('/b');
  e.push('/indietro');
  assert.deepStrictEqual(blocked(e), [
    { type: 'blocked', what: 'Pagina', to: '/altrove' },
    { type: 'blocked', what: 'Pagina', to: 'https://example.test/b' },
  ]);
});
test('Ponte: fallback Android e nessun ponte senza errori', async () => {
  const a = makeEnv('https://m.youtube.com/shorts/q', {}, { bridge: 'android' }); a.load('youtube'); await tick();
  assert.deepStrictEqual(a.messages, [{ type: 'blocked', what: 'Short', to: '/watch?v=q' }]);
  const n = makeEnv('https://m.youtube.com/shorts/q', {}, { bridge: 'none' }); n.load('youtube'); await tick();
  assert.deepStrictEqual(n.replaced, ['/watch?v=q']);
  n.ctx.Lume.post({ type: 'x' });             // non deve lanciare
});
test('Ponte: Lume.unsupported() manda il messaggio una sola volta', async () => {
  const e = makeEnv('https://m.youtube.com/'); e.load('youtube'); await tick();
  e.ctx.Lume.unsupported(); e.ctx.Lume.unsupported();
  assert.deepStrictEqual(e.messages, [{ type: 'unsupported' }]);
});

test('Ponte: "blocked" anche col tasto indietro (popstate)', async () => {
  const e = makeEnv('https://www.instagram.com/direct/t/7/'); e.load('instagram'); await tick();
  e.back('/reels/');
  assert.deepStrictEqual(e.events, [['post', 'blocked'], ['replace', '/direct/t/7/']]);
  assert.deepStrictEqual(e.messages, [{ type: 'blocked', what: 'Reel', to: '/direct/t/7/' }]);
});

// ---------- X ----------
test('X: /explore/tabs/* → /explore (Tendenze); /explore e /home consentiti', async () => {
  const e = makeEnv('https://x.com/explore/tabs/for-you'); e.load('x'); await tick();
  assert.deepStrictEqual(e.messages, [{ type: 'blocked', what: 'Tendenze', to: '/explore' }]);
  const f = makeEnv('https://twitter.com/home'); f.load('x'); await tick();
  f.push('/explore'); f.push('/home'); f.push('/explore/tabs/trending');
  assert.deepStrictEqual(f.replaced, ['/explore']);
});
const homeTabs = (firstSelected) => {
  const t1 = h('a', { role: 'tab', 'aria-selected': String(firstSelected) }, 'Per te');
  const t2 = h('a', { role: 'tab', 'aria-selected': String(!firstSelected) }, 'Seguiti');
  return { t1, t2, list: h('div', { 'data-testid': 'primaryColumn' }, h('div', { role: 'tablist' }, t1, t2)) };
};
test('X: home passa a "Seguiti" una volta per pagina', async () => {
  const e = makeEnv('https://x.com/home'); e.load('x'); await tick();
  const { t2, list } = homeTabs(true);
  e.body.append(list); e.mutate();
  assert.strictEqual(t2.clicked, 1);
  e.mutate();                                 // stessa pagina: niente secondo clic
  assert.strictEqual(t2.clicked, 1);
  e.push('/notifications'); e.push('/home'); e.mutate();
  assert.strictEqual(t2.clicked, 2);
});
test('X: "Seguiti" già scelto o followingOnly false → nessun clic', async () => {
  const e = makeEnv('https://x.com/home'); e.load('x'); await tick();
  const a = homeTabs(false); e.body.append(a.list); e.mutate();
  assert.strictEqual(a.t2.clicked, 0);
  const f = makeEnv('https://x.com/home', { followingOnly: false }); f.load('x'); await tick();
  const b = homeTabs(true); f.body.append(b.list); f.mutate();
  assert.strictEqual(b.t2.clicked, 0);
});
test('X: nasconde tendenze, chi seguire, Grok e post sponsorizzati', async () => {
  const e = makeEnv('https://mobile.twitter.com/home'); e.load('x'); await tick();
  assert.ok(e.cssHides(h('div', { 'data-testid': 'trend' })));
  assert.ok(e.cssHides(h('section', { 'aria-label': 'Timeline: Trending now' })));
  assert.ok(e.cssHides(h('div', { 'aria-label': 'Tendenze per te' })));
  assert.ok(e.cssHides(h('aside', { 'aria-label': 'Who to follow' })));
  assert.ok(e.cssHides(h('aside', { 'aria-label': 'Chi seguire' })));
  assert.ok(e.cssHides(h('a', { href: '/i/grok' })));
  assert.ok(e.cssHides(h('a', { href: '/i/grok?conversation=1' })));
  assert.ok(!e.cssHides(h('a', { href: '/i/bookmarks' })));
  const tracked = h('article', {}, h('div', { 'data-testid': 'placementTracking' }));
  const cell = h('div', { 'data-testid': 'cellInnerDiv' }, tracked);
  const labelled = h('article', {}, h('span', {}, 'Ad'));
  const italian = h('article', {}, h('span', {}, 'Sponsorizzato'));
  const normal = h('article', {}, h('span', {}, 'Ad hoc: un post che parla di Promoted content'));
  e.body.append(cell, labelled, italian, normal); e.mutate();
  assert.ok(e.hidden(cell)); assert.ok(e.hidden(labelled)); assert.ok(e.hidden(italian));
  assert.ok(!e.hidden(normal));
});

// ---------- Reddit ----------
test('Reddit: /r/popular e /r/all → / (Popolari), anche con sottopercorso', async () => {
  for (const p of ['/r/popular', '/r/popular/', '/r/all/', '/r/all/top/', '/r/popular/hot/?geo=IT']) {
    const e = makeEnv('https://www.reddit.com' + p); e.load('reddit'); await tick();
    assert.deepStrictEqual(e.messages, [{ type: 'blocked', what: 'Popolari', to: '/' }], p);
  }
  const e = makeEnv('https://reddit.com/'); e.load('reddit'); await tick();
  e.push('/r/allergies/'); e.push('/r/swift/'); e.push('/r/all');
  assert.deepStrictEqual(e.replaced, ['/']);
});
test('Reddit: hidePopular false → popolari consentiti', async () => {
  const e = makeEnv('https://www.reddit.com/r/popular/', { hidePopular: false }); e.load('reddit'); await tick();
  assert.deepStrictEqual(e.replaced, []);
  assert.ok(!e.cssHides(h('a', { href: '/r/popular/' })));
});
test('Reddit: nasconde link a popolari, pubblicità e consigli', async () => {
  const e = makeEnv('https://www.reddit.com/'); e.load('reddit'); await tick();
  for (const href of ['/r/popular/', '/r/all', '/r/all/', 'https://www.reddit.com/r/popular/']) {
    assert.ok(e.cssHides(h('a', { href })), href);
  }
  assert.ok(!e.cssHides(h('a', { href: '/r/allergies/' })));
  assert.ok(e.cssHides(h('shreddit-ad-post')));
  assert.ok(e.cssHides(h('shreddit-comments-page-ad')));
  assert.ok(e.cssHides(h('shreddit-post', { promoted: '' })));
  assert.ok(e.cssHides(h('community-recommendation')));
  assert.ok(e.cssHides(h('div', { slot: 'trending-carousel' })));
  assert.ok(!e.cssHides(h('shreddit-post')));
  const promo = h('shreddit-post', {}, h('span', {}, 'Promoted'));
  const normal = h('shreddit-post', {}, h('span', {}, 'Promoted by mods: new rules'));
  const recs = h('shreddit-gallery-carousel');
  const gallery = h('shreddit-gallery-carousel');
  e.body.append(promo, normal, recs, h('shreddit-post', {}, gallery)); e.mutate();
  assert.ok(e.hidden(promo)); assert.ok(!e.hidden(normal));
  assert.ok(e.hidden(recs)); assert.ok(!e.hidden(gallery));
});

test('Reddit: un post promosso dentro un article conta una volta sola', async () => {
  const e = makeEnv('https://www.reddit.com/'); e.load('reddit'); await tick();
  const post = h('shreddit-post', {}, h('span', {}, 'Promoted'));
  const wrapper = h('article', {}, post);
  e.body.append(wrapper); e.mutate();
  assert.ok(e.hidden(post) || e.hidden(wrapper));
  assert.deepStrictEqual(e.messages.filter((m) => m.type === 'hidden'), [{ type: 'hidden', count: 1 }]);
});

// ---------- Facebook ----------
test('FB: /watch → / (Video); /reels/ → ultima pagina (Reels)', async () => {
  const e = makeEnv('https://m.facebook.com/watch/'); e.load('facebook'); await tick();
  assert.deepStrictEqual(e.messages, [{ type: 'blocked', what: 'Video', to: '/' }]);
  const r = makeEnv('https://www.facebook.com/reels/'); r.load('facebook'); await tick();
  assert.deepStrictEqual(r.messages, [{ type: 'blocked', what: 'Reels', to: '/' }]);
  const f = makeEnv('https://www.facebook.com/groups/1/'); f.load('facebook'); await tick();
  f.push('/reels'); f.push('/watch?v=1'); f.push('/watchlist');
  assert.deepStrictEqual(blocked(f).map((m) => [m.what, m.to]), [['Reels', '/groups/1/'], ['Video', '/']]);
});
test('FB: reel singolo come Instagram (link diretto sì, tocco sì una volta, scorrimento no)', async () => {
  const d = makeEnv('https://m.facebook.com/reel/123'); d.load('facebook'); await tick();
  assert.deepStrictEqual(d.replaced, []);
  const e = makeEnv('https://m.facebook.com/messages/t/5/'); e.load('facebook'); await tick();
  e.tap(); e.push('/reel/AAA');
  assert.deepStrictEqual(e.replaced, []);
  e.push('/reel/BBB');
  assert.deepStrictEqual(blocked(e), [{ type: 'blocked', what: 'Reel', to: '/messages/t/5/' }]);
});
test('FB: nasconde link a Watch/Reels e sponsorizzati (non i reel nel feed); hideFeed', async () => {
  const e = makeEnv('https://www.facebook.com/'); e.load('facebook'); await tick();
  for (const href of ['/watch/', '/watch', '/reels/', 'https://www.facebook.com/watch/?ref=tab',
    'https://www.facebook.com/watch', 'https://www.facebook.com/watch?v=1',
    'https://www.facebook.com/reels', 'https://www.facebook.com/reels/', 'https://www.facebook.com/reels?ref=tab']) {
    assert.ok(e.cssHides(h('a', { href })), href);
  }
  // Una pagina che inizia per "watch" o "reels" non è Watch né il feed dei Reels.
  for (const href of ['/watchlist', 'https://www.facebook.com/watchesofrome', 'https://www.facebook.com/reelsfanpage']) {
    assert.ok(!e.cssHides(h('a', { href })), href);
  }
  assert.ok(!e.cssHides(h('div', { role: 'feed' })));
  const reel = h('div', { role: 'article' }, h('a', { href: '/reel/9' }));
  const ad = h('div', { role: 'article' }, h('span', {}, 'Sponsorizzato'));
  const ok = h('div', { role: 'article' }, h('span', {}, 'Un post normale'));
  e.body.append(reel, ad, ok); e.mutate();
  assert.ok(!e.hidden(reel), 'i reel nel feed restano (fermi)');
  assert.ok(e.hidden(ad)); assert.ok(!e.hidden(ok));
  const f = makeEnv('https://m.facebook.com/', { hideFeed: true }); f.load('facebook'); await tick();
  assert.ok(f.cssHides(h('div', { role: 'feed' })));
});

test('FB: video e reel nel feed fermi, partono al tocco; reel singolo aperto normale', async () => {
  const e = makeEnv('https://m.facebook.com/'); e.load('facebook'); await tick();
  const v = e.el('video', { autoplay: '' });
  const box = h('div', {}, v);
  const unit = h('div', { role: 'article' }, h('a', { href: '/reel/9' }), box);
  e.body.append(unit); e.mutate();
  assert.ok(!e.hidden(unit));
  let refused = false;
  await v.play().catch(() => { refused = true; });
  assert.ok(refused && v.paused);
  e.click(box.querySelector('[data-lume-badge]'));
  assert.ok(!v.paused); assert.strictEqual(v.plays, 1);
  const r = makeEnv('https://m.facebook.com/reel/123'); r.load('facebook'); await tick();
  const rv = r.el('video'); r.body.append(h('div', { role: 'article' }, rv)); r.mutate();
  await rv.play(); assert.strictEqual(rv.plays, 1);
});

// ---------- Snapchat ----------
test('Snapchat: /spotlight → web.snapchat.com (Spotlight)', async () => {
  const e = makeEnv('https://www.snapchat.com/spotlight/abc'); e.load('snapchat'); await tick();
  assert.deepStrictEqual(e.messages, [{ type: 'blocked', what: 'Spotlight', to: 'https://web.snapchat.com/' }]);
  const f = makeEnv('https://web.snapchat.com/'); f.load('snapchat'); await tick();
  f.push('/spotlight'); f.push('/spotlightish');
  assert.deepStrictEqual(f.replaced, ['https://web.snapchat.com/']);
});
test('Snapchat: nasconde Spotlight, Discover e storie pubbliche', async () => {
  const e = makeEnv('https://www.snapchat.com/'); e.load('snapchat'); await tick();
  for (const href of ['/spotlight', 'https://www.snapchat.com/discover', 'https://story.snapchat.com/p/x']) {
    assert.ok(e.cssHides(h('a', { href })), href);
  }
  assert.ok(!e.cssHides(h('a', { href: 'https://web.snapchat.com/' })));
});
test('Snapchat: browser non supportato → "unsupported" una sola volta', async () => {
  const e = makeEnv('https://web.snapchat.com/'); e.load('snapchat'); await tick();
  assert.deepStrictEqual(e.messages, []);
  e.body.append(h('p', {}, 'Sorry, this browser isn\'t supported.')); e.mutate(); e.mutate();
  assert.deepStrictEqual(e.messages, [{ type: 'unsupported' }]);
  const p = makeEnv('https://accounts.snapchat.com/unsupported-browser'); p.load('snapchat'); await tick();
  assert.deepStrictEqual(p.messages, [{ type: 'unsupported' }]);
  const i = makeEnv('https://web.snapchat.com/'); i.load('snapchat'); await tick();
  i.body.append(h('div', {}, 'Browser non supportato')); i.mutate();
  assert.deepStrictEqual(i.messages, [{ type: 'unsupported' }]);
});

(async () => {
  let failed = 0;
  for (const [name, fn] of tests) {
    try { await fn(); console.log('ok  ', name); }
    catch (err) { failed++; console.log('FAIL', name, '\n     ', err.message); }
  }
  console.log(`\n${tests.length - failed}/${tests.length} passati`);
  process.exit(failed ? 1 : 0);
})();

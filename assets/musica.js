/* Música ambiente do site: baixinha, em loop, com botão para desligar.
   - O navegador só libera som depois do primeiro toque/clique do visitante.
   - Com a música tocando, os links do site abrem numa camada (iframe) por cima desta página,
     assim ela não para na troca de página. O endereço e o "voltar" continuam normais.
     Sem música, os links funcionam do jeito comum.
   Página nova no site? Inclua este script nela e o endereço em PAGINAS. */
(() => {
  const PAGINAS = ['/', '/produtos.html', '/sobre.html', '/suporte.html', '/termos.html', '/privacidade.html', '/plugins/', '/lista/', '/telas/',
    '/hamps/', '/flux/', '/auvora/', '/audiox/', '/nexus-airshare/', '/nexus-cockpit/', '/nexus-drum-trigger/', '/nexus-drum-tuner/', '/nexus-player/', '/nexus-tuner/'];
  const limpa = p => p.replace(/index\.html$/, '');
  let mae = null; try { if (parent !== window && parent.__nexusSom) mae = parent.__nexusSom; } catch (e) {}

  /* ---------- botão ---------- */
  let b = document.getElementById('snd'); // a página inicial já tem o botão de som no menu
  if (!b) {
    const st = document.createElement('style');
    st.textContent = '#snd{position:fixed;right:16px;bottom:calc(16px + env(safe-area-inset-bottom,0px));z-index:60;width:46px;height:46px;border-radius:50%;border:1px solid #3a3b40;background:#141518e6;cursor:pointer;display:flex;align-items:center;justify-content:center;gap:3px;padding:0}#snd:hover{border-color:#E8BE8A}#snd:focus-visible{outline:2px solid #E8BE8A;outline-offset:3px}#snd i{width:2px;height:5px;background:#a7a39b}#snd[aria-pressed=true] i{background:#E8BE8A;animation:nxeq .7s ease-in-out infinite alternate}#snd i:nth-child(2){animation-delay:-.3s!important}#snd i:nth-child(3){animation-delay:-.5s!important}#snd i:nth-child(4){animation-delay:-.15s!important}@keyframes nxeq{to{height:20px}}html.still #snd[aria-pressed=true] i{height:14px}';
    document.head.append(st);
    b = document.createElement('button');
    b.id = 'snd'; b.type = 'button'; b.innerHTML = '<i></i><i></i><i></i><i></i>';
    document.body.append(b);
  }
  const mostra = v => {
    b.setAttribute('aria-pressed', v);
    b.setAttribute('aria-label', 'Música do site'); b.title = v ? 'Desligar a música' : 'Ligar a música';
    dispatchEvent(new CustomEvent('nexus-som', { detail: v }));
  };

  const som = mae || criaSom();
  if (mae) mae.pronta(window, mostra); else som.ouve(mostra);
  b.addEventListener('click', () => som.alterna());

  /* ---------- primeiro toque: qualquer mexida tenta ligar ---------- */
  let ult = 0;
  const FORTES = ['touchend', 'pointerup', 'mousedown', 'click', 'keydown']; // estes o navegador costuma aceitar
  const GE = [...FORTES, 'touchstart', 'pointerdown', 'wheel', 'scroll'];
  const gesto = e => {
    if (!som.quer() || som.toca()) return;
    if (e.target instanceof Node && b.contains(e.target)) return;
    const n = performance.now();
    if (!FORTES.includes(e.type) && n - ult < 400) return;
    ult = n; som.liga();
  };
  GE.forEach(g => addEventListener(g, gesto, { capture: true, passive: true }));

  /* ---------- links ---------- */
  addEventListener('click', e => {
    if (e.defaultPrevented || e.button || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
    const a = e.target.closest && e.target.closest('a[href]');
    if (!a || a.hasAttribute('download') || (a.target && a.target !== '_self')) return;
    const u = new URL(a.href, location.href);
    if (!/^https?:$/.test(u.protocol)) return;
    if (u.origin === location.origin && u.pathname === location.pathname && u.search === location.search && u.hash) return; // âncora da própria página
    const nossa = u.origin === location.origin && PAGINAS.includes(limpa(u.pathname));
    if (!mae && !(nossa && som.toca())) return; // sem música: navegação comum
    e.preventDefault();
    if (nossa) som.vai(u.href); else som.sai(u.href);
  });

  /* ---------- dono do som (só existe na página de cima) ---------- */
  function criaSom() {
    const ler = (s, k) => { try { return s.getItem(k); } catch (e) { return null; } };
    const gravar = (s, k, v) => { try { s.setItem(k, v); } catch (e) {} };
    const a = new Audio();
    a.loop = true; a.preload = 'none'; a.src = '/assets/musica.mp3?v=3';
    let quer = ler(localStorage, 'nexus-musica') !== '0', pos = +ler(sessionStorage, 'nexus-musica-pos') || 0, ligada = false, avisa = () => {};
    a.addEventListener('loadedmetadata', () => { if (pos && pos < a.duration) a.currentTime = pos; pos = 0; });
    const estado = v => { ligada = v; try { avisa(v); } catch (e) {} };
    const liga = () => a.play().then(() => { if (quer) estado(true); else a.pause(); }).catch(() => {});
    document.addEventListener('visibilitychange', () => {
      if (document.hidden) a.pause(); else if (ligada) a.play().catch(() => estado(false));
    });
    addEventListener('pagehide', () => { if (a.currentTime) gravar(sessionStorage, 'nexus-musica-pos', a.currentTime); });

    /* camada que troca de página */
    let q = null, espera = 0, y = 0;
    const sai = h => { location.href = h; };
    const abre = (h, topo) => {
      y = topo || 0; clearTimeout(espera); espera = setTimeout(() => location.reload(), 9000); // não abriu: carrega do jeito comum
      if (q) { q.contentWindow.location.replace(h); return; }
      q = document.createElement('iframe');
      q.title = 'Nexus Works Digital'; q.allow = 'autoplay; fullscreen; clipboard-write';
      q.style.cssText = 'position:fixed;inset:0;width:100%;height:100%;border:0;z-index:2147483647;background:#0E0F11;opacity:0;pointer-events:none';
      q.src = h; document.body.append(q);
    };
    const pronta = (w, fn) => { // chamado pela página de dentro quando ela carrega
      clearTimeout(espera); avisa = fn; fn(ligada);
      document.title = w.document.title;
      if (q.style.opacity === '0') { // primeira troca: aposenta a página de baixo
        window.requestAnimationFrame = () => 0;
        for (let i = setTimeout(() => {}, 0); i > 0; i--) clearInterval(i);
        [...document.body.children].forEach(n => { if (n !== q) n.remove(); });
        document.documentElement.style.cssText = 'overflow:hidden;height:100%'; document.body.style.cssText = 'overflow:hidden;height:100%;margin:0;background:#0E0F11';
        q.style.opacity = '1'; q.style.pointerEvents = '';
      }
      const t = y; y = 0;
      if (t) { const r = () => w.scrollTo({ top: t, behavior: 'instant' }); r(); w.addEventListener('load', r, { once: true }); }
      q.focus({ preventScroll: true });
    };
    const vai = h => {
      const w = q ? q.contentWindow : window;
      history.replaceState({ nx: 1, y: Math.round(w.scrollY) }, '');
      history.pushState({ nx: 1, y: 0 }, '', h); abre(h);
    };
    addEventListener('popstate', e => { if (q && e.state && e.state.nx) abre(location.href, e.state.y); });
    const api = window.__nexusSom = {
      quer: () => quer, toca: () => ligada, liga, pronta, vai, sai, ouve: f => { avisa = f; f(ligada); },
      alterna: () => { quer = !ligada; gravar(localStorage, 'nexus-musica', quer ? '1' : '0'); if (quer) liga(); else { a.pause(); estado(false); } }
    };
    if (quer) liga();
    return api;
  }
})();

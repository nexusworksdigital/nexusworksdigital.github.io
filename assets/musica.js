/* Música ambiente do site: baixinha, em loop, com botão para desligar.
   O navegador só libera som depois do primeiro toque/clique do visitante. */
(() => {
  const ler = (s, k) => { try { return s.getItem(k); } catch (e) { return null; } };
  const gravar = (s, k, v) => { try { s.setItem(k, v); } catch (e) {} };
  const a = new Audio();
  a.loop = true; a.preload = 'none'; a.src = '/assets/musica.mp3?v=2';
  let quer = ler(localStorage, 'nexus-musica') !== '0', pos = +ler(sessionStorage, 'nexus-musica-pos') || 0;
  a.addEventListener('loadedmetadata', () => { if (pos && pos < a.duration) a.currentTime = pos; pos = 0; });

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
  const toca = () => a.play().then(() => { if (!quer) return a.pause(); mostra(true); solta(); }).catch(() => {});
  // qualquer mexida tenta ligar: toque, clique, tecla, roda do mouse, rolagem
  let ult = 0;
  const FORTES = ['touchend', 'pointerup', 'mousedown', 'click', 'keydown']; // estes o navegador costuma aceitar
  const gesto = e => {
    if (!quer || (e.target instanceof Node && b.contains(e.target))) return;
    const n = performance.now();
    if (!FORTES.includes(e.type) && n - ult < 400) return;
    ult = n; toca();
  };
  const GE = [...FORTES, 'touchstart', 'pointerdown', 'wheel', 'scroll'];
  const solta = () => GE.forEach(g => removeEventListener(g, gesto, true));
  GE.forEach(g => addEventListener(g, gesto, { capture: true, passive: true }));
  mostra(false);
  if (quer) toca();
  b.addEventListener('click', () => {
    const liga = a.paused;
    quer = liga; gravar(localStorage, 'nexus-musica', liga ? '1' : '0');
    if (liga) toca(); else { a.pause(); mostra(false); solta(); }
  });
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) a.pause(); else if (quer && b.getAttribute('aria-pressed') === 'true') a.play().catch(() => mostra(false));
  });
  addEventListener('pagehide', () => { if (a.currentTime) gravar(sessionStorage, 'nexus-musica-pos', a.currentTime); });
})();

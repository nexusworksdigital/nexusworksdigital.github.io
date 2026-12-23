/* Quem pede menos movimento no sistema vê o site parado, mas pode ligar as animações aqui */
(() => {
  const pede = matchMedia('(prefers-reduced-motion:reduce)').matches;
  let ligou = false;
  try { ligou = localStorage.getItem('nexus-movimento') === '1'; } catch (e) {}
  if (pede && !ligou) document.documentElement.classList.add('still');
  if (!pede) return;
  addEventListener('DOMContentLoaded', () => {
    const b = document.createElement('button');
    b.type = 'button';
    b.textContent = ligou ? 'Desligar animações' : 'Ligar animações';
    b.style.cssText = 'position:fixed;left:20px;bottom:20px;z-index:60;min-height:48px;padding:0 22px;border-radius:999px;cursor:pointer;font:600 16px "Inter Tight",system-ui,sans-serif;' +
      (ligou ? 'background:#0E0F11d9;color:#F3F1EC;border:1px solid #ffffff4d;font-size:14px;min-height:44px' : 'background:#fff;color:#141414;border:0;box-shadow:0 10px 30px #0009');
    b.onclick = () => {
      try { ligou ? localStorage.removeItem('nexus-movimento') : localStorage.setItem('nexus-movimento', '1'); } catch (e) {}
      location.reload();
    };
    document.body.append(b);
  });
})();

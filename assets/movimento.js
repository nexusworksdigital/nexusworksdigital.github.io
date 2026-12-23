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
    // desligado: chama atenção no menu; ligado: fica discreto no rodapé
    b.style.cssText = 'flex:none;cursor:pointer;white-space:nowrap;background:none;' + (ligou
      ? 'border:0;padding:6px 0;color:#A7A39B;font:400 15px "Inter Tight",system-ui,sans-serif;text-decoration:underline;text-underline-offset:4px'
      : 'border:1px solid #E8BE8A;border-radius:999px;padding:0 16px;height:38px;align-self:center;color:#E8BE8A;font:600 15px "Inter Tight",system-ui,sans-serif');
    b.onclick = () => {
      try { ligou ? localStorage.removeItem('nexus-movimento') : localStorage.setItem('nexus-movimento', '1'); } catch (e) {}
      location.reload();
    };
    if (ligou) (document.querySelector('footer .wrap>div:last-child') || document.querySelector('footer') || document.body).append(b);
    else (document.querySelector('header nav') || document.body).prepend(b);
  });
})();

/* Movimento das páginas Produtos e NWD Plugins */
(() => {
  const still = matchMedia('(prefers-reduced-motion:reduce)').matches;
  const cl = (v, a, b) => Math.min(b, Math.max(a, v)), hd = document.querySelector('header');
  const fotos = [...document.querySelectorAll('.pg-produtos .foto')];
  const pilha = document.querySelector('.pilha'), camadas = pilha ? [...pilha.children] : [];
  let ly = scrollY, mx = 0, my = 0, rx = 0, ry = 0;

  if (still) { // sem movimento: só a posição final das camadas
    camadas.forEach((m, i) => { m.style.transform = `translate3d(${[0, 9, 16][i]}%,${[0, 26, 52][i]}%,0)`; m.style.zIndex = i; });
  } else {
    addEventListener('pointermove', e => { if (e.pointerType === 'mouse') { mx = e.clientX / innerWidth - .5; my = e.clientY / innerHeight - .5; } }, { passive: true });
    const tick = () => {
      const y = scrollY, H = innerHeight;
      if (Math.abs(y - ly) > 6) { hd.classList.toggle('up', y > ly && y > 200); ly = y; }
      fotos.forEach(f => {
        const r = f.getBoundingClientRect();
        if (r.top < H && r.bottom > 0) f.style.setProperty('--py', -14 * cl((r.top + r.height) / (H + r.height), 0, 1) + '%');
      });
      if (pilha) {
        const r = pilha.getBoundingClientRect();
        if (r.bottom > 0 && r.top < H) {
          rx += (my * -10 - rx) * .07; ry += (mx * 16 - ry) * .07;
          const s = cl(y / H, 0, 1); // as telas se afastam conforme a página rola
          camadas.forEach((m, i) => {
            m.style.zIndex = 3 - i;
            m.style.transform = `rotateX(${8 + rx}deg) rotateY(${-16 + ry}deg) translate3d(${i * 8 + ry * i * .25}%,${22 - i * (14 + s * 16)}%,${-i * (110 + s * 90)}px)`;
          });
        }
      }
      requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);

    // plugins inclinam na direção do mouse
    if (matchMedia('(hover:hover)').matches) document.querySelectorAll('.pgrid .pc').forEach(c => {
      const im = c.querySelector('img');
      c.addEventListener('pointermove', e => {
        const r = im.getBoundingClientRect();
        im.style.setProperty('--ry', cl((e.clientX - r.left) / r.width - .5, -.5, .5) * 14 + 'deg');
        im.style.setProperty('--rx', cl((e.clientY - r.top) / r.height - .5, -.5, .5) * -10 + 'deg');
      });
      c.addEventListener('pointerleave', () => { im.style.setProperty('--rx', '0deg'); im.style.setProperty('--ry', '0deg'); });
    });
  }
  document.querySelectorAll('.pgrid .pc').forEach((c, i) => c.style.viewTransitionName = 'plugin' + i);
})();

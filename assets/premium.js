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
  // Sobre: o símbolo inclina e a luz corre pelo metal
  const marca = document.querySelector('.pg-sobre .marca');
  if (marca && !still) {
    let a = 0, b = 0, x = 0, y = 0;
    addEventListener('pointermove', e => { if (e.pointerType === 'mouse') { x = e.clientX / innerWidth - .5; y = e.clientY / innerHeight - .5; } }, { passive: true });
    const gira = t => {
      if (scrollY < innerHeight * 1.2) {
        a += (y * -14 - a) * .06; b += (x * 30 - 8 + Math.sin(t * .0006) * 6 - b) * .06;
        marca.style.setProperty('--rx', a + 'deg'); marca.style.setProperty('--ry', b + 'deg');
        marca.style.setProperty('--lz', 100 - (t * .022 % 160) + '%');
      }
      requestAnimationFrame(gira);
    };
    requestAnimationFrame(gira);
  }

  // Formulários: a corda vibra a cada tecla e fica verde quando o envio dá certo
  document.querySelectorAll('#form,#form-suporte').forEach(form => {
    if (still) return;
    form.insertAdjacentHTML('beforeend', '<svg class="corda" viewBox="0 0 400 56" preserveAspectRatio="none" aria-hidden="true"><path d="M0 28H400"/></svg>');
    const p = form.querySelector('.corda path'), msg = form.querySelector('#msg');
    let amp = 0, fase = 0, viva = false;
    const vibra = () => {
      fase += .55; amp *= .955;
      let d = '';
      for (let i = 0; i <= 60; i++) { const u = i / 60; d += (i ? 'L' : 'M') + (u * 400).toFixed(1) + ' ' + (28 + amp * (Math.sin(u * Math.PI * 3) * Math.cos(fase) + .4 * Math.sin(u * Math.PI * 7) * Math.cos(fase * 1.7))).toFixed(2); }
      p.setAttribute('d', d);
      if (amp > .15) requestAnimationFrame(vibra); else { viva = false; p.setAttribute('d', 'M0 28H400'); }
    };
    const toca = f => { amp = Math.min(20, amp + f); if (!viva) { viva = true; requestAnimationFrame(vibra); } };
    form.addEventListener('input', () => toca(6));
    if (msg) new MutationObserver(() => {
      const bom = msg.classList.contains('ok') && !msg.textContent.startsWith('Enviando');
      form.classList.toggle('ok', bom); if (msg.textContent) toca(bom ? 20 : 8);
    }).observe(msg, { childList: true, attributes: true, attributeFilter: ['class'] });
  });

  document.querySelectorAll('.pgrid .pc').forEach((c, i) => c.style.viewTransitionName = 'plugin' + i);
})();

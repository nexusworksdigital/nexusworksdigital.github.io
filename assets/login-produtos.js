/* Aparencia do login de cada programa. Produto novo: copie uma linha e troque logo, cor e textos.
   O programa abre /entrar-pc.html?...&produto=CODIGO e, no fim, /entrou.html?produto=CODIGO.
   forma = largura / altura do logo;  eixo = altura do centro do ponteiro no logo (50% se nao tiver ponteiro). */
export const produtos = {
  "nexus-cockpit": { nome: "Nexus Cockpit", logo: "/assets/login_cockpit.webp", forma: 1.196, eixo: "47%", cor: "#1f9bff", clara: "#7fd4ff",
    antes: "Entre para ligar o seu painel", depois: "Painel ligado", dica: "Agora é só abrir o ETS2 ou o ATS." },
  "nwd-cerebro": { nome: "NWD Cérebro", logo: "/assets/login_nwd.webp", forma: 3.917, eixo: "50%", cor: "#dba645", clara: "#f0cb85",
    antes: "Entre para ligar a mesa", depois: "Mesa ligada", dica: "" },
  "nwd-auvora": { nome: "AUVORA", logo: "/assets/login_auvora.webp", forma: 1.385, eixo: "36%", cor: "#bfa181", clara: "#e2cdb4",
    antes: "Entre para abrir o AUVORA", depois: "AUVORA liberado", dica: "" },
};
export function vestir(codigo) {
  const p = produtos[Object.hasOwn(produtos, codigo) ? codigo : "nexus-cockpit"];
  const raiz = document.documentElement.style;
  raiz.setProperty("--cor", p.cor); raiz.setProperty("--clara", p.clara);
  raiz.setProperty("--forma", p.forma); raiz.setProperty("--eixo", p.eixo);
  const logo = document.getElementById("logo");
  for (const classe of ["apagado", "aceso"]) {
    const img = new Image();
    img.className = classe; img.src = p.logo; img.alt = classe === "aceso" ? p.nome : "";
    logo.append(img);
  }
  return p;
}

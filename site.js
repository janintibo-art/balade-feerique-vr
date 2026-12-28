// Page de Balade féerique VR. Les liens de téléchargement marchent sans ce fichier.
(() => {
  const DEPOT = "janintibo-art/balade-feerique-vr";
  const $ = (s, d = document) => d.querySelector(s);
  const $$ = (s, d = document) => [...d.querySelectorAll(s)];
  const calme = matchMedia("(prefers-reduced-motion: reduce)").matches;

  // --- Le mode (Balade ou Extrême) et l'activité, comme dans le menu du jeu ---
  let mode = "b", genre = "kayak", visible = false;
  const mondes = $$(".monde"), cartes = $$(".carte");
  const son = new Audio(); son.loop = true;
  const taire = () => {
    son.pause();
    $$(".musique").forEach((b) => { b.setAttribute("aria-pressed", "false"); $("span", b).textContent = "Écouter sa musique"; });
  };
  const jouer = () => mondes.forEach((m) => {
    const v = $("video", m);
    if (m.hidden || !visible) return v.pause();
    if (!v.src) { v.src = v.dataset.src; if (calme) v.controls = true; }
    if (!calme) v.play().catch(() => {});
  });
  const montrer = () => {
    document.body.dataset.mode = mode;
    $$("[data-va]").forEach((b) => b.setAttribute("aria-pressed", b.dataset.va === mode));
    mondes.forEach((m) => (m.hidden = m.dataset.mode !== mode || m.dataset.genre !== genre));
    cartes.forEach((c) => { c.setAttribute("aria-pressed", c.dataset.genre === genre); const i = $("img", c); i.src = i.dataset[mode]; });
    jouer();
  };
  $$("[data-va]").forEach((b) => b.addEventListener("click", async () => {
    if (mode === b.dataset.va) return;
    mode = b.dataset.va; taire(); montrer();
    const f = $(".fond.x"), i = $("img", f), s = $("source", f);
    if (mode === "x" && i.dataset.src) {   // le volcan ne se charge qu'à la première bascule
      s.srcset = s.dataset.srcset; i.src = i.dataset.src; delete i.dataset.src;
      try { await i.decode(); } catch {}
      f.classList.add("la");
    }
  }));
  cartes.forEach((c) => c.addEventListener("click", () => { if (genre !== c.dataset.genre) { genre = c.dataset.genre; taire(); montrer(); } }));
  new IntersectionObserver((e) => { visible = e[0].isIntersecting; jouer(); }, { rootMargin: "100px" }).observe($(".scene"));

  $$(".musique").forEach((b) => b.addEventListener("click", () => {
    const joue = b.getAttribute("aria-pressed") === "true";
    taire();
    if (joue) return;
    bande.pause(); son.src = b.dataset.son; son.play().catch(taire);
    b.setAttribute("aria-pressed", "true"); $("span", b).textContent = "Arrêter la musique";
  }));
  const bande = $(".bande");
  bande.addEventListener("play", taire);

  // --- L'appareil du visiteur : le grand bouton télécharge directement ---
  const ua = navigator.userAgent;
  const pour = /OculusBrowser|Quest/i.test(ua) ? "quest" : /Windows/i.test(ua) ? "pc" : "";
  if (pour) {
    const a = $(`[data-pour=${pour}] .bouton`);
    $("#principal").href = a.href; $("#principal").textContent = a.textContent;
    if (pour === "quest") $(".versions").prepend($("[data-pour=quest]"));
  }

  // --- La dernière version, demandée à GitHub à chaque visite ---
  fetch(`https://api.github.com/repos/${DEPOT}/releases/latest`).then((r) => (r.ok ? r.json() : null)).then((v) => {
    if (!v) return;
    v.assets.forEach((f) => {
      const e = $(`[data-taille="${f.name}"]`);
      if (e) e.textContent = `Fichier .${f.name.split(".").pop()}, ${Math.round(f.size / 1e6)} Mo`;
    });
    const quand = new Date(v.published_at).toLocaleDateString("fr-FR", { day: "numeric", month: "long", year: "numeric" });
    $("#etat").textContent = `Version ${v.tag_name.replace(/^v/, "")}, publiée le ${quand}.`;
  }).catch(() => {});
})();

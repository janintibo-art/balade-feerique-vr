// Fabrique tous les sons et musiques du jeu (synthese pure, aucun enregistrement externe).
// node tools/sons.js [nom...]
const fs = require('fs'), path = require('path');
const OUT = path.join(__dirname, '..', 'assets', 'sons');
let seed = 1; const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const R = (a, b) => a + (b - a) * rnd();
function wav(nom, ch, sr, crete = 0.85) {
  const n = ch[0].length; let m = 1e-9; for (const c of ch) for (let i = 0; i < n; i++) m = Math.max(m, Math.abs(c[i]));
  const g = crete / m, b = Buffer.alloc(44 + n * 2 * ch.length);
  b.write('RIFF', 0); b.writeUInt32LE(36 + n * 2 * ch.length, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(ch.length, 22);
  b.writeUInt32LE(sr, 24); b.writeUInt32LE(sr * 2 * ch.length, 28); b.writeUInt16LE(2 * ch.length, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * 2 * ch.length, 40);
  let o = 44; for (let i = 0; i < n; i++) for (const c of ch) { b.writeInt16LE(Math.max(-32767, Math.min(32767, Math.round(c[i] * g * 32767))), o); o += 2; }
  fs.writeFileSync(path.join(OUT, nom + '.wav'), b); console.log(nom, (n / sr).toFixed(1) + ' s', (b.length / 1e6).toFixed(1) + ' Mo');
}
// ---- filtres
function pb(x, f, sr, q = 0.707) { return biq(x, 'lp', f, sr, q); } function ph(x, f, sr, q = 0.707) { return biq(x, 'hp', f, sr, q); } function bp(x, f, sr, q = 1) { return biq(x, 'bp', f, sr, q); }
function biq(x, t, f, sr, q) {
  const w = 2 * Math.PI * f / sr, c = Math.cos(w), a = Math.sin(w) / (2 * q); let b0, b1, b2; const a0 = 1 + a, a1 = -2 * c, a2 = 1 - a;
  if (t == 'lp') { b1 = 1 - c; b0 = b2 = b1 / 2; } else if (t == 'hp') { b1 = -(1 + c); b0 = b2 = -b1 / 2; } else { b0 = a; b1 = 0; b2 = -a; }
  const y = new Float32Array(x.length); let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let i = 0; i < x.length; i++) { const v = (b0 * x[i] + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0; x2 = x1; x1 = x[i]; y2 = y1; y1 = v; y[i] = v; } return y;
}
const bruit = n => { const y = new Float32Array(n); for (let i = 0; i < n; i++) y[i] = rnd() * 2 - 1; return y; };
const mix = (a, b, g = 1) => { for (let i = 0; i < a.length && i < b.length; i++) a[i] += b[i] * g; return a; };
function boucle(x, n) { const y = x.slice(0, n), f = x.length - n; for (let i = 0; i < f; i++) { const k = i / f; y[i] = x[i] * Math.sqrt(k) + x[n + i] * Math.sqrt(1 - k); } return y; }
function bulle(y, sr, t, f, d, a, m = 1.6) { const n = d * sr | 0, o = t * sr | 0; let p = 0; for (let i = 0; i < n && o + i < y.length; i++) { const k = i / n; p += 2 * Math.PI * f * (1 + (m - 1) * k) / sr; y[o + i] += Math.sin(p) * a * Math.sin(Math.PI * Math.min(1, k * 6) / 2) * Math.pow(1 - k, 1.6); } }
// ---- reverberation stereo
function reverb(L, Rr, sr, mixv, dec = 0.84, amort = 0.35) {
  const cs = [1557, 1617, 1491, 1422, 1277, 1356, 1188, 1116], as = [225, 556, 441, 341], n = L.length, out = [new Float32Array(n), new Float32Array(n)];
  for (let ch = 0; ch < 2; ch++) {
    const inp = new Float32Array(n); for (let i = 0; i < n; i++) inp[i] = (L[i] + Rr[i]) * 0.5; let s = new Float32Array(n);
    for (const c of cs) { const l = Math.round((c + ch * 23) * sr / 44100 * 1.6), b = new Float32Array(l); let p = 0, z = 0; for (let i = 0; i < n; i++) { const v = b[p]; z = v * (1 - amort) + z * amort; b[p] = inp[i] + z * dec; s[i] += v * 0.125; if (++p >= l) p = 0; } }
    for (const a of as) { const l = Math.round((a + ch * 23) * sr / 44100), b = new Float32Array(l); let p = 0; for (let i = 0; i < n; i++) { const v = b[p], x = s[i]; b[p] = x + v * 0.5; s[i] = v - x * 0.5; if (++p >= l) p = 0; } }
    const d = ch ? Rr : L; for (let i = 0; i < n; i++) out[ch][i] = d[i] * (1 - mixv * 0.4) + s[i] * mixv;
  } return out;
}
const hz = m => 440 * Math.pow(2, (m - 69) / 12);
// ---- instruments
class Scene {
  constructor(d, sr) { this.sr = sr; this.n = d * sr | 0; this.L = new Float32Array(this.n); this.R = new Float32Array(this.n); }
  add(t, d, pan, fn) { const o = t * this.sr | 0, n = Math.min(d * this.sr | 0, this.n - o), gl = Math.cos((pan + 1) * Math.PI / 4), gr = Math.sin((pan + 1) * Math.PI / 4); for (let i = 0; i < n; i++) { const v = fn(i / this.sr, i / n); this.L[o + i] += v * gl; this.R[o + i] += v * gr; } }
  harpe(t, m, a, pan = 0, doux = 1) { const f = hz(m), d = 3.2, w = 2 * Math.PI * f, H = [1, 0.52, 0.30, 0.16, 0.09, 0.05]; this.add(t, d, pan, (x, k) => { let s = 0; for (let h = 0; h < 6; h++) if (f * (h + 1) < 14000) s += H[h] * Math.exp(-x * (1.1 + h * 1.5 * doux + f / 900)) * Math.sin(w * (h + 1) * (1 + 0.0004 * h * h) * x); return s * a * Math.min(1, x / 0.004) * Math.min(1, (1 - k) * 8); }); }
  celesta(t, m, a, pan = 0) { const w = 2 * Math.PI * hz(m); this.add(t, 2.6, pan, (x, k) => a * Math.min(1, x / 0.002) * Math.min(1, (1 - k) * 8) * (Math.exp(-x * 2.0) * Math.sin(w * x) + 0.35 * Math.exp(-x * 5) * Math.sin(w * 4.0 * x) + 0.12 * Math.exp(-x * 11) * Math.sin(w * 9.2 * x))); }
  marimba(t, m, a, pan = 0) { const w = 2 * Math.PI * hz(m); this.add(t, 1.3, pan, (x, k) => a * Math.min(1, x / 0.003) * Math.min(1, (1 - k) * 6) * (Math.exp(-x * 5) * Math.sin(w * x) + 0.30 * Math.exp(-x * 15) * Math.sin(w * 3.93 * x) + 0.08 * Math.exp(-x * 30) * Math.sin(w * 9.2 * x))); }
  nappe(t, d, ms, a) { ms.forEach((m, q) => { for (let v = 0; v < 3; v++) { const f = hz(m) * (1 + (v - 1) * 0.0035), w = 2 * Math.PI * f, ph0 = rnd() * 6.28, lf = R(0.08, 0.17), pan = (v - 1) * 0.7; this.add(t, d, pan, (x, k) => { const e = Math.min(1, x / 2.4) * Math.min(1, (d - x) / 2.8), br = 0.55 + 0.45 * Math.sin(2 * Math.PI * lf * x + ph0); return a * e * e * (3 - 2 * e) * (Math.sin(w * x + ph0) + 0.34 * br * Math.sin(2 * w * x) + 0.16 * br * Math.sin(3 * w * x + ph0) + 0.06 * br * Math.sin(4 * w * x)); }); } }); }
  flute(t, d, m, a, pan = 0.15) { const f = hz(m); let p = 0, z = 0; const sr = this.sr; this.add(t, d + 0.25, pan, (x) => { const e = Math.min(1, x / 0.11) * Math.min(1, Math.max(0, (d + 0.25 - x) / 0.25)), vib = 1 + 0.0052 * Math.min(1, Math.max(0, x - 0.25) * 2) * Math.sin(2 * Math.PI * 4.9 * x); p += 2 * Math.PI * f * vib / sr; z += ((rnd() * 2 - 1) - z) * 0.35; return a * e * (Math.sin(p) + 0.22 * Math.sin(2 * p) + 0.07 * Math.sin(3 * p) + z * 0.045); }); }
  basse(t, d, m, a) { const w = 2 * Math.PI * hz(m); this.add(t, d, 0, (x) => a * Math.min(1, x / 0.03) * Math.min(1, (d - x) / 0.3) * Math.exp(-x * 0.5) * (Math.sin(w * x) + 0.25 * Math.sin(2 * w * x))); }
  tambour(t, a, f = 72) { let p = 0; const sr = this.sr; this.add(t, 0.5, 0, (x) => { p += 2 * Math.PI * f * (1 + 1.1 * Math.exp(-x * 32)) / sr; return a * Math.exp(-x * 9) * Math.sin(p); }); }
  grelot(t, a, pan) { let z = 0; this.add(t, 0.10, pan, (x) => { const n = rnd() * 2 - 1, y = n - z; z = n; return a * y * Math.exp(-x * 48) * Math.min(1, x / 0.006); }); }
}
function musique(nom, o) {
  seed = o.graine; const sr = 32000, bat = 60 / o.bpm, mes = bat * o.temps, N = o.accords.length * o.tours, dur = mes * N, queue = 7, S = new Scene(dur + queue, sr);
  const gamme = o.gamme; // demi-tons
  const dans = (m) => { let best = m, bd = 99; for (let k = -3; k <= 3; k++) { const c = ((m + k - o.ton) % 12 + 12) % 12; if (gamme.includes(c) && Math.abs(k) < bd) { bd = Math.abs(k); best = m + k; } } return best; };
  // motif melodique : quelques notes reprises et variees
  const motifA = o.motif, motifB = o.motif2;
  for (let b = 0; b < N; b++) {
    const acc = o.accords[b % o.accords.length], tour = Math.floor(b / o.accords.length), t0 = b * mes, fond = o.ton + acc[0];
    const notes = acc.slice(1).map(x => fond + x);
    S.nappe(t0, mes + 2.4, [fond - 12, ...notes.map(x => x)].slice(0, 5), 0.030 * o.nappe);
    S.basse(t0, mes * 0.98, fond - 24 + (fond - 24 < 33 ? 12 : 0), 0.13);
    // arpege
    const etage = [fond - 12, ...notes, ...notes.map(x => x + 12)], pas = o.arp.length;
    for (let k = 0; k < pas; k++) {
      const q = o.arp[k]; if (q === null) continue; if (rnd() < (tour == 0 ? 0.16 : 0.05)) continue;
      const m = etage[Math.min(q, etage.length - 1)] + (o.octave || 0), t = t0 + k * mes / pas + R(0, 0.012), a = 0.105 * (k % (pas / o.temps) == 0 ? 1 : 0.72) * R(0.85, 1.1);
      S[o.instr](t, m, a, Math.sin(k * 1.3) * 0.5);
    }
    // melodie
    const joue = o.melodie[b % o.melodie.length];
    if (joue) { const mo = joue == 1 ? motifA : motifB; let t = t0; for (const [d, i] of mo) { if (i !== null) { const m = dans(fond + 12 + i); if (o.voix == 'flute') S.flute(t + R(0, 0.02), d * bat * 0.96, m, 0.085); else { S.celesta(t + R(0, 0.012), m + 12, 0.075, 0.25); S.harpe(t + 0.01, m, 0.05, 0.1); } } t += d * bat; } }
    if (o.scintille && b % 4 == 3) for (let k = 0; k < 7; k++) S.celesta(t0 + mes * 0.45 + k * 0.10, dans(o.ton + 24 + k * 2 + (tour % 2) * 3), 0.022 * (1 - k * 0.08), -0.5 + k * 0.16);
    if (o.rythme) for (let k = 0; k < o.temps * 2; k++) { S.grelot(t0 + k * bat / 2 + R(0, 0.008), 0.030 * (k % 2 ? 0.6 : 1), 0.45); if (o.rythme[k % o.rythme.length]) S.tambour(t0 + k * bat / 2, 0.17 * o.rythme[k % o.rythme.length], k ? 88 : 68); }
  }
  let [L, Rr] = reverb(S.L, S.R, sr, o.rev || 0.42, 0.86, 0.38);
  const n = dur * sr | 0; const rep = x => { const y = x.slice(0, n); for (let i = n; i < x.length; i++) y[i - n] += x[i]; return y; };
  wav('musique_' + nom, [rep(L), rep(Rr)], sr, 0.72);
}
// ---- instruments du mode Extreme : cordes piquees, cuivres, choeur, gros tambours
const blep = (p, d) => p < d ? (p /= d, p + p - p * p - 1) : p > 1 - d ? (p = (p - 1) / d, p * p + p + p + 1) : 0;
Object.assign(Scene.prototype, {
  scie(t, d, m, a, pan, o) { const sr = this.sr, nv = o.voix || 1, f = hz(m), ph1 = [], df = []; for (let v = 0; v < nv; v++) { ph1.push(rnd()); df.push(f * (1 + (nv > 1 ? (v / (nv - 1) * 2 - 1) * o.detune : 0)) / sr); }
    let z1 = 0, z2 = 0; const q = o.q || 0.9; this.add(t, d, pan, x => { const e = o.env(x, d), g = 2 * Math.sin(Math.PI * Math.min(o.fc0 + (o.fc1 - o.fc0) * e, 4600) / sr); let s = 0; for (let v = 0; v < nv; v++) { let p = ph1[v] + df[v]; if (p >= 1) p -= 1; ph1[v] = p; s += 2 * p - 1 - blep(p, df[v]); } s /= nv; const h = s - z2 - q * z1; z1 += g * h; z2 += g * z1; return a * e * z2; }); },
  pique(t, m, a, pan = 0) { this.scie(t, 0.34, m, a, pan, { voix: 2, detune: 0.004, fc0: 350, fc1: Math.min(4400, 700 + hz(m) * 7), env: (x, d) => Math.min(1, x / 0.007) * Math.exp(-x * 10) * Math.min(1, (d - x) / 0.04) }); },
  cuivre(t, d, m, a, pan = 0) { this.scie(t, d + 0.22, m, a, pan, { voix: 3, detune: 0.0034, fc0: 180, fc1: Math.min(3400, 500 + hz(m) * 4.6), q: 0.8, env: (x, dd) => Math.min(1, x / 0.075) * (0.78 + 0.22 * Math.exp(-x * 3)) * Math.min(1, (dd - x) / 0.22) }); },
  pulse(t, d, m, a) { this.scie(t, d, m, a, 0, { voix: 2, detune: 0.003, fc0: 70, fc1: 620, q: 0.8, env: (x, dd) => Math.min(1, x / 0.006) * Math.exp(-x * 4.5) * Math.min(1, (dd - x) / 0.02) }); const w = 2 * Math.PI * hz(m); this.add(t, d, 0, x => a * 0.8 * Math.min(1, x / 0.008) * Math.exp(-x * 4) * Math.min(1, (d - x) / 0.02) * Math.sin(w * x)); },
  choeur(t, d, ms, a) { const sr = this.sr, F = [[710, 120, 1], [1130, 140, 0.55], [2650, 220, 0.22]]; ms.forEach((m, k) => { const pan = (k / Math.max(1, ms.length - 1) - 0.5) * 1.3, f = hz(m), nv = 3, p = [], z = [0, 0, 0, 0, 0, 0], G = F.map(q => [2 * Math.sin(Math.PI * q[0] / sr), q[1] / q[0], q[2]]), lf = [rnd() * 6, rnd() * 6, rnd() * 6]; for (let v = 0; v < nv; v++) p.push(rnd());
    this.add(t, d, pan, x => { const e = Math.min(1, x / 0.55) * Math.min(1, (d - x) / 0.9); let s = 0; for (let v = 0; v < nv; v++) { const df = f * (1 + (v - 1) * 0.004 + 0.0045 * Math.sin(2 * Math.PI * (4.6 + v * 0.35) * x + lf[v])) / sr; let q = p[v] + df; if (q >= 1) q -= 1; p[v] = q; s += 2 * q - 1 - blep(q, df); } let y = 0; for (let j = 0; j < 3; j++) { const [g, da, ga] = G[j], h = s - z[j * 2 + 1] - da * z[j * 2]; z[j * 2] += g * h; z[j * 2 + 1] += g * z[j * 2]; y += z[j * 2] * da * ga; } return a * e * y; }); }); },
  taiko(t, a, f = 58, pan = 0) { let p = 0, p2 = 0, z = 0; const sr = this.sr; this.add(t, 0.95, pan, (x, k) => { p += 2 * Math.PI * f * (1 + 1.3 * Math.exp(-x * 34)) / sr; p2 += 2 * Math.PI * f * 2.35 * (1 + 0.5 * Math.exp(-x * 40)) / sr; z += ((rnd() * 2 - 1) - z) * 0.16; return a * Math.min(1, (1 - k) * 5) * (Math.exp(-x * 5.2) * Math.sin(p) + 0.42 * Math.exp(-x * 13) * Math.sin(p2) + 1.5 * Math.exp(-x * 60) * z); }); },
  claque(t, a, pan = 0) { let z = 0, z1 = 0, z2 = 0; const g = 2 * Math.sin(Math.PI * 1700 / this.sr); this.add(t, 0.32, pan, x => { const b = rnd() * 2 - 1, h = b - z2 - 0.8 * z1; z1 += g * h; z2 += g * z1; const e = Math.exp(-x * 19) + 0.6 * Math.exp(-Math.abs(x - 0.012) * 260) + 0.5 * Math.exp(-Math.abs(x - 0.024) * 260); return a * e * z1; }); },
  cymbale(t, a, d = 2.6) { for (const pan of [-0.6, 0.6]) { let z = 0, z3 = 0; this.add(t, d, pan, (x, k) => { const b = rnd() * 2 - 1, y = b - z; z = b; const y2 = y - z3; z3 = y; return a * 0.4 * y2 * Math.min(1, x / 0.004) * Math.exp(-x * 2.1) * Math.min(1, (1 - k) * 4); }); } },
  montee(t, d, a) { for (const pan of [-0.5, 0.5]) { let z1 = 0, z2 = 0; const sr = this.sr; this.add(t, d, pan, (x, k) => { const g = 2 * Math.sin(Math.PI * (300 * Math.pow(14, k)) / sr), h = (rnd() * 2 - 1) - z2 - 0.5 * z1; z1 += g * h; z2 += g * z1; return a * k * k * Math.min(1, (1 - k) * 60) * z1; }); } },
});
function epopee(nom, o) {
  seed = o.graine; const sr = 32000, bat = 60 / o.bpm, mes = bat * 4, N = 8 * 6, dur = mes * N, queue = 6, S = new Scene(dur + queue, sr), dc = mes / 16;
  // SOLO=choeur (essai) : n'entendre qu'un instrument, pour regler le melange
  if (process.env.SOLO) for (const k of ['pique', 'cuivre', 'pulse', 'choeur', 'taiko', 'claque', 'cymbale', 'montee', 'grelot', 'harpe', 'celesta', 'marimba', 'flute']) if (!process.env.SOLO.split(',').includes(k)) S[k] = () => {};
  for (let b = 0; b < N; b++) {
    const tour = b >> 3, i = b & 7, acc = o.accords[i], t0 = b * mes, fond = o.ton + acc[0], tri = acc.slice(1).map(x => fond + x), plein = tour == 2 || tour >= 4, calme = tour == 3, fin = i == 7;
    // basse qui pousse en croches
    for (let k = 0; k < 8; k++) if (!calme || k == 0 || k == 3) S.pulse(t0 + k * bat / 2, calme ? bat * 1.4 : bat * 0.46, fond - 24 + (fond - 24 < 31 ? 12 : 0), 0.20 * (k % 2 ? 0.72 : 1) * (tour == 0 ? 0.85 : 1));
    // ostinato
    const et = [fond, ...tri.slice(1), fond + 12, ...tri.slice(1).map(x => x + 12)];
    for (let k = 0; k < 16; k++) { const q = o.ostinato[k]; if (q === null) continue; const m = et[Math.min(q, et.length - 1)], ac = o.accent[k], v = (0.70 + 0.45 * ac) * R(0.9, 1.08);
      if (!calme) { S.pique(t0 + k * dc + R(0, 0.004), m + (o.octave || 0), 0.33 * v, -0.35); if (plein) S.pique(t0 + k * dc + R(0, 0.004), m + (o.octave || 0) + 12, 0.135 * v, 0.45); }
      if (o.perle && (calme || k % 2 == 0)) S[o.perle](t0 + k * dc, m + 12 + (o.octave || 0), (calme ? 0.085 : 0.055) * (o.eclat || 1.4) * v, Math.sin(k * 1.7) * 0.6); }
    // choeur
    if (tour >= 1) S.choeur(t0, mes + 0.7, [tri[0], tri[1], tri[2], tri[0] + 12].map(x => x + (o.choeur || 0)), (calme ? 0.150 : 0.100));
    // cuivres graves
    if (plein || (tour == 1 && i > 3)) { S.cuivre(t0, mes * 0.92, fond - 12, 0.16, -0.25); S.cuivre(t0, mes * 0.92, fond - 5, 0.12, 0.25); }
    // melodie
    if (tour >= 2) { let t = t0; for (const [d, n] of o.melodie[i]) { if (n !== null) { const m = o.ton + 12 + n; if (calme) S[o.solo](t, ...(o.solo == 'flute' ? [d * bat * 0.95, m + 12, 0.125] : [m + 12, 0.17, 0.1])); else { S.cuivre(t, d * bat * 0.94, m, 0.30, 0.12); if (tour == 5) S.cuivre(t, d * bat * 0.94, m + 12, 0.13, -0.3); if (o.voix2) S.flute(t, d * bat * 0.95, m + 12, 0.115, 0.3); } } t += d * bat; } }
    // percussions
    const G = calme ? [1, 0, 0, 0, 0, 0, 0, 0, 0.55, 0, 0, 0, 0, 0, 0, 0] : o.gros, P2 = calme ? [] : o.petit;
    for (let k = 0; k < 16; k++) { if (G[k]) S.taiko(t0 + k * dc + R(0, 0.005), 0.34 * G[k] * (tour == 0 ? 0.75 : 1), o.peau || 58, (k % 3 - 1) * 0.15); if (P2[k] && tour > 0) S.taiko(t0 + k * dc + R(0, 0.005), 0.15 * P2[k], (o.peau || 58) * 1.75, k % 4 < 2 ? 0.5 : -0.5); }
    if (tour > 0 && !calme) for (const k of [4, 12]) S.claque(t0 + k * dc, 0.54 * (plein ? 1 : 0.7), 0.1);
    if (!calme) for (let k = 0; k < 8; k++) S.grelot(t0 + k * bat / 2 + R(0, 0.005), 0.12 * (k % 2 ? 1 : 0.55), 0.4);
    if (fin && !calme) for (let k = 0; k < 8; k++) S.taiko(t0 + mes * 0.5 + k * dc, 0.12 + 0.028 * k, 84 - k * 3, k % 2 ? 0.5 : -0.5);
    if (i == 6 && (tour == 1 || tour == 3)) S.montee(t0, mes * 2, 0.22);
    if (i == 0 && tour != 3) S.cymbale(t0, tour == 0 ? 0.18 : 0.28);
  }
  let [L, Rr] = reverb(S.L, S.R, sr, o.rev || 0.34, 0.84, 0.4); const n = dur * sr | 0, rep = x => { const y = x.slice(0, n); for (let i = n; i < x.length; i++) y[i - n] += x[i]; return ph(y, 28, sr); }; L = rep(L); Rr = rep(Rr);
  if (process.env.SOLO) { const r = q => { let s = 0; for (let i = q * mes * 8 * sr | 0; i < (q + 1) * mes * 8 * sr - 1; i++) s += L[i] * L[i] + Rr[i] * Rr[i]; return (10 * Math.log10(s / (2 * mes * 8 * sr) + 1e-9)).toFixed(1); }; console.log(nom, process.env.SOLO.padEnd(8), [0, 1, 2, 3, 4, 5].map(r).join('  ')); return; }
  // niveau : on vise un volume moyen stable, les cretes sont arrondies
  let e = 0; for (let i = 0; i < n; i++) e += L[i] * L[i] + Rr[i] * Rr[i]; const g = 0.25 / Math.sqrt(e / (2 * n)); for (let i = 0; i < n; i++) { L[i] = Math.tanh(L[i] * g); Rr[i] = Math.tanh(Rr[i] * g); }
  wav('musique_' + nom, [L, Rr], sr, 0.80);
}
const min = [0, 3, 7], maj = [0, 4, 7], ac = (d, q) => [d, ...q];
const P = [0, 2, 4, 7, 9];
const faire = {
  musique_kayak: () => musique('kayak', { graine: 5, bpm: 70, temps: 4, ton: 62, gamme: P, nappe: 1, instr: 'harpe', voix: 'flute', tours: 3, scintille: true,
    accords: [[0, 0, 4, 7, 14], [-3, 0, 3, 7, 10], [5, 0, 4, 7, 11], [7, 0, 5, 7, 9], [0, 0, 4, 7, 14], [4, 0, 3, 7, 10], [5, 0, 4, 7, 9], [7, 0, 4, 7, 14]],
    arp: [0, 2, 3, 4, 5, 4, 3, 2, 1, 3, 4, 6, 5, 4, 3, 2], melodie: [0, 0, 1, 2, 1, 0, 1, 2, 0, 1, 0, 2, 1, 2, 1, 0], motif: [[1.5, 7], [0.5, 9], [1, 12], [1, 7]], motif2: [[1, 4], [1, 7], [2, 2]] }),
  musique_canoe: () => musique('canoe', { graine: 9, bpm: 56, temps: 4, ton: 57, gamme: [0, 3, 5, 7, 10], nappe: 1.35, instr: 'celesta', voix: 'celesta', tours: 3, scintille: true, octave: 12, rev: 0.6,
    accords: [[0, 0, 3, 7, 14], [-4, 0, 4, 7, 11], [5, 0, 3, 7, 14], [3, 0, 4, 7, 14], [0, 0, 3, 7, 10], [-4, 0, 4, 7, 14]],
    arp: [1, null, 3, null, 5, null, 4, null, 2, null, 4, null, 6, null, 3, null], melodie: [0, 1, 0, 2, 0, 1, 0, 0, 1, 0, 2, 0], motif: [[2, 7], [1, 10], [1, 12]], motif2: [[1.5, 12], [0.5, 10], [2, 7]] }),
  musique_rafting: () => musique('rafting', { graine: 14, bpm: 100, temps: 3, ton: 67, gamme: P, nappe: 0.8, instr: 'harpe', voix: 'flute', tours: 4, scintille: false, octave: 0, rythme: [1, 0, 0, 0.55, 0.45, 0], rev: 0.32,
    accords: [[-12, 0, 4, 7, 12], [-5, 0, 4, 7, 12], [-3, 0, 3, 7, 12], [-7, 0, 4, 7, 14], [-12, 0, 4, 7, 14], [-8, 0, 3, 7, 12], [-7, 0, 4, 7, 12], [-5, 0, 5, 7, 12]],
    arp: [0, 2, 4, 3, 5, 4], melodie: [0, 0, 1, 2, 1, 1, 2, 0, 0, 1, 2, 1, 0, 2, 1, 2], motif: [[1, 12], [0.5, 14], [0.5, 16], [1, 12]], motif2: [[1.5, 19], [0.5, 16], [1, 14]] }),
  musique_canyoning: () => musique('canyoning', { graine: 21, bpm: 82, temps: 4, ton: 64, gamme: [0, 2, 4, 7, 11], nappe: 1, instr: 'marimba', voix: 'flute', tours: 3, scintille: true, rev: 0.5,
    accords: [[0, 0, 4, 7, 11], [2, 0, 4, 7, 14], [-3, 0, 3, 7, 10], [-5, 0, 4, 7, 14], [0, 0, 4, 7, 14], [4, 0, 3, 7, 10], [5, 0, 4, 7, 11], [7, 0, 5, 7, 14]],
    arp: [0, 3, 2, 4, 5, 3, 4, 2, 0, 3, 5, 4, 6, 4, 3, 2], melodie: [0, 1, 0, 2, 1, 0, 2, 0], motif: [[1, 7], [1, 11], [2, 12]], motif2: [[0.5, 14], [0.5, 12], [1, 11], [2, 7]] }),
  musique_kayak_x: () => epopee('kayak_x', { graine: 51, bpm: 126, ton: 50, peau: 55, octave: 12, choeur: 12, solo: 'harpe',
    accords: [ac(0, min), ac(0, min), ac(-4, maj), ac(-2, maj), ac(0, min), ac(3, maj), ac(5, min), ac(-5, maj)],
    ostinato: [0, 0, 2, 0, 3, 0, 2, 0, 0, 0, 2, 0, 4, 3, 2, 1], accent: [1, 0, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 1, 0, 0.5, 0],
    gros: [1, 0, 0, 0.55, 0, 0, 0.9, 0, 0.7, 0, 0, 0.5, 1, 0, 0.5, 0], petit: [0, 0, 0.5, 0, 0.7, 0, 0, 0.5, 0, 0.5, 0.6, 0, 0, 0.7, 0, 0.6],
    melodie: [[[2, 0], [1.5, 7], [0.5, 5]], [[1, 3], [1, 2], [2, 0]], [[2, 8], [1, 7], [1, 3]], [[3, 5], [1, 2]], [[2, 12], [1, 7], [1, 10]], [[3, 7], [1, 3]], [[1, 5], [1, 8], [2, 12]], [[2, 11], [1, 14], [1, 11]]] }),
  musique_canoe_x: () => epopee('canoe_x', { graine: 52, bpm: 112, ton: 52, peau: 52, octave: 12, choeur: 12, rev: 0.5, perle: 'celesta', solo: 'celesta',
    accords: [ac(0, min), ac(-4, maj), ac(3, maj), ac(-2, maj), ac(0, min), ac(-4, maj), ac(5, min), ac(-5, maj)],
    ostinato: [0, 2, 3, 2, 4, 2, 3, 2, 0, 2, 3, 2, 5, 4, 3, 2], accent: [1, 0, 0.4, 0, 0.7, 0, 0.4, 0, 1, 0, 0.4, 0, 0.9, 0.3, 0.5, 0],
    gros: [1, 0, 0, 0, 0, 0, 0.55, 0, 0.35, 0, 0.75, 0, 0, 0, 0, 0.45], petit: [0, 0, 0, 0.5, 0.6, 0, 0, 0, 0, 0.45, 0, 0, 0.6, 0, 0.5, 0],
    melodie: [[[3, 7], [1, 10]], [[2, 8], [1, 7], [1, 3]], [[3, 10], [1, 7]], [[2, 5], [1, 2], [1, 5]], [[2, 7], [1, 12], [1, 10]], [[2, 12], [2, 8]], [[1.5, 12], [0.5, 10], [2, 8]], [[2, 7], [2, 11]]] }),
  musique_rafting_x: () => epopee('rafting_x', { graine: 53, bpm: 134, ton: 57, peau: 60, octave: 0, choeur: 0, rev: 0.28, perle: 'harpe', solo: 'flute', voix2: true,
    accords: [ac(0, min), ac(-4, maj), ac(3, maj), ac(-2, maj), ac(0, min), ac(-4, maj), ac(5, min), ac(-5, maj)],
    ostinato: [0, null, 2, 2, 3, null, 2, 2, 0, null, 2, 2, 4, null, 3, 2], accent: [1, 0, 0.2, 0.3, 0.8, 0, 0.2, 0.3, 1, 0, 0.2, 0.3, 0.9, 0, 0.4, 0.3],
    gros: [1, 0, 0.35, 0.45, 0.8, 0, 0.35, 0.45, 1, 0, 0.35, 0.45, 0.8, 0, 0.6, 0.6], petit: [0, 0, 0, 0, 0.6, 0, 0.4, 0, 0, 0, 0.5, 0, 0.7, 0, 0, 0.5],
    melodie: [[[1, 7], [0.5, 12], [0.5, 10], [2, 12]], [[1, 8], [1, 7], [2, 3]], [[1, 7], [0.5, 10], [0.5, 12], [2, 15]], [[1, 14], [1, 10], [2, 5]], [[1, 12], [0.5, 15], [0.5, 14], [2, 12]], [[1, 15], [1, 12], [2, 8]], [[1.5, 12], [0.5, 10], [1, 8], [1, 5]], [[3, 7], [1, 11]]] }),
  musique_canyoning_x: () => epopee('canyoning_x', { graine: 54, bpm: 118, ton: 47, peau: 50, octave: 12, choeur: 12, rev: 0.46, perle: 'marimba', eclat: 2.4, solo: 'celesta',
    accords: [ac(0, min), ac(-2, maj), ac(-4, maj), ac(-2, maj), ac(0, min), ac(3, maj), ac(-4, maj), ac(-5, maj)],
    ostinato: [0, null, 2, 3, null, 2, 4, null, 0, null, 2, 3, null, 4, 3, 2], accent: [1, 0, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0.8, 0.3, 0.2],
    gros: [1, 0, 0, 0.8, 0, 0, 0.8, 0, 0, 0, 0.6, 0, 0.7, 0, 0, 0.4], petit: [0, 0, 0.4, 0, 0, 0.6, 0, 0.4, 0.6, 0, 0, 0.5, 0, 0.6, 0, 0.4],
    melodie: [[[0.75, 12], [0.75, 10], [0.5, 7], [2, 3]], [[0.75, 10], [0.75, 7], [0.5, 5], [2, 2]], [[0.75, 8], [0.75, 7], [0.5, 3], [2, 0]], [[1, 2], [1, 5], [2, 10]], [[0.75, 12], [0.75, 14], [0.5, 15], [2, 12]], [[0.75, 10], [0.75, 12], [0.5, 14], [2, 10]], [[1, 8], [1, 12], [2, 15]], [[2, 14], [2, 11]]] }),
  riviere: () => { seed = 3; const sr = 32000, n = 14 * sr, f = 2 * sr, x = bruit(n + f), y = new Float32Array(n + f); mix(y, bp(x, 520, sr, 0.6), 0.55); mix(y, bp(bruit(n + f), 1500, sr, 0.7), 0.26); mix(y, pb(bruit(n + f), 180, sr), 0.5);
    for (let i = 0; i < y.length; i++) { const t = i / sr; y[i] *= 0.72 + 0.16 * Math.sin(2 * Math.PI * t / 4.7) + 0.12 * Math.sin(2 * Math.PI * t / 1.9 + 1); }
    for (let k = 0; k < 190; k++) bulle(y, sr, R(0, 15.8), R(320, 1250), R(0.03, 0.11), R(0.02, 0.10), R(1.2, 2.0)); wav('riviere', [boucle(y, n)], sr, 0.6); },
  rapide: () => { seed = 4; const sr = 32000, n = 9 * sr, f = sr * 1.5 | 0, y = new Float32Array(n + f); mix(y, pb(bruit(n + f), 420, sr), 1.0); mix(y, bp(bruit(n + f), 1100, sr, 0.5), 0.7); mix(y, ph(pb(bruit(n + f), 6500, sr), 2500, sr), 0.16);
    const m = pb(bruit(n + f), 2.2, sr); let mm = 0; for (const v of m) mm = Math.max(mm, Math.abs(v)); for (let i = 0; i < y.length; i++) y[i] *= 0.75 + 0.4 * m[i] / mm; for (let k = 0; k < 160; k++) bulle(y, sr, R(0, 10), R(180, 700), R(0.04, 0.14), R(0.05, 0.2), 1.7); wav('rapide', [boucle(y, n)], sr, 0.75); },
  cascade: () => { seed = 6; const sr = 32000, n = 7 * sr, f = sr, y = new Float32Array(n + f); mix(y, pb(bruit(n + f), 900, sr), 0.9); mix(y, bp(bruit(n + f), 2600, sr, 0.5), 0.55); mix(y, pb(bruit(n + f), 110, sr), 1.4); wav('cascade', [boucle(y, n)], sr, 0.7); },
  oiseaux: () => { seed = 11; const sr = 32000, d = 28, S = new Scene(d + 3, sr);
    const chants = [(t, p, a) => { for (let k = 0; k < 3 + rnd() * 3; k++) { const f = R(3000, 3600); let ph0 = 0; S.add(t + k * 0.17, 0.12, p, (x, q) => { ph0 += 2 * Math.PI * (f + 900 * Math.sin(q * Math.PI)) / sr; return a * Math.sin(ph0) * Math.sin(Math.PI * q); }); } },
      (t, p, a) => { let ph0 = 0; const f = R(2300, 2700); S.add(t, 0.9, p, (x, q) => { ph0 += 2 * Math.PI * (f + 260 * Math.sin(2 * Math.PI * 21 * x) - 500 * q) / sr; return a * 0.8 * Math.sin(ph0) * Math.sin(Math.PI * q); }); },
      (t, p, a) => { [0, 0.24].forEach((o, k) => { let ph0 = 0; S.add(t + o, 0.2, p, (x, q) => { ph0 += 2 * Math.PI * (k ? 1750 : 2150) / sr; return a * 0.9 * Math.sin(ph0) * Math.sin(Math.PI * q); }); }); },
      (t, p, a) => { for (let k = 0; k < 9; k++) { let ph0 = 0; S.add(t + k * 0.075, 0.05, p, (x, q) => { ph0 += 2 * Math.PI * (4200 - k * 130 + 700 * q) / sr; return a * 0.7 * Math.sin(ph0) * Math.sin(Math.PI * q); }); } }];
    let t = 0.5; while (t < d - 1.5) { chants[rnd() * 4 | 0](t, R(-0.9, 0.9), R(0.10, 0.42)); t += R(0.5, 2.1); } const [L, Rr] = reverb(S.L, S.R, sr, 0.55, 0.84, 0.3), n = d * sr, rep = x => { const y = x.slice(0, n); for (let i = n; i < x.length; i++) y[i - n] += x[i]; return y; }; wav('oiseaux', [rep(L), rep(Rr)], sr, 0.5); },
  nuit: () => { seed = 12; const sr = 32000, d = 24, S = new Scene(d + 3, sr);
    for (let c = 0; c < 5; c++) { const f = R(3700, 4800), p = R(-0.95, 0.95), a = R(0.03, 0.09), per = d / Math.round(d / R(0.55, 1.1)), o = rnd() * per; for (let t = o; t < d; t += per) for (let k = 0; k < 3; k++) S.add(t + k * 0.045, 0.034, p, (x, q) => a * Math.sin(2 * Math.PI * f * x) * Math.sin(Math.PI * q)); }
    for (const [t, p] of [[4, -0.6], [15.5, 0.7]]) [[0, 0.35], [0.62, 0.18], [0.86, 0.7]].forEach(([o, l]) => S.add(t + o, l, p, (x, q) => 0.16 * Math.sin(2 * Math.PI * (372 + 10 * Math.sin(Math.PI * q)) * x) * Math.pow(Math.sin(Math.PI * q), 0.7)));
    const [L, Rr] = reverb(S.L, S.R, sr, 0.6, 0.87, 0.3), n = d * sr, rep = x => { const y = x.slice(0, n); for (let i = n; i < x.length; i++) y[i - n] += x[i]; return y; }; wav('nuit', [rep(L), rep(Rr)], sr, 0.42); },
  pagaies: () => { const sr = 32000; for (let v = 1; v <= 3; v++) { seed = 30 + v; const n = 0.75 * sr | 0, a = bp(bruit(n), 900 + v * 130, sr, 0.8), b = ph(bruit(n), 3000, sr), y = new Float32Array(n); for (let i = 0; i < n; i++) { const t = i / sr; y[i] = a[i] * Math.min(1, t / 0.03) * Math.exp(-t * 7.5) * 1.6 + b[i] * 0.16 * Math.min(1, t / 0.015) * Math.exp(-t * 15); } for (let k = 0; k < 9; k++) bulle(y, sr, R(0.05, 0.5), R(420, 1100), R(0.03, 0.08), R(0.08, 0.26), 1.7); wav('pagaie' + v, [y], sr, 0.7); } },
  plouf: () => { seed = 40; const sr = 32000, n = 2.2 * sr | 0, a = pb(bruit(n), 700, sr), b = bp(bruit(n), 2200, sr, 0.5), y = new Float32Array(n); for (let i = 0; i < n; i++) { const t = i / sr; y[i] = a[i] * 2.2 * Math.exp(-t * 3.2) + b[i] * 0.8 * Math.exp(-t * 5) + 0.7 * Math.sin(2 * Math.PI * (58 + 45 * Math.exp(-t * 14)) * t) * Math.exp(-t * 6); } for (let k = 0; k < 46; k++) bulle(y, sr, R(0.15, 1.9), R(150, 620), R(0.05, 0.16), R(0.05, 0.22), 1.8); wav('plouf', [y], sr, 0.9); },
  choc: () => { seed = 41; const sr = 32000, n = 0.5 * sr | 0, a = pb(bruit(n), 500, sr), y = new Float32Array(n); for (let i = 0; i < n; i++) { const t = i / sr; y[i] = Math.sin(2 * Math.PI * (78 + 70 * Math.exp(-t * 26)) * t) * Math.exp(-t * 11) + a[i] * 1.1 * Math.exp(-t * 20); } wav('choc', [y], sr, 0.8); },
  envol: () => { seed = 44; const sr = 32000, n = 0.9 * sr | 0, a = bruit(n), y = new Float32Array(n); let z1 = 0, z2 = 0; for (let i = 0; i < n; i++) { const k = i / n, f = 350 + 1900 * Math.sin(Math.PI * Math.pow(k, 0.7)), g = 2 * Math.sin(Math.PI * f / sr), h = a[i] - z2 - 0.55 * z1; z1 += g * h; z2 += g * z1; y[i] = z1 * Math.pow(Math.sin(Math.PI * Math.pow(k, 0.6)), 1.4); } wav('envol', [y], sr, 0.55); },
  corde: () => { seed = 42; const sr = 32000, n = 1.2 * sr | 0, f = 0.25 * sr | 0, a = bp(bruit(n + f), 1900, sr, 1.1), y = new Float32Array(n + f); for (let i = 0; i < y.length; i++) y[i] = a[i] * (0.55 + 0.45 * Math.sin(2 * Math.PI * 34 * i / sr)); wav('corde', [boucle(y, n)], sr, 0.4); },
  vent: () => { seed = 43; const sr = 32000, n = 12 * sr, f = 2 * sr, y = new Float32Array(n + f); const a = bp(bruit(n + f), 420, sr, 0.9), b = bp(bruit(n + f), 900, sr, 1.4); for (let i = 0; i < y.length; i++) { const t = i / sr; y[i] = a[i] * (0.6 + 0.4 * Math.sin(2 * Math.PI * t / 6)) + b[i] * 0.35 * (0.5 + 0.5 * Math.sin(2 * Math.PI * t / 4)); } wav('vent', [boucle(y, n)], sr, 0.5); },
  tintements: () => { const sr = 32000; const f = (nom, notes, pas, d) => { const S = new Scene(d, sr); notes.forEach((m, k) => { S.celesta(k * pas, m, 0.3, -0.3 + 0.6 * k / notes.length); S.harpe(k * pas, m - 12, 0.12, 0); }); const [L, Rr] = reverb(S.L, S.R, sr, 0.5, 0.84, 0.3); wav(nom, [L, Rr], sr, 0.7); };
    f('note', [72], 0, 3); f('clic', [84], 0, 1.2); f('valider', [72, 79, 84], 0.07, 2.2); f('fin', [60, 64, 67, 72, 76, 79, 84, 88], 0.13, 5); },
};
const w = process.argv.slice(2); for (const k of (w.length ? w : Object.keys(faire))) faire[k]();

/** Match-three rules plus their staging. The board is a 7 x 7 stepped tray as in the reference picture. */
import { fx, glowSprite } from '../fx/particles'
import { img } from '../art'
import { play } from '../sound'
export const PIECES = ['heart', 'star', 'drop', 'leaf', 'flower', 'moon'] as const
export type PieceName = typeof PIECES[number]; export type Special = 'h' | 'v' | 'bomb' | 'prism'; export type Tool = 'hammer' | 'hand' | 'prism' | 'rocket'
const TINT = ['#ff5a4e', '#4db8ff', '#ffc832', '#8cf04a', '#f07cff', '#5af0f4']
export interface Piece { id: number; t: number; sp?: Special; x: number; y: number; v: number; wait: number; path: [number, number][]; sq: number; sv: number; s: number; lift: number; dead?: boolean; hold?: number; spin: number }
interface Cell { p?: Piece; b?: { k: 'ice' | 'crate'; hp: number; shake: number } }
export interface Goal { t: number; left: number; need: number }
export interface Hooks { hud: () => void; cheer: (w: string) => void; joy: (n: number) => void; end: (won: boolean) => void; goalAt: (i: number) => { x: number; y: number }; movesAt: () => { x: number; y: number }; avatarAt: () => { x: number; y: number } }
export const N = 7, S = 52
const LAYOUT = ['.HSDLDH', 'LFMSDHF', 'FLHDSLD', 'IISPMII', 'CHLFSHC', 'IFMDSFI', 'CCHDHCC']
const wait = (ms: number) => new Promise<void>(r => setTimeout(r, ms))
let uid = 0
const sprites: Record<string, HTMLCanvasElement> = {}
/** Candy pictures at board size, with striped and wrapped versions built from the same art. */
export function candy(t: number, sp?: Special) {
  const k = t + (sp ?? ''); if (sprites[k]) return sprites[k]
  const Z = 176, c = document.createElement('canvas'); c.width = c.height = Z; const x = c.getContext('2d')!; x.imageSmoothingQuality = 'high'
  if (sp === 'prism') { x.drawImage(img.prism, 2, 2, Z - 4, Z - 4); return sprites[k] = c }
  if (sp === 'bomb') { // a candy inside a clear sugar bubble
    const g = x.createRadialGradient(Z * .4, Z * .34, 4, Z / 2, Z / 2, Z / 2); g.addColorStop(0, '#ffffffcc'); g.addColorStop(.5, TINT[t] + '55'); g.addColorStop(.86, TINT[t] + 'cc'); g.addColorStop(1, '#fff4c0'); x.fillStyle = g; x.beginPath(); x.arc(Z / 2, Z / 2, Z * .485, 0, 7); x.fill()
    x.lineWidth = 7; x.strokeStyle = '#ffcf4a'; x.stroke(); x.lineWidth = 2.5; x.strokeStyle = '#fff6cc'; x.stroke(); x.drawImage(img['g_' + PIECES[t]], Z * .17, Z * .17, Z * .66, Z * .66)
    x.fillStyle = 'rgba(255,255,255,.75)'; x.beginPath(); x.ellipse(Z * .34, Z * .2, Z * .15, Z * .06, -.5, 0, 7); x.fill(); return sprites[k] = c
  }
  x.drawImage(img['g_' + PIECES[t]], 0, 0, Z, Z)
  if (sp) { // white sugar stripes that follow the direction of the blast
    x.globalCompositeOperation = 'source-atop'; x.translate(Z / 2, Z / 2); if (sp === 'v') x.rotate(Math.PI / 2)
    for (const o of [-46, 0, 46]) { const g = x.createLinearGradient(0, o - 13, 0, o + 13); g.addColorStop(0, '#fff'); g.addColorStop(.6, '#ffffffee'); g.addColorStop(1, '#ffd7f2cc'); x.fillStyle = g; x.fillRect(-Z / 2, o - 12, Z, 24) }
    x.setTransform(1, 0, 0, 1, 0, 0); x.globalAlpha = .55; x.globalCompositeOperation = 'soft-light'; x.drawImage(img['g_' + PIECES[t]], 0, 0, Z, Z)
  }
  return sprites[k] = c
}

export class Match {
  g: (Cell | null)[][] = []; ox = 13; oy = 250; moves = 27; score = 0; goals: Goal[]; busy = false; over = false; chain = 0; charge = 0; tool: Tool | null = null; sel: [number, number] | null = null
  events: { at: number; f: () => void }[] = []; time = 0; idle = 0; hint: [number, number][] = []; shake = 0; big: { x: number; y: number; t: number; s: number } | null = null; popups: { x: number; y: number; t: number; s: string; z: number; c: string }[] = []; bloom: number[] = Array(12).fill(0); intro = 0
  constructor(public hooks: Hooks, oy: number, extra = 0) {
    this.oy = oy; this.moves += extra; this.goals = [{ t: 0, left: 24, need: 24 }, { t: 3, left: 18, need: 18 }, { t: 4, left: 12, need: 12 }]
    const code: Record<string, number> = { H: 0, S: 1, D: 2, L: 3, F: 4, M: 5 }
    this.g = LAYOUT.map((row, r) => [...row].map((ch, c) => ch === '.' ? null : ch === 'I' ? { b: { k: 'ice', hp: 1, shake: 0 } } : ch === 'C' ? { b: { k: 'crate', hp: 2, shake: 0 } } : { p: this.make(ch === 'P' ? 0 : code[ch], c, r, ch === 'P' ? 'prism' : undefined) }))
    for (const p of this.all()) { p.y = p.y - 8.5 - Math.random() * .4; p.path = [[p.x, p.y + 0]]; p.path = []; p.wait = .05 }
    this.g.forEach((row, r) => row.forEach((cell, c) => { if (cell?.p) { cell.p.path = [[c, r]]; cell.p.wait = .10 + c * .035 + (N - r) * .045 } }))
    let guard = 0; while (this.find().length && guard++ < 60) for (const m of this.find()) { const [c, r] = m.cells[1]; this.g[r][c]!.p!.t = (Math.random() * 6) | 0 }
  }
  make(t: number, x: number, y: number, sp?: Special): Piece { return { id: ++uid, t, sp, x, y, v: 0, wait: 0, path: [], sq: 0, sv: 0, s: 1, lift: 0, spin: Math.random() * 6 } }
  at = (c: number, r: number) => (r >= 0 && r < N && c >= 0 && c < N ? this.g[r][c] : null)
  all() { return this.g.flatMap(r => r.flatMap(c => c?.p ? [c.p] : [])) }
  px = (c: number) => this.ox + (c + .5) * S; py = (r: number) => this.oy + (r + .5) * S
  after(ms: number, f: () => void) { this.events.push({ at: this.time + ms / 1000, f }) }
  async quiet() { do { await wait(16) } while (this.events.length || this.all().some(p => p.path.length)) }

  // ---- finding ----
  find() {
    const k = (c: number, r: number) => { const p = this.at(c, r)?.p; return p && p.sp !== 'prism' ? p.t : -1 }, runs: { t: number; cells: [number, number][]; h: boolean }[] = []
    for (let r = 0; r < N; r++) for (let c = 0; c < N;) { const t = k(c, r); let e = c + 1; while (t >= 0 && e < N && k(e, r) === t) e++; if (t >= 0 && e - c >= 3) runs.push({ t, h: true, cells: Array.from({ length: e - c }, (_, i) => [c + i, r] as [number, number]) }); c = e }
    for (let c = 0; c < N; c++) for (let r = 0; r < N;) { const t = k(c, r); let e = r + 1; while (t >= 0 && e < N && k(c, e) === t) e++; if (t >= 0 && e - r >= 3) runs.push({ t, h: false, cells: Array.from({ length: e - r }, (_, i) => [c, r + i] as [number, number]) }); r = e }
    const out: { t: number; cells: [number, number][]; sp?: Special; key?: [number, number] }[] = [], used = new Set<number>()
    runs.forEach((a, i) => {
      if (used.has(i)) return; used.add(i); const g = { t: a.t, cells: [...a.cells], sp: undefined as Special | undefined, key: undefined as [number, number] | undefined }; let long = a.cells.length, cross = false, h = a.h
      for (let grew = true; grew;) { grew = false; runs.forEach((b, j) => { if (used.has(j) || b.t !== a.t) return; const hit = b.cells.find(q => g.cells.some(z => z[0] === q[0] && z[1] === q[1])); if (hit) { used.add(j); grew = true; cross = true; g.key = hit; if (b.cells.length > long) { long = b.cells.length; h = b.h } for (const q of b.cells) if (!g.cells.some(z => z[0] === q[0] && z[1] === q[1])) g.cells.push(q) } }) }
      g.sp = long >= 5 ? 'prism' : cross ? 'bomb' : long === 4 ? (h ? 'v' : 'h') : undefined; out.push(g)
    }); return out
  }
  options() {
    const out: [number, number, number, number][] = []
    for (let r = 0; r < N; r++) for (let c = 0; c < N; c++) for (const [dc, dr] of [[1, 0], [0, 1]]) { const a = this.at(c, r), b = this.at(c + dc, r + dr); if (!a?.p || !b?.p) continue; if (a.p.sp === 'prism' || b.p.sp === 'prism' || (a.p.sp && b.p.sp)) { out.push([c, r, c + dc, r + dr]); continue } [a.p, b.p] = [b.p, a.p]; const ok = this.find().length > 0; [a.p, b.p] = [b.p, a.p]; if (ok) out.push([c, r, c + dc, r + dr]) }
    return out
  }

  // ---- hitting ----
  gain(n: number, x: number, y: number, c = '#fff', z = 17) { const v = n * Math.max(1, this.chain); this.score += v; if (n < 60) { this.quietGain += v; return } this.popups.push({ x, y, t: 0, s: String(v), z, c }) }
  quietGain = 0
  /** One total per match or blast instead of a number on every candy. */
  tally(x: number, y: number) { this.after(240, () => { if (this.quietGain) { this.popups.push({ x, y, t: 0, s: '+' + this.quietGain, z: Math.min(34, 21 + this.quietGain / 45), c: '#fff' }); this.quietGain = 0 } }) }
  damage(c: number, r: number) {
    const cell = this.at(c, r); if (!cell?.b) return; const b = cell.b, x = this.px(c), y = this.py(r); b.hp--; b.shake = 1; play.crack()
    fx.crumble(b.k === 'ice' ? 'g_ice' : 'g_crate', x, y, b.hp ? 6 : 15, b.hp ? .7 : 1.05, b.k === 'ice' ? 15 : 17); if (b.k === 'ice') fx.sparks(x, y, '#d8f4ff', 9, .8); else fx.smoke(x, y, 3, 34)
    if (b.hp <= 0) { cell.b = undefined; this.gain(60, x, y, '#dff4ff') }
  }
  hit(c: number, r: number, soft = false) {
    const cell = this.at(c, r); if (!cell) return; if (cell.b) { this.damage(c, r); return } const p = cell.p; if (!p || p.dead || p.hold) return
    if (p.sp && !soft) { p.dead = true; cell.p = undefined; this.fire(p, c, r); return } this.kill(p, c, r)
  }
  kill(p: Piece, c: number, r: number) {
    p.dead = true; const cell = this.at(c, r); if (cell?.p === p) cell.p = undefined
    const x = this.px(c), y = this.py(r); fx.crumble('g_' + PIECES[p.t], x, y, 10, 1, 16); fx.glow(x, y, 74, TINT[p.t], .26); fx.sparks(x, y, TINT[p.t], 4, .7); this.gain(20, x, y); this.collect(p.t, x, y)
  }
  collect(t: number, x: number, y: number) {
    const i = this.goals.findIndex(g => g.t === t)
    if (i >= 0 && this.goals[i].left > 0) { const g = this.goals[i]; g.left--; const to = this.hooks.goalAt(i); fx.fly(candy(t), { x, y }, to, { size: 36, color: TINT[t], done: () => { fx.sparks(to.x, to.y, TINT[t], 6, .5); this.hooks.hud(); play.tap() } }) }
    else if (this.charge < 1 && Math.random() < .5) { const to = this.hooks.avatarAt(); fx.fly(glowSprite(TINT[t]), { x, y }, to, { size: 26, color: TINT[t], vr: 0, done: () => this.hooks.hud() }) }
    this.charge = Math.min(1, this.charge + .009)
  }
  fire(p: Piece, c: number, r: number) {
    const x = this.px(c), y = this.py(r), sp = p.sp!
    if (sp === 'h' || sp === 'v') this.rocket(c, r, sp, p.t); else if (sp === 'bomb') this.blast(c, r, 1.6, p.t); else this.prism(c, r, this.common(), p.t)
    this.collect(p.t, x, y); this.gain(sp === 'prism' ? 300 : 120, x, y - 12, '#ffe98a', 24); this.after(500, () => this.tally(x, y + 26)); this.hooks.joy(.8)
  }
  rocket(c: number, r: number, dir: 'h' | 'v', t: number, wide = 0) {
    play.whoosh(); this.shake = Math.max(this.shake, .55); const x = this.px(c), y = this.py(r), speed = 15
    for (let o = -wide; o <= wide; o++) for (const s of [-1, 1]) {
      const X = dir === 'h' ? x : x + o * S, Y = dir === 'h' ? y + o * S : y, vx = dir === 'h' ? s * speed * S : 0, vy = dir === 'v' ? s * speed * S : 0
      fx.add({ kind: 'pic', pic: candy(t, dir), x: X, y: Y, vx, vy, size: 46, life: .62, vr: 0 }); fx.beam(X, Y, dir === 'h' ? (s < 0 ? this.ox - 6 : this.ox + N * S + 6) : X, dir === 'v' ? (s < 0 ? this.oy - 6 : this.oy + N * S + 6) : Y, TINT[t], .5, 0, 11)
      for (let k = 1; k < 9; k++) this.after(k * 26, () => { const a = X + vx * k * .026 * 1, b = Y + vy * k * .026; fx.sparks(a, b, '#fff0b0', 3, .7); if (k % 2) fx.crumble('g_' + PIECES[t], a, b, 2, .5, 9) })
    }
    fx.glow(x, y, 190, TINT[t], .4); fx.ring(x, y, 60, TINT[t], .35)
    for (let o = -wide; o <= wide; o++) for (let k = 0; k < N; k++) { const cc = dir === 'h' ? k : c + o, rr = dir === 'h' ? r + o : k, d = Math.abs(dir === 'h' ? k - c : k - r); if (cc === c && rr === r) continue; this.after(d / speed * 1000 + 20, () => this.hit(cc, rr)) }
  }
  blast(c: number, r: number, rad: number, t: number) {
    play.boom(); const x = this.px(c), y = this.py(r); this.shake = Math.max(this.shake, rad > 2 ? 1.5 : 1); fx.ring(x, y, rad * S * 1.35, '#fff0c0', .5); fx.ring(x, y, rad * S, TINT[t], .38, .07); fx.glow(x, y, rad * S * 3, '#ffb84a', .42); fx.sparks(x, y, '#ffd95e', 22, 1.5); fx.smoke(x, y, 7, 58); fx.crumble('g_' + PIECES[t], x, y, 16, 1.6, 17)
    for (let rr = 0; rr < N; rr++) for (let cc = 0; cc < N; cc++) { const d = Math.hypot(cc - c, rr - r); if (d <= rad && d > 0) this.after(30 + d * 62, () => this.hit(cc, rr)) }
    for (const p of this.all()) { const dx = p.x - c, dy = p.y - r, d = Math.hypot(dx, dy); if (d > rad && d < rad + 2.4) { p.sq = .16; p.sv = 3.4 / d } }
  }
  common() { const n = Array(6).fill(0); for (const p of this.all()) if (p.sp !== 'prism') n[p.t]++; for (const g of this.goals) if (g.left > 0) n[g.t] += 3; return n.indexOf(Math.max(...n)) }
  /** The prism swells over the board, throws a ray at every candy of one colour, then bursts. */
  prism(c: number, r: number, t: number, _from: number, turn?: Special) {
    play.magic(); const x = this.px(c), y = this.py(r); this.big = { x, y, t: 0, s: 1 }; this.shake = Math.max(this.shake, .8); fx.glow(x, y, 330, '#ffd27a', 1); fx.ring(x, y, 150, '#ffd0ff', .8)
    const hits: [number, number][] = []; this.g.forEach((row, rr) => row.forEach((cell, cc) => { if (cell?.p && cell.p.t === t && cell.p.sp !== 'prism') hits.push([cc, rr]) })); hits.sort(() => Math.random() - .5)
    const hues = ['#ff6a5a', '#ffd23a', '#8cf04a', '#5af0f4', '#6aa4ff', '#f07cff']
    hits.forEach(([cc, rr], i) => this.after(360 + i * 58, () => { const p = this.at(cc, rr)?.p; if (!p) return; const X = this.px(cc), Y = this.py(rr); p.hold = 1; p.sv = -5; fx.beam(x, y, X, Y, hues[i % 6], .55, 0, 9); fx.sparks(X, Y, hues[i % 6], 6, .8); play.match(i % 10); if (turn) p.sp = turn === 'bomb' ? 'bomb' : Math.random() < .5 ? 'h' : 'v' }))
    const end = 520 + hits.length * 58
    this.after(end, () => { this.big = null; play.boom(); fx.ring(x, y, 230, '#fff3b0', .6); fx.glow(x, y, 420, '#ff9af0', .5); fx.sparks(x, y, '#fff0a0', 30, 1.8); for (const n of ['g_heart', 'g_star', 'g_drop', 'g_leaf', 'g_flower']) fx.crumble(n, x, y, 5, 1.7, 14); this.shake = 1.4; hits.forEach(([cc, rr], i) => this.after(i * 24, () => { const p = this.at(cc, rr)?.p; if (p) { p.hold = 0; this.hit(cc, rr) } })) })
  }

  // ---- falling ----
  drop() {
    const start = new Map<number, number>(), spawned = Array(N).fill(0)
    const top = (c: number) => { for (let r = 0; r < N; r++) if (this.g[r][c]) return r; return -1 }
    const starved = (c: number, r: number) => { for (let k = r - 1; k >= 0; k--) { const q = this.at(c, k); if (!q) return false; if (q.b) return true; if (q.p) return false } return false }
    for (let pass = 0; pass < 60; pass++) {
      let moved = false; const done = new Set<number>()
      const go = (p: Piece, c: number, r: number) => { this.g[r][c]!.p = p; p.path.push([c, r]); done.add(p.id); if (!start.has(p.id)) { start.set(p.id, pass); p.wait = Math.max(p.wait, pass * .045) } moved = true }
      for (let r = N - 1; r >= 0; r--) for (let c = 0; c < N; c++) {
        const cell = this.g[r][c]; if (!cell || cell.p || cell.b) continue; const up = this.at(c, r - 1)
        if (up?.p && !done.has(up.p.id)) { const p = up.p; up.p = undefined; go(p, c, r) }
        else if (r === top(c)) { const p = this.make(this.pick(), c, r - 1 - spawned[c]++ * 1.02); go(p, c, r); p.wait = 0 }
        else if (starved(c, r)) for (const d of Math.random() < .5 ? [-1, 1] : [1, -1]) { const q = this.at(c + d, r - 1); if (q?.p && !q.b && !done.has(q.p.id)) { const p = q.p; q.p = undefined; go(p, c, r); break } }
      }
      if (!moved) break
    }
  }
  pick() { const open = this.goals.filter(g => g.left > 0); return open.length && Math.random() < .04 ? open[(Math.random() * open.length) | 0].t : (Math.random() * 6) | 0 }

  // ---- turns ----
  async settle(key?: [number, number][]) {
    for (;;) {
      const found = this.find(); if (!found.length) break; this.chain++; const c0 = this.chain
      play.match(c0 - 1); const near = new Set<string>()
      for (const m of found) {
        const spot = m.sp ? (key?.find(k => m.cells.some(q => q[0] === k[0] && q[1] === k[1])) ?? m.key ?? m.cells[m.cells.length >> 1]) : undefined
        for (const [c, r] of m.cells) for (const [dc, dr] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (this.at(c + dc, r + dr)?.b) near.add(`${c + dc},${r + dr}`)
        if (spot) { // the candies pour into one spot and come out as a special
          const X = this.px(spot[0]), Y = this.py(spot[1]); const boom: [number, number, Piece][] = []
          for (const [c, r] of m.cells) { const p = this.at(c, r)?.p; if (!p) continue; if (p.sp) { boom.push([c, r, p]); this.g[r][c]!.p = undefined; continue } this.g[r][c]!.p = undefined; this.collect(p.t, this.px(c), this.py(r)); if (c !== spot[0] || r !== spot[1]) fx.fly(candy(p.t), { x: this.px(c), y: this.py(r) }, { x: X, y: Y }, { size: 44, life: .17, bend: 0, color: TINT[p.t] }) }
          const n = this.make(m.t, spot[0], spot[1], m.sp); n.s = .3; n.sv = -7; this.g[spot[1]][spot[0]]!.p = n; this.gain(100, X, Y - 14, '#ffe98a', 23); this.after(150, () => { fx.ring(X, Y, 62, TINT[m.t], .4); fx.glow(X, Y, 130, '#ffe08a', .4); fx.sparks(X, Y, '#fff0a0', 12, .9); play.star(1) }); boom.forEach(([c, r, p]) => this.fire(p, c, r))
        } else { m.cells.forEach(([c, r], i) => this.after(i * 20, () => this.hit(c, r))); const [c, r] = m.cells[m.cells.length >> 1]; this.tally(this.px(c), this.py(r)) }
      }
      this.after(60, () => near.forEach(k => { const [c, r] = k.split(',').map(Number); this.damage(c, r) }))
      const words = ['', '', 'Lovely!', 'Magical!', 'Spellbound!', 'Enchanting!', 'Legendary!']; if (c0 > 1) this.hooks.cheer(words[Math.min(c0, 6)]); if (c0 > 1) this.hooks.joy(1)
      key = undefined; await this.quiet(); await wait(40); this.hooks.hud(); this.drop(); await this.quiet()
    }
  }
  async swap(a: [number, number], b: [number, number], free = false) {
    const A = this.at(...a), B = this.at(...b); if (this.busy || this.over || !A?.p || !B?.p) return false; this.busy = true; this.sel = null; this.hint = []; this.idle = 0; this.chain = 0
    const p = A.p, q = B.p, combo = p.sp === 'prism' || q.sp === 'prism' || (p.sp && q.sp); p.path = [[...b]]; q.path = [[...a]]; p.v = q.v = 9; p.lift = 1; A.p = q; B.p = p; play.tap(); await this.quiet()
    if (!combo && !this.find().length) { if (!free) { play.nope(); p.path = [[...a]]; q.path = [[...b]]; p.v = q.v = 9; A.p = p; B.p = q; await this.quiet(); p.sv = 3; q.sv = 3; this.busy = false; return false } }
    if (!free) { this.moves--; this.hooks.hud() }
    if (combo) { this.chain = 1; this.combine(p, q, b, a); await this.quiet(); this.hooks.hud(); this.drop(); await this.quiet() }
    await this.settle([b, a]); await this.finish(); return true
  }
  combine(p: Piece, q: Piece, at: [number, number], other: [number, number]) {
    const [c, r] = at; this.at(...at)!.p = undefined; const two = this.at(...other)!; this.hooks.joy(1)
    if (p.sp === 'prism' && q.sp === 'prism') { two.p = undefined; this.hooks.cheer('Heartlight!'); const x = this.px(c), y = this.py(r); this.big = { x, y, t: 0, s: 1.3 }; play.magic(); for (let i = 0; i < 4; i++) fx.ring(x, y, 280, ['#ff9af0', '#8cf04a', '#5af0f4', '#ffd95e'][i], .7, .4 + i * .12); this.after(560, () => { this.big = null; play.boom(); this.shake = 2; fx.glow(x, y, 520, '#ffd27a', .8) }); for (let rr = 0; rr < N; rr++) for (let cc = 0; cc < N; cc++) this.after(600 + Math.hypot(cc - c, rr - r) * 85, () => { const b = this.at(cc, rr)?.b; if (b) b.hp = 1; this.hit(cc, rr, true) }); return }
    if (p.sp === 'prism' || q.sp === 'prism') { const o = p.sp === 'prism' ? q : p; if (o === p) { two.p = undefined; this.at(...at)!.p = p; this.prism(other[0], other[1], o.t, 0, o.sp) } else this.prism(c, r, o.t, 0, o.sp); if (o.sp) this.hooks.cheer('Prismatic!'); return }
    two.p = undefined; const rockets = [p, q].filter(z => z.sp === 'h' || z.sp === 'v').length; this.collect(p.t, this.px(c), this.py(r)); this.collect(q.t, this.px(c), this.py(r))
    if (rockets === 2) { this.rocket(c, r, 'h', p.t); this.rocket(c, r, 'v', q.t); this.hooks.cheer('Star Cross!') } else if (rockets === 1) { this.blast(c, r, 1, p.t); this.after(120, () => { this.rocket(c, r, 'h', p.t, 1); this.rocket(c, r, 'v', q.t, 1) }); this.hooks.cheer('Comet Storm!') } else { this.blast(c, r, 2.9, p.t); this.after(260, () => this.blast(c, r, 1.5, q.t)); this.hooks.cheer('Big Bloom!') }
  }
  async finish() {
    if (!this.over && this.goals.every(g => g.left <= 0)) { this.over = true; await this.finale(); return }
    if (!this.over && this.moves <= 0) { this.over = true; this.hooks.hud(); play.lose(); await wait(900); this.hooks.end(false); return }
    let k = 0; while (!this.options().length && k++ < 20) await this.shuffle(); this.busy = false; this.idle = 0; this.hooks.hud()
  }
  /** Every move left becomes a striped or wrapped candy, then they all go off. */
  async finale() {
    this.hooks.cheer('Realm Restored!'); this.hooks.joy(1); play.win(); await wait(900); const from = this.hooks.movesAt(); let left = Math.min(this.moves, 9); const step = Math.ceil(this.moves / Math.max(1, left))
    while (left-- > 0) { const pool = this.g.flatMap((row, r) => row.flatMap((q, c) => q?.p && !q.p.sp ? [[c, r] as [number, number]] : [])); if (!pool.length) break; const [c, r] = pool[(Math.random() * pool.length) | 0], p = this.at(c, r)!.p!; this.moves = Math.max(0, this.moves - step); this.hooks.hud(); fx.fly(img.star, from, { x: this.px(c), y: this.py(r) }, { size: 30, life: .34, done: () => { p.sp = Math.random() < .3 ? 'bomb' : Math.random() < .5 ? 'h' : 'v'; p.sv = -7; fx.ring(this.px(c), this.py(r), 52, '#ffe08a', .35); play.star(left % 3) } }); await wait(130) }
    this.moves = 0; this.hooks.hud(); await wait(520); this.chain = 2; this.g.forEach((row, r) => row.forEach((q, c) => { if (q?.p?.sp) this.after(Math.random() * 700, () => this.hit(c, r)) })); await this.quiet(); this.drop(); await this.quiet(); await this.settle(); await wait(500); this.hooks.end(true)
  }
  async shuffle() { this.hooks.cheer('Shuffle!'); play.whoosh(); const list = this.all().filter(p => !p.sp), ts = list.map(p => p.t).sort(() => Math.random() - .5); list.forEach((p, i) => { p.sv = 6; this.after(140 + i * 9, () => { p.t = ts[i]; p.sv = -5 }) }); await this.quiet(); await this.settle() }

  // ---- boosters and the fox's wand ----
  async use(tool: Tool, c: number, r: number) {
    const cell = this.at(c, r); if (this.busy || !cell || (!cell.p && !cell.b)) return false; if ((tool === 'prism') && !cell.p) return false; this.busy = true; this.chain = 1; this.tool = null; const x = this.px(c), y = this.py(r)
    if (tool === 'hammer') { this.swing = { x, y, t: 0 }; await wait(430); play.boom(); this.shake = 1.1; fx.ring(x, y, 78, '#ffe08a', .4); fx.sparks(x, y, '#ffd95e', 16, 1.2); fx.smoke(x, y, 4, 44); if (cell.b) cell.b.hp = 1; this.hit(c, r) }
    if (tool === 'rocket') { this.rocket(c, r, 'h', cell.p?.t ?? 2); this.rocket(c, r, 'v', cell.p?.t ?? 2); this.hit(c, r) }
    if (tool === 'prism') { cell.p!.sp = 'prism'; cell.p!.sv = -8; fx.ring(x, y, 80, '#ffb0ff', .5); fx.sparks(x, y, '#ffd0ff', 18, 1); play.magic(); await wait(350); this.busy = false; this.hooks.hud(); return true }
    await this.quiet(); this.hooks.hud(); this.drop(); await this.quiet(); await this.settle(); await this.finish(); return true
  }
  async cast() {
    if (this.busy || this.charge < 1 || this.over) return; this.busy = true; this.charge = 0; this.hooks.hud(); this.hooks.cheer('Star Wand!'); play.magic(); const from = this.hooks.avatarAt(), pool = this.g.flatMap((row, r) => row.flatMap((q, c) => q?.p && !q.p.sp ? [[c, r] as [number, number]] : [])).sort(() => Math.random() - .5).slice(0, 4)
    pool.forEach(([c, r], i) => this.after(i * 130, () => fx.fly(img.star, from, { x: this.px(c), y: this.py(r) }, { size: 32, life: .5, done: () => { const p = this.at(c, r)?.p; if (p) { p.sp = (['h', 'bomb', 'v', 'h'] as Special[])[i]; p.sv = -7 } fx.ring(this.px(c), this.py(r), 56, '#ffe08a', .4); fx.sparks(this.px(c), this.py(r), '#ffe08a', 12, .9); play.star(i) } }))); await wait(1250); this.busy = false; this.idle = 0
  }
  swing: { x: number; y: number; t: number } | null = null

  // ---- time ----
  step(dt: number) {
    this.time += dt; this.intro += dt; this.shake = Math.max(0, this.shake - dt * 3.2); const due = this.events.filter(e => e.at <= this.time); if (due.length) { this.events = this.events.filter(e => e.at > this.time); due.forEach(e => e.f()) }
    if (!this.busy) { this.idle += dt; if (this.idle > 5 && !this.hint.length) { const o = this.options(); if (o.length) { const h = o[(Math.random() * o.length) | 0]; this.hint = [[h[0], h[1]], [h[2], h[3]]] } } }
    const goal = 1 - this.goals.reduce((a, g) => a + g.left / g.need, 0) / this.goals.length; this.bloom = this.bloom.map((b, i) => { const want = goal * 12 > i + .2 ? 1 : 0; if (want && b < .02) this.after(1, () => { const [x, y] = this.vine(i); fx.sparks(x, y, '#ffb0ee', 10, .7); fx.ring(x, y, 34, '#ffc6f4', .4) }); return b + (want - b) * Math.min(1, dt * (want ? 5 : 2)) })
    if (this.big) this.big.t += dt; if (this.swing) { this.swing.t += dt; if (this.swing.t > .7) this.swing = null } this.popups = this.popups.filter(p => (p.t += dt) < .85)
    for (const row of this.g) for (const c of row) if (c?.b) c.b.shake = Math.max(0, c.b.shake - dt * 4)
    for (const p of this.all()) {
      if (p.path.length) {
        if (p.wait > 0) p.wait -= dt
        else { p.v = Math.min(19, p.v + 46 * dt); let go = p.v * dt; while (go > 0 && p.path.length) { const [tx, ty] = p.path[0], dx = tx - p.x, dy = ty - p.y, d = Math.hypot(dx, dy); if (d <= go) { p.x = tx; p.y = ty; go -= d; p.path.shift() } else { p.x += dx / d * go; p.y += dy / d * go; go = 0 } } if (!p.path.length) { p.sv += p.v * .36; p.v = 0; p.lift = 0 } }
      }
      p.sv += (-p.sq * 420 - p.sv * 15) * dt; p.sq += p.sv * dt; p.sq = Math.max(-.32, Math.min(.36, p.sq)); p.s += (1 - p.s) * Math.min(1, dt * 11); p.spin += dt
    }
  }
  /** Twelve buds sit around the tray and open as the goals fill. */
  vine(i: number): [number, number] { const w = N * S, x = this.ox, y = this.oy; return ([[x - 3, y + S * 1.25], [x + w + 2, y + S * .5], [x - 5, y + w - 8], [x + w + 3, y + w - 6], [x + S * .8, y - 4], [x + w - S, y - 7], [x - 7, y + S * 3], [x + w + 6, y + S * 2.6], [x + S * 2, y + w + 7], [x + w - S * 2, y + w + 8], [x - 6, y + S * 4.8], [x + w + 6, y + S * 4.7]] as [number, number][])[i] }
}

let tray: { c: HTMLCanvasElement; k: number } | null = null
function trayPath(x: CanvasRenderingContext2D, o: number, q = 15) {
  const w = N * S + o, a = -o, L = S - o, R0 = q; x.beginPath(); x.moveTo(L + R0, a); x.lineTo(w - R0, a); x.arcTo(w, a, w, a + R0, R0); x.lineTo(w, w - R0); x.arcTo(w, w, w - R0, w, R0); x.lineTo(a + R0, w); x.arcTo(a, w, a, w - R0, R0); x.lineTo(a, S - o + R0); x.arcTo(a, S - o, a + R0, S - o, R0); x.lineTo(L - R0, S - o); x.arcTo(L, S - o, L, S - o - R0, R0); x.lineTo(L, a + R0); x.arcTo(L, a, L + R0, a, R0); x.closePath()
}
function trayArt(k: number) {
  if (tray?.k === k) return tray.c; const P = 26, c = document.createElement('canvas'); c.width = c.height = Math.ceil((N * S + P * 2) * k); const x = c.getContext('2d')!; x.scale(k, k); x.translate(P, P)
  x.save(); x.shadowColor = 'rgba(255,150,230,.75)'; x.shadowBlur = 20 * k; trayPath(x, 7, 17); x.fillStyle = '#2b1c4e'; x.fill(); x.restore()
  trayPath(x, 7, 17); const g = x.createLinearGradient(0, 0, 0, N * S); g.addColorStop(0, '#33225cf2'); g.addColorStop(.5, '#291a4df2'); g.addColorStop(1, '#1e1240f2'); x.fillStyle = g; x.fill(); x.save(); x.clip()
  const v = x.createRadialGradient(N * S / 2, N * S / 2, 20, N * S / 2, N * S / 2, N * S * .7); v.addColorStop(0, 'rgba(150,80,220,.38)'); v.addColorStop(1, 'rgba(20,6,50,.25)'); x.fillStyle = v; x.fillRect(-20, -20, N * S + 40, N * S + 40)
  x.lineWidth = 1; for (let i = 0; i <= N; i++) { x.strokeStyle = 'rgba(146,118,220,.42)'; x.beginPath(); x.moveTo(i * S, -8); x.lineTo(i * S, N * S + 8); x.moveTo(-8, i * S); x.lineTo(N * S + 8, i * S); x.stroke() }
  for (let i = 1; i < N; i++) for (let j = 1; j < N; j++) { x.fillStyle = 'rgba(214,190,255,.40)'; x.beginPath(); x.arc(i * S, j * S, 1.5, 0, 7); x.fill() } x.restore()
  for (const [w, col] of [[7, '#5a1c3e'], [5, '#d98a96'], [2.6, '#ffd9d2'], [1, '#fffaf0']] as const) { trayPath(x, 7, 17); x.lineWidth = w; x.strokeStyle = col; x.stroke() }
  tray = { c, k }; return c
}
export function draw(x: CanvasRenderingContext2D, m: Match, k: number, w: number, h: number) {
  x.setTransform(k, 0, 0, k, 0, 0); x.clearRect(0, 0, w, h); const sh = Math.min(1.6, m.shake), T = m.time; x.translate(Math.sin(T * 71) * sh * 3.4, Math.cos(T * 59) * sh * 3.4)
  const rise = Math.min(1, m.intro / .5), e = 1 - (1 - rise) ** 3; x.globalAlpha = e; x.drawImage(trayArt(k), m.ox - 26, m.oy - 26 + (1 - e) * 40, N * S + 52, N * S + 52); x.globalAlpha = 1
  const mark = (c: number, r: number, col: string, a: number) => { x.fillStyle = col; x.globalAlpha = a; x.beginPath(); x.roundRect(m.ox + c * S + 2, m.oy + r * S + 2, S - 4, S - 4, 10); x.fill(); x.globalAlpha = 1 }
  if (m.sel) mark(m.sel[0], m.sel[1], '#ffe9a0', .32 + .12 * Math.sin(T * 7)); if (m.tool) m.g.forEach((row, r) => row.forEach((q, c) => { if (q && (q.p || (q.b && m.tool !== 'prism' && m.tool !== 'hand'))) mark(c, r, '#fff0b0', .10 + .06 * Math.sin(T * 6 + c + r)) }))
  m.g.forEach((row, r) => row.forEach((q, c) => { if (!q?.b) return; const j = q.b.shake * Math.sin(T * 60) * 3, X = m.px(c) + j, Y = m.py(r), z = S * .985 * e, i = img[q.b.k === 'ice' ? 'g_ice' : 'g_crate']; x.drawImage(i, X - z / 2, Y - z / 2, z, z); if (q.b.k === 'ice') { const s = (T * .35 + c * .13 + r * .21) % 2.6; if (s < 1) { x.save(); x.beginPath(); x.roundRect(X - z / 2 + 2, Y - z / 2 + 2, z - 4, z - 4, 8); x.clip(); x.globalAlpha = .4 * Math.sin(Math.PI * s); x.fillStyle = '#fff'; x.translate(X - z + s * z * 2, Y); x.rotate(.5); x.fillRect(-5, -S, 10, S * 2); x.restore() } } else if (q.b.hp < 2) { x.strokeStyle = 'rgba(40,12,4,.85)'; x.lineWidth = 2; x.beginPath(); x.moveTo(X - 14, Y - 17); x.lineTo(X - 4, Y - 5); x.lineTo(X - 9, Y + 4); x.lineTo(X + 5, Y + 17); x.moveTo(X - 4, Y - 5); x.lineTo(X + 12, Y - 10); x.stroke() } }))
  const list = m.all().sort((a, b) => a.lift - b.lift)
  x.save(); x.beginPath(); x.rect(-40, m.oy - 8, w + 80, h); x.clip()
  for (const p of list) {
    if (p.y < -1.3) continue; const hinted = m.hint.some(q => Math.round(p.x) === q[0] && Math.round(p.y) === q[1]), sel = m.sel && m.sel[0] === p.x && m.sel[1] === p.y, X = m.px(p.x), Y = m.py(p.y), stretch = Math.min(.12, p.path.length ? p.v * .006 : 0)
    let s = p.s * (p.hold ? 1.16 + .06 * Math.sin(T * 34) : 1) * (p.lift ? 1.1 : 1) * (sel ? 1.08 + .05 * Math.sin(T * 9) : 1), rot = hinted ? Math.sin(T * 9) * .13 : sel ? Math.sin(T * 9) * .06 : 0; if (hinted) s *= 1.05 + .05 * Math.sin(T * 9)
    const zx = S * .90 * s * (1 + p.sq * .85 - stretch), zy = S * .90 * s * (1 - p.sq + stretch)
    x.save(); x.translate(X, Y + (p.sq > 0 ? p.sq * S * .4 : 0)); x.globalAlpha = .34; x.fillStyle = '#0c0424'; x.beginPath(); x.ellipse(0, S * .39, zx * .36, S * .075, 0, 0, 7); x.fill(); x.globalAlpha = 1; x.rotate(rot)
    if (p.sp || p.hold) { x.globalCompositeOperation = 'lighter'; x.globalAlpha = .55 + .25 * Math.sin(T * 4 + p.spin); const z = S * 1.55; x.drawImage(glowSprite(p.sp === 'prism' ? '#ffc0ff' : TINT[p.t]), -z / 2, -z / 2, z, z); x.globalCompositeOperation = 'source-over'; x.globalAlpha = 1 }
    if (p.sp === 'prism') x.rotate(Math.sin(T * 1.2) * .22); x.drawImage(candy(p.sp === 'prism' ? 0 : p.t, p.sp), -zx / 2, -zy / 2, zx, zy)
    if (p.sp && p.sp !== 'prism') for (let i = 0; i < 2; i++) { const a = T * 2.6 + p.spin + i * Math.PI, ax = p.sp === 'h' ? 1 : p.sp === 'v' ? .55 : .9, ay = p.sp === 'v' ? 1 : p.sp === 'h' ? .55 : .9; x.globalCompositeOperation = 'lighter'; x.drawImage(glowSprite('#ffe9a0'), Math.cos(a) * S * .46 * ax - 6, Math.sin(a) * S * .46 * ay - 6, 12, 12); x.globalCompositeOperation = 'source-over' } x.restore()
  }
  x.restore()
  for (let i = 0; i < 12; i++) { const [X, Y] = m.vine(i), b = m.bloom[i], bud = .34 * e, z = 40 * Math.max(bud, b * (1 + .22 * Math.sin(Math.min(1, b) * Math.PI))); x.save(); x.translate(X, Y); x.rotate(i * 1.3 + Math.sin(T * 1.3 + i) * .10); if (b < .5) x.globalAlpha = .7 * e; x.drawImage(img.i_bloom, -z / 2, -z / 2, z, z); x.restore() }
  if (m.big) { const b = m.big, g = Math.min(1, b.t / .34), z = S * (1 + 2.1 * (1 - (1 - g) ** 3)) * b.s * (1 + .05 * Math.sin(T * 30)); x.save(); x.translate(b.x, b.y); x.globalCompositeOperation = 'lighter'; for (let i = 0; i < 18; i++) { const a = i * Math.PI / 9 + T * .7 * (i % 2 ? 1 : -1), l = z * (.9 + .35 * Math.sin(T * 9 + i * 2)); const gr = x.createLinearGradient(0, 0, Math.cos(a) * l, Math.sin(a) * l); gr.addColorStop(0, '#fff3c0'); gr.addColorStop(.6, i % 3 ? '#ffb04a88' : '#f07cff88'); gr.addColorStop(1, '#ffb04a00'); x.fillStyle = gr; x.beginPath(); x.moveTo(0, 0); x.lineTo(Math.cos(a - .07) * l, Math.sin(a - .07) * l); x.lineTo(Math.cos(a + .07) * l, Math.sin(a + .07) * l); x.fill() } x.globalCompositeOperation = 'source-over'; x.rotate(b.t * 1.5); x.drawImage(img.prism, -z / 2, -z / 2, z, z); x.restore() }
  if (m.swing) { const s = m.swing, t = s.t, a = t < .28 ? -1.15 * Math.sin(t / .28 * Math.PI / 2) : t < .43 ? -1.15 + 1.75 * ((t - .28) / .15) ** 2 : .6 - Math.min(.35, (t - .43) * 1.5), z = 122; x.save(); x.globalAlpha = Math.min(1, (.7 - t) * 6, t * 9); x.translate(s.x + 46, s.y + 40); x.rotate(a - .12); x.drawImage(img.mallet, -z * .82, -z * .82, z, z); x.restore() }
  x.textAlign = 'center'; x.textBaseline = 'middle'; for (const p of m.popups) { const t = p.t / .85; x.globalAlpha = t < .7 ? 1 : (1 - t) / .3; const z = p.z * (t < .18 ? t / .18 * 1.2 : 1); x.font = `800 ${z}px "Alegreya Sans SC Game",sans-serif`; x.lineWidth = 4.5; x.strokeStyle = '#4d1062'; x.lineJoin = 'round'; x.strokeText(p.s, p.x, p.y - 32 * t); x.fillStyle = p.c; x.fillText(p.s, p.x, p.y - 32 * t) } x.globalAlpha = 1
}


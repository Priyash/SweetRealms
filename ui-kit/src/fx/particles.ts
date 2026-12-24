/**
 * One particle world for the whole kit. Candy crumbs, coins, petals and jewels are solid bodies with
 * gravity, spin, drag, bounce and (when asked) collisions; only sparks and shock rings add light.
 */
import { img } from '../art'
type Kind = 'pic' | 'turn' | 'spark' | 'glow' | 'ring' | 'beam' | 'mote' | 'smoke'
export interface P {
  kind: Kind; x: number; y: number; vx: number; vy: number; g: number; drag: number; rot: number; vr: number; flip: number; vf: number; size: number; life: number; age: number; delay: number
  pic?: CanvasImageSource; row?: number; color?: string; to?: { x: number; y: number }; bend?: number; done?: () => void; sx?: number; sy?: number; floor?: number; solid?: boolean; grow?: number; x2?: number; y2?: number; sway?: number; rest?: number; fade?: number
}
const R = Math.random, rnd = (a: number, b: number) => a + R() * (b - a)
export const reduced = () => matchMedia('(prefers-reduced-motion:reduce)').matches

const glowCache: Record<string, HTMLCanvasElement> = {}
export function glowSprite(color: string) {
  if (glowCache[color]) return glowCache[color]
  const c = document.createElement('canvas'); c.width = c.height = 128; const x = c.getContext('2d')!, g = x.createRadialGradient(64, 64, 0, 64, 64, 64)
  g.addColorStop(0, '#fff'); g.addColorStop(.18, color); g.addColorStop(.5, color + '55'); g.addColorStop(1, color + '00'); x.fillStyle = g; x.fillRect(0, 0, 128, 128); return glowCache[color] = c
}
/** Broken candy: irregular chunks clipped out of the real candy picture, with a lit cut edge. */
const crumbs: Record<string, HTMLCanvasElement[]> = {}
export function crumbSprites(name: string) {
  if (crumbs[name]) return crumbs[name]
  const src = img[name], out: HTMLCanvasElement[] = []
  for (let i = 0; i < 9; i++) {
    const c = document.createElement('canvas'); c.width = c.height = 72; const x = c.getContext('2d')!, n = 5 + (i % 3), pts: [number, number][] = []
    for (let k = 0; k < n; k++) { const a = (k + R() * .5) / n * 6.283, r = rnd(20, 33); pts.push([36 + Math.cos(a) * r, 36 + Math.sin(a) * r]) }
    x.beginPath(); pts.forEach((p, k) => k ? x.lineTo(...p) : x.moveTo(...p)); x.closePath(); x.save(); x.lineJoin = 'round'; x.clip()
    const w = src.naturalWidth || 320, a = i / 9 * 6.283; x.drawImage(src, w / 2 + Math.cos(a) * w * .16 - w * .17, w / 2 + Math.sin(a) * w * .16 - w * .17, w * .34, w * .34, 0, 0, 72, 72); x.restore()
    x.lineWidth = 4; x.strokeStyle = 'rgba(40,0,30,.35)'; x.stroke(); x.beginPath(); x.moveTo(...pts[n - 1]); x.lineTo(...pts[0]); x.lineTo(...pts[1]); x.lineWidth = 5; x.strokeStyle = 'rgba(255,255,255,.75)'; x.stroke(); out.push(c)
  }
  return crumbs[name] = out
}
let petalPics: HTMLCanvasElement[] = []
function petals() {
  if (petalPics.length) return petalPics
  for (const [a, b] of [['#ff9ae6', '#c23fb6'], ['#ffc4f1', '#e069cf'], ['#c99bff', '#7a3fd0']]) { const c = document.createElement('canvas'); c.width = 48; c.height = 60; const x = c.getContext('2d')!, g = x.createLinearGradient(8, 0, 40, 60); g.addColorStop(0, a); g.addColorStop(1, b); x.fillStyle = g; x.beginPath(); x.moveTo(24, 58); x.bezierCurveTo(-4, 38, 0, 4, 24, 3); x.bezierCurveTo(48, 4, 52, 38, 24, 58); x.fill(); x.strokeStyle = 'rgba(255,255,255,.55)'; x.lineWidth = 2; x.beginPath(); x.moveTo(24, 52); x.quadraticCurveTo(20, 28, 25, 10); x.stroke(); petalPics.push(c) }
  return petalPics
}
const TURN = { ruby: 0, sapphire: 1, emerald: 2, citrine: 3, amethyst: 4, pearl: 5, coin: 6 } as const
export type Turn = keyof typeof TURN

export class ParticleWorld {
  list: P[] = []; w = 390; h = 844; canvas?: HTMLCanvasElement; ctx?: CanvasRenderingContext2D; scale = 2; ambient: 'petals' | 'night' | 'none' = 'none'; shake = 0; last = 0; cap = 620; time = 0
  /** round obstacles that solid bodies bounce off, e.g. the score plaque */ walls: { x: number; y: number; w: number; h: number }[] = []
  attach(c: HTMLCanvasElement, w: number, h: number, dpr: number) { this.canvas = c; this.w = w; this.h = h; this.scale = dpr; c.width = Math.round(w * dpr); c.height = Math.round(h * dpr); this.ctx = c.getContext('2d')! }
  add(p: Partial<P> & { kind: Kind; x: number; y: number }) { const q: P = { vx: 0, vy: 0, g: 0, drag: 0, rot: 0, vr: 0, flip: 0, vf: 0, size: 12, life: 1, age: 0, delay: 0, ...p }; if (this.list.length < this.cap) this.list.push(q); else q.done?.(); return q }
  clear(keepAmbient = true) { this.list = keepAmbient ? this.list.filter(p => p.kind === 'mote' || p.sway) : []; this.walls = [] }

  crumble(name: string, x: number, y: number, n = 11, power = 1, size = 13) {
    if (reduced()) n = 3
    const pics = crumbSprites(name)
    for (let i = 0; i < n; i++) { const a = rnd(0, 6.283), v = rnd(70, 260) * power; this.add({ kind: 'pic', pic: pics[i % 9], x: x + Math.cos(a) * 9, y: y + Math.sin(a) * 9, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 130 * power, g: 980, drag: .7, rot: a, vr: rnd(-13, 13), flip: a, vf: rnd(5, 14), size: size * rnd(.55, 1.25), life: rnd(.55, 1.05), floor: y + rnd(120, 420), rest: .42 }) }
  }
  sparks(x: number, y: number, color = '#ffd95e', n = 9, power = 1) { if (reduced()) n = 3; for (let i = 0; i < n; i++) { const a = rnd(0, 6.283), v = rnd(60, 330) * power; this.add({ kind: 'spark', color, x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, g: 240, drag: 2.4, size: rnd(3, 8), life: rnd(.35, .85), vr: rnd(-5, 5) }) } }
  ring(x: number, y: number, size = 90, color = '#fff3b0', life = .42, delay = 0) { this.add({ kind: 'ring', x, y, size, color, life, delay }) }
  glow(x: number, y: number, size = 90, color = '#ffd95e', life = .4, delay = 0) { this.add({ kind: 'glow', x, y, size, color, life, delay }) }
  smoke(x: number, y: number, n = 5, size = 40) { for (let i = 0; i < n; i++) { const a = rnd(0, 6.28); this.add({ kind: 'smoke', x, y, vx: Math.cos(a) * 50, vy: Math.sin(a) * 50 - 20, drag: 2, size: size * rnd(.6, 1.2), life: rnd(.4, .8) }) } }
  beam(x: number, y: number, x2: number, y2: number, color: string, life = .5, delay = 0, size = 13) { this.add({ kind: 'beam', x, y, x2, y2, color, life, delay, size }) }
  treasure(kind: Turn, x: number, y: number, o: Partial<P> = {}) { return this.add({ kind: 'turn', row: TURN[kind], x, y, flip: rnd(0, 20), vf: rnd(14, 34), rot: rnd(-.4, .4), vr: rnd(-2, 2), size: 30, g: 1100, drag: .25, life: 3, rest: .5, ...o }) }
  /** A picture that arcs through the air to a target, shedding sparks, then lands. */
  fly(pic: CanvasImageSource | Turn, from: { x: number; y: number }, to: { x: number; y: number }, o: Partial<P> = {}) {
    const turn = typeof pic === 'string'; const dist = Math.hypot(to.x - from.x, to.y - from.y)
    return this.add({ kind: turn ? 'turn' : 'pic', ...(turn ? { row: TURN[pic as Turn], vf: 26 } : { pic: pic as CanvasImageSource }), x: from.x, y: from.y, sx: from.x, sy: from.y, to, bend: rnd(-90, 90), size: 34, life: .38 + dist / 900, vr: rnd(-3, 3), ...o })
  }
  /** Fountain of solid coins and jewels that fall, collide and pile up. */
  fountain(x: number, y: number, n: number, kinds: Turn[], floor: number, spread = 1) {
    if (reduced()) n = Math.min(n, 8)
    for (let i = 0; i < n; i++) this.treasure(kinds[i % kinds.length], x + rnd(-14, 14), y, { delay: i * .028, vx: rnd(-230, 230) * spread, vy: rnd(-720, -390), solid: true, floor, size: rnd(27, 40), life: rnd(4.6, 6.2), rest: .46, fade: .6 })
  }

  private drift(dt: number) {
    if (reduced()) return
    const petalsN = this.list.filter(p => p.sway).length, motes = this.list.filter(p => p.kind === 'mote').length
    if (this.ambient !== 'none' && petalsN < (this.ambient === 'petals' ? 12 : 7) && R() < dt * 2.4) { const p = petals(); this.add({ kind: 'pic', pic: p[(R() * 3) | 0], x: rnd(-20, this.w), y: -16, vx: rnd(8, 34), vy: rnd(26, 58), sway: rnd(14, 34), rot: rnd(0, 6), vr: rnd(-1.2, 1.2), flip: rnd(0, 6), vf: rnd(1.4, 3.2), size: rnd(9, 17), life: 22 }) }
    if (this.ambient !== 'none' && motes < (this.ambient === 'night' ? 26 : 16) && R() < dt * 9) this.add({ kind: 'mote', x: rnd(0, this.w), y: rnd(this.h * .12, this.h), vx: rnd(-9, 9), vy: rnd(-24, -7), size: rnd(4, 11), life: rnd(2.4, 5), color: R() < .7 ? '#ffd27a' : '#f39cff', rot: rnd(0, 6) })
  }
  step(dt: number) {
    this.time += dt; this.drift(dt); this.shake = Math.max(0, this.shake - dt * 2.8)
    const L = this.list
    for (const p of L) {
      if (p.delay > 0) { p.delay -= dt; continue }
      p.age += dt; p.rot += p.vr * dt; p.flip += p.vf * dt
      if (p.to) {
        const t = Math.min(1, p.age / p.life), e = t * t * (3 - 2 * t) * .35 + t * t * t * .65, nx = p.to.x - p.sx!, ny = p.to.y - p.sy!, d = Math.hypot(nx, ny) || 1, b = Math.sin(Math.PI * Math.sqrt(e)) * p.bend!
        p.x = p.sx! + nx * e - ny / d * b; p.y = p.sy! + ny * e + nx / d * b - Math.sin(Math.PI * t) * 26
        if (R() < .5 && !reduced()) this.add({ kind: 'spark', color: p.color ?? '#ffe08a', x: p.x, y: p.y, vx: rnd(-24, 24), vy: rnd(-10, 40), g: 60, size: rnd(2, 5), life: rnd(.25, .5) })
        continue
      }
      p.vy += p.g * dt; const k = Math.exp(-p.drag * dt); p.vx *= k; p.vy *= k; p.x += p.vx * dt; p.y += p.vy * dt
      if (p.sway) p.x += Math.sin(this.time * 1.1 + p.sway) * p.sway * dt
      if (p.floor && p.y > p.floor && p.vy > 0) { p.y = p.floor; p.vy *= -(p.rest ?? .4); p.vx *= .78; p.vr *= .6; p.vf *= .55; if (Math.abs(p.vy) < 42) p.vy = 0 }
      if (p.solid) {
        const r = p.size * .42; if (p.x < r) { p.x = r; p.vx = Math.abs(p.vx) * .6 } else if (p.x > this.w - r) { p.x = this.w - r; p.vx = -Math.abs(p.vx) * .6 }
        for (const b of this.walls) if (p.vy > 0 && p.x > b.x && p.x < b.x + b.w && p.y + r > b.y && p.y - p.vy * dt + r <= b.y + 10) { p.y = b.y - r; p.vy *= -.42; p.vx += (p.x - b.x - b.w / 2) * 1.3; p.vf *= .7 }
      }
    }
    const S = L.filter(p => p.solid && p.delay <= 0)
    for (let i = 0; i < S.length; i++) for (let j = i + 1; j < S.length; j++) {
      const a = S[i], b = S[j], dx = b.x - a.x, dy = b.y - a.y, m = (a.size + b.size) * .37; if (Math.abs(dx) > m || Math.abs(dy) > m) continue
      const d = Math.hypot(dx, dy) || .01; if (d >= m) continue
      const nx = dx / d, ny = dy / d, o = (m - d) / 2; a.x -= nx * o; a.y -= ny * o; b.x += nx * o; b.y += ny * o
      const v = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny; if (v < 0) { const q = v * .72; a.vx += q * nx; a.vy += q * ny; b.vx -= q * nx; b.vy -= q * ny; a.vr -= q * nx * .02; b.vr += q * nx * .02 }
      if (a.floor && a.y > a.floor) a.y = a.floor; if (b.floor && b.y > b.floor) b.y = b.floor
    }
    this.list = L.filter(p => { if (p.age >= p.life) { p.done?.(); return false } return p.y < this.h + 60 })
  }
  draw() {
    const x = this.ctx; if (!x) return; const s = this.scale; x.setTransform(s, 0, 0, s, 0, 0); x.clearRect(0, 0, this.w, this.h)
    for (const p of this.list) {
      if (p.delay > 0) continue
      const t = p.age / p.life
      if (p.kind === 'pic') { const i = p.pic as HTMLCanvasElement, w = (i as unknown as HTMLImageElement).naturalWidth || i.width, h = (i as unknown as HTMLImageElement).naturalHeight || i.height, k = p.size / Math.max(w, h) * (p.to ? 1 + .35 * Math.sin(Math.PI * t) : 1); x.save(); x.globalAlpha = p.to ? 1 : p.sway ? Math.min(1, p.age * 2) : Math.min(1, (1 - t) * 3.2); x.translate(p.x, p.y); x.rotate(p.rot); if (p.vf) x.scale(.28 + .72 * Math.abs(Math.cos(p.flip)), 1); x.drawImage(i, -w * k / 2, -h * k / 2, w * k, h * k); x.restore() }
      else if (p.kind === 'turn') { const f = ((p.flip | 0) % 20 + 20) % 20, z = p.size * (p.to ? 1 + .3 * Math.sin(Math.PI * t) : 1) * 1.12; x.save(); x.globalAlpha = p.to ? 1 : Math.min(1, (p.life - p.age) / (p.fade ?? .4)); x.translate(p.x, p.y); x.rotate(p.rot); x.drawImage(img.turn, f * 104, p.row! * 104, 104, 104, -z / 2, -z / 2, z, z); x.restore() }
      else if (p.kind === 'smoke') { x.globalAlpha = (1 - t) * .34; const z = p.size * (1 + t); x.drawImage(glowSprite('#f4dcff'), p.x - z / 2, p.y - z / 2, z, z); x.globalAlpha = 1 }
    }
    x.globalCompositeOperation = 'lighter'
    for (const p of this.list) {
      if (p.delay > 0) continue
      const t = p.age / p.life, c = p.color ?? '#ffd95e'
      if (p.kind === 'glow') { const z = p.size * (.6 + .7 * t); x.globalAlpha = (1 - t) ** 1.4 * .85; x.drawImage(glowSprite(c), p.x - z / 2, p.y - z / 2, z, z) }
      else if (p.kind === 'mote') { const a = Math.sin(Math.PI * t) * (.6 + .4 * Math.sin(this.time * 5 + p.rot * 9)); x.globalAlpha = Math.max(0, a); const z = p.size * 1.9; x.drawImage(glowSprite(c), p.x - z / 2, p.y - z / 2, z, z) }
      else if (p.kind === 'spark') { x.globalAlpha = 1 - t * t; const z = p.size * (1.5 - t), sp = Math.hypot(p.vx, p.vy); x.save(); x.translate(p.x, p.y); if (sp > 70) { x.rotate(Math.atan2(p.vy, p.vx)); x.scale(1 + sp / 170, .55) } else x.rotate(p.rot); x.fillStyle = c; x.beginPath(); for (let i = 0; i < 8; i++) { const r = i % 2 ? z * .24 : z, a = i * Math.PI / 4; x.lineTo(Math.cos(a) * r, Math.sin(a) * r) } x.fill(); x.fillStyle = '#fff'; x.beginPath(); x.arc(0, 0, z * .3, 0, 7); x.fill(); x.restore() }
      else if (p.kind === 'ring') { const e = 1 - (1 - t) ** 3; x.globalAlpha = (1 - t) * .9; x.strokeStyle = c; x.lineWidth = 13 * (1 - t) + 1; x.beginPath(); x.arc(p.x, p.y, p.size * e, 0, 7); x.stroke(); x.strokeStyle = '#fff'; x.lineWidth = 3 * (1 - t); x.stroke() }
      else if (p.kind === 'beam') {
        const dx = p.x2! - p.x, dy = p.y2! - p.y, head = Math.min(1, t * 3.4), a = t < .3 ? 1 : 1 - (t - .3) / .7; x.lineCap = 'round'
        for (const [w, col, al] of [[p.size * 2.1, c, .3], [p.size, c, .85], [p.size * .36, '#ffffff', 1]] as const) { x.globalAlpha = a * al; x.strokeStyle = col; x.lineWidth = w * (1 - t * .55); x.beginPath(); x.moveTo(p.x, p.y); x.lineTo(p.x + dx * head, p.y + dy * head); x.stroke() }
        const z = p.size * 5; x.globalAlpha = a; x.drawImage(glowSprite(c), p.x + dx * head - z / 2, p.y + dy * head - z / 2, z, z)
      }
    }
    x.globalCompositeOperation = 'source-over'; x.globalAlpha = 1
  }
}
export const fx = new ParticleWorld()

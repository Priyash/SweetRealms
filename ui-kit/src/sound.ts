/** Tiny synthesised sound set: no audio files, starts after the first touch. */
let ctx: AudioContext | null = null, master: GainNode | null = null
export const sound = { on: true, buzz: true }
const buzz = (ms: number) => { if (sound.buzz) try { navigator.vibrate?.(ms) } catch { /* not offered */ } }
const wake = () => { if (!ctx) { try { ctx = new AudioContext(); master = ctx.createGain(); master.gain.value = .16; master.connect(ctx.destination) } catch { /* silent */ } } if (ctx?.state === 'suspended') ctx.resume().catch(() => {}) }
addEventListener('pointerdown', wake, { passive: true })
function tone(f: number, at = 0, len = .22, type: OscillatorType = 'sine', vol = 1, to = f) {
  if (!ctx || !master || !sound.on) return
  const t = ctx.currentTime + at, o = ctx.createOscillator(), g = ctx.createGain(); o.type = type; o.frequency.setValueAtTime(f, t); o.frequency.exponentialRampToValueAtTime(Math.max(20, to), t + len)
  g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + .008); g.gain.exponentialRampToValueAtTime(.001, t + len); o.connect(g).connect(master); o.start(t); o.stop(t + len + .02)
}
function noise(len = .3, vol = .6, from = 2400, to = 200) {
  if (!ctx || !master || !sound.on) return
  const b = ctx.createBuffer(1, ctx.sampleRate * len, ctx.sampleRate), d = b.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / d.length) ** 2
  const s = ctx.createBufferSource(), f = ctx.createBiquadFilter(), g = ctx.createGain(); s.buffer = b; f.type = 'lowpass'; f.frequency.setValueAtTime(from, ctx.currentTime); f.frequency.exponentialRampToValueAtTime(to, ctx.currentTime + len); g.gain.value = vol; s.connect(f).connect(g).connect(master); s.start()
}
const scale = [523, 587, 659, 784, 880, 1047, 1175, 1319, 1568, 1760]
export const play = {
  tap: () => tone(660, 0, .09, 'triangle', .7, 880),
  match: (n = 0) => { buzz(9); const f = scale[Math.min(n, 9)]; tone(f, 0, .28, 'sine', .9); tone(f * 1.5, .05, .24, 'triangle', .4) },
  nope: () => tone(240, 0, .16, 'triangle', .7, 170),
  boom: () => { buzz(28); noise(.5, 1.3, 1800, 90); tone(120, 0, .4, 'sine', 1.4, 42) },
  whoosh: () => noise(.32, .7, 5200, 500),
  crack: () => { noise(.12, .9, 7000, 2500); tone(1900, 0, .1, 'square', .14, 1200) },
  star: (n: number) => [0, 4, 7].forEach((s, i) => tone(523 * 2 ** ((s + n * 4) / 12), i * .05, .5, 'triangle', .8)),
  coin: () => { tone(1568, 0, .08, 'square', .16); tone(2093, .06, .2, 'square', .14) },
  win: () => [0, 4, 7, 12, 16, 19].forEach((s, i) => tone(392 * 2 ** (s / 12), i * .09, .7, 'triangle', .7)),
  lose: () => [7, 4, 0, -3].forEach((s, i) => tone(330 * 2 ** (s / 12), i * .17, .5, 'triangle', .6)),
  magic: () => scale.forEach((f, i) => tone(f * 1.5, i * .035, .4, 'sine', .3)),
}

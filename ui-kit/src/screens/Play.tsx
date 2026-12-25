import { useEffect, useRef, useState } from 'react'
import { url } from '../art'
import { Match, draw, candy, N, S, type Tool } from '../game/engine'
import { MeshArt } from '../fx/MeshArt'
import { fx } from '../fx/particles'
import { useGame, type Screen } from '../state'
import { Count, CreamCard, GlossyButton, RibbonPanel, RoundButton, Toggle, goldRim } from '../kit'
import { stageOf, useStage } from '../kit/stage'
import { play, sound } from '../sound'

const K = 386 / 1672
const TOOLS: { id: Tool; art: string; name: string; tip: string }[] = [
  { id: 'hammer', art: 'b_hammer', name: 'Hammer', tip: 'Tap anything to smash it' }, { id: 'hand', art: 'b_hand', name: 'Free swap', tip: 'Swap any two neighbours, no move used' },
  { id: 'prism', art: 'b_prism', name: 'Prism', tip: 'Tap a candy to turn it into a prism' }, { id: 'rocket', art: 'b_rocket', name: 'Rocket', tip: 'Tap a spot to clear its row and column' },
]
export function Play({ go }: { go: (s: Screen) => void }) {
  const { s, set } = useGame(), { h, scale } = useStage(), cv = useRef<HTMLCanvasElement>(null), hud = useRef<HTMLDivElement>(null), match = useRef<Match>(null!), [, tick] = useState(0), [words, setWords] = useState<{ id: number; w: string }[]>([]), [joy, setJoy] = useState(0), [cast, setCast] = useState(0), [menu, setMenu] = useState(false), pause = useRef(false), last = useRef('')
  pause.current = menu
  const oy = 264 + Math.max(0, (h - 844) * .42) - Math.max(0, 844 - h) * .22, foot = h - oy - N * S
  useEffect(() => {
    fx.clear(); fx.ambient = 'night'
    const spot = (sel: string, x = .5, y = .5) => () => stageOf(hud.current?.querySelector(sel) ?? null, x, y)
    const m = match.current = new Match({ hud: () => tick(n => n + 1), cheer: w => { const id = Math.random(); setWords(a => [...a.slice(-1), { id, w }]); setTimeout(() => setWords(a => a.filter(q => q.id !== id)), 1500) }, joy: () => setJoy(n => n + 1), goalAt: i => spot(`[data-goal="${i}"]`)(), movesAt: spot('[data-moves]'), avatarAt: () => ({ x: 57, y: 52 + 62 }),
      end: won => { const stars = m.score > 9000 ? 3 : m.score > 5200 ? 2 : 1; if (won) set(a => ({ last: { level: a.currentLevel, score: m.score, stars, coins: 60 + stars * 20, missed: [] }, coins: a.coins + 60 + stars * 20, stars: { ...a.stars, [a.currentLevel]: Math.max(stars, a.stars[a.currentLevel] ?? 0) }, events: { ...a.events, blossom: { ...a.events.blossom, progress: a.events.blossom.progress + 12 } }, extraMoves: 0 })); else set(a => ({ last: { level: a.currentLevel, score: m.score, stars: 0, coins: 0, missed: m.goals.filter(g => g.left > 0).map(g => ({ piece: ['heart', 'star', 'drop', 'leaf', 'flower', 'moon'][g.t], left: g.left })) }, extraMoves: 0 })); go(won ? 'win' : 'lose') } }, oy, 0)
    ;(window as unknown as { __match: Match }).__match = m
    if (saved.board && s.extraMoves) { Object.assign(m, { g: saved.board.g, goals: saved.board.goals, score: saved.board.score, bloom: saved.board.bloom, charge: saved.board.charge, moves: s.extraMoves, intro: 1 }); saved.board = null; set({ extraMoves: 0 }) } else saved.board = null
    const c = cv.current!, k = Math.min(3, (devicePixelRatio || 1) * scale); c.width = 390 * k; c.height = h * k; const x = c.getContext('2d')!; x.imageSmoothingQuality = 'high'; let raf = 0, t0 = performance.now()
    const loop = (t: number) => { raf = requestAnimationFrame(loop); const dt = Math.min(.034, (t - t0) / 1000); t0 = t; if (!pause.current) m.step(dt); draw(x, m, k, 390, h) }; raf = requestAnimationFrame(loop); tick(1)
    return () => { cancelAnimationFrame(raf); m.over = true; saved.board = m }
  }, []) // eslint-disable-line
  const m = match.current, low = m ? m.moves <= 5 && !m.over : false
  // ---- touch ----
  const from = useRef<[number, number] | null>(null), cell = (e: React.PointerEvent): [number, number] => { const r = cv.current!.getBoundingClientRect(), k = r.width / 390; return [Math.floor(((e.clientX - r.left) / k - m.ox) / S), Math.floor(((e.clientY - r.top) / k - m.oy) / S)] }
  const takeTool = async (t: Tool, c: number, r: number) => { if (await m.use(t, c, r)) set(a => ({ boosters: { ...a.boosters, [t]: a.boosters[t] - 1 } })) }
  const down = (e: React.PointerEvent) => {
    if (!m || m.busy || m.over) return; const [c, r] = cell(e), q = m.at(c, r); if (!q) { m.sel = null; return } e.currentTarget.setPointerCapture?.(e.pointerId); m.idle = 0; m.hint = []
    if (m.tool && m.tool !== 'hand') { const t = m.tool; takeTool(t, c, r); tick(n => n + 1); return } if (!q.p) { m.sel = null; return }
    if (m.sel && Math.abs(m.sel[0] - c) + Math.abs(m.sel[1] - r) === 1) { swap(m.sel, [c, r]); from.current = null; return } from.current = m.sel = [c, r]; q.p.sv = 2.4; play.tap()
  }
  const move = (e: React.PointerEvent) => { if (!from.current || !m || m.busy) return; const [c, r] = cell(e), f = from.current, dc = c - f[0], dr = r - f[1]; if (!dc && !dr) return; const to: [number, number] = Math.abs(dc) >= Math.abs(dr) ? [f[0] + Math.sign(dc), f[1]] : [f[0], f[1] + Math.sign(dr)]; from.current = null; if (m.at(...to)?.p) swap(f, to) }
  const swap = async (a: [number, number], b: [number, number]) => { const free = m.tool === 'hand'; m.tool = null; const ok = await m.swap(a, b, free); if (free && ok) set(q => ({ boosters: { ...q.boosters, hand: q.boosters.hand - 1 } })); tick(n => n + 1) }
  const goals = m?.goals ?? [], done = goals.length ? 1 - goals.reduce((a, g) => a + g.left / g.need, 0) / goals.length : 0, sc = m?.score ?? 0, marks = [2600, 5200, 9000], tool = TOOLS.find(t => t.id === m?.tool)
  return <div className="absolute inset-0 overflow-hidden">
    <div className="absolute inset-0 bg-cover bg-center" style={{ backgroundImage: `url(${url('winbg')})`, transform: 'scale(1.08)' }} />
    <div className="absolute inset-0" style={{ background: 'linear-gradient(180deg,#5a2ab0,#7a2fb8 45%,#3c1a86)', mixBlendMode: 'color', opacity: .34 }} />
    <img src={url('bloomr')} alt="" className="absolute w-[170px]" style={{ right: -34, top: oy - 128, filter: 'drop-shadow(0 6px 6px #12041f) brightness(' + (.62 + done * .5) + ')', animation: 'bob 7s infinite' }} /><img src={url('blooml')} alt="" className="absolute w-[176px]" style={{ left: -40, top: oy - 128, filter: 'drop-shadow(0 6px 6px #12041f) brightness(' + (.62 + done * .5) + ')', animation: 'bob 8s infinite reverse' }} />
    <img src={url('i_crystals')} alt="" className="absolute w-[120px]" style={{ left: -34, bottom: -22, filter: 'hue-rotate(62deg) saturate(1.25) drop-shadow(0 0 14px #7a5aff)' }} /><img src={url('i_crystals')} alt="" className="absolute w-[120px]" style={{ right: -34, bottom: -22, filter: 'hue-rotate(62deg) saturate(1.25) drop-shadow(0 0 14px #7a5aff)', scale: '-1 1' }} />
    <img src={url('blooml')} alt="" className="absolute w-[150px]" style={{ left: -44, bottom: foot - 128, transform: 'rotate(58deg)', filter: 'brightness(' + (.62 + done * .5) + ')' }} /><img src={url('bloomr')} alt="" className="absolute w-[140px]" style={{ right: -44, bottom: foot - 122, transform: 'rotate(-58deg)', filter: 'brightness(' + (.62 + done * .5) + ')' }} />
    <div className="absolute inset-0 transition-opacity duration-1000" style={{ opacity: .10 + done * .75, background: 'radial-gradient(circle at 50% 52%,rgba(255,150,220,.62),rgba(150,70,220,.30) 46%,transparent 74%)' }} />
    {low && <div className="absolute inset-0" style={{ background: 'radial-gradient(circle at 50% 50%,transparent 52%,rgba(220,30,60,.55))', animation: 'pulsebig 1s infinite' }} />}
    <div ref={hud} className="absolute left-[2px] top-[52px]" style={{ width: 386, height: 509 * K, animation: 'dropin .7s both' }}>
      <MeshArt rig="portrait" width={386} joy={joy} worry={low ? 1 : 0} grid={64} style={{ filter: 'drop-shadow(0 7px 6px rgba(14,2,30,.55))' }} />
      <button aria-label="Star wand" onClick={() => { if (m && m.charge >= 1) { setCast(c => c + 1); setJoy(j => j + 1); m.cast() } else setWords([{ id: Math.random(), w: 'Match to charge!' }]) }} className="absolute rounded-full" style={{ left: 55 - 54, top: 63 - 54, width: 108, height: 108 }}>
        <svg viewBox="0 0 108 108" className="absolute inset-0" style={{ filter: (m?.charge ?? 0) >= 1 ? 'drop-shadow(0 0 7px #ffe27a)' : 'none', animation: (m?.charge ?? 0) >= 1 ? 'pulsebig .8s infinite' : undefined }}><circle cx="54" cy="54" r="50" fill="none" stroke="#fff6c0" strokeWidth="4.5" strokeLinecap="round" strokeDasharray={`${314 * (m?.charge ?? 0)} 314`} transform="rotate(-90 54 54)" style={{ transition: 'stroke-dasharray .4s' }} opacity={(m?.charge ?? 0) > .01 ? 1 : 0} /></svg></button>
      <div className="t-title absolute text-center text-[20px] leading-none" style={{ left: 133, width: 140, top: 7 }}>Level {s.currentLevel}</div>
      <div className="absolute flex justify-around" style={{ left: 122, width: 184, top: 35 }}>{goals.map((g, i) => <div key={i} className="flex flex-col items-center"><img data-goal={i} src={url('g_' + ['heart', 'star', 'drop', 'leaf', 'flower', 'moon'][g.t])} alt="" key={'i' + g.left} className="h-[39px] w-[39px]" style={{ animation: g.left < g.need ? 'bump .26s' : undefined, filter: 'drop-shadow(0 2px 2px rgba(90,40,20,.5))' }} />{g.left > 0 ? <b className="t-ink -mt-[1px] text-[21px] leading-none">{g.left}</b> : <b className="mt-[1px] grid h-[19px] w-[19px] place-items-center rounded-full text-[14px] leading-none text-white" style={{ background: 'linear-gradient(#7fe03e,#268a14)', boxShadow: '0 0 0 1.5px #fff6d8,0 1px 3px #4a1526' }}>✓</b>}</div>)}</div>
      <div data-moves className="absolute text-center" style={{ left: 319, width: 60, top: 32 }}><div className="t-ink text-[14px] leading-none">Moves</div><div key={m?.moves} className="t-ink mt-[2px] text-[37px] leading-none" style={{ animation: low ? 'pulsebig .7s infinite' : 'bump .3s', color: low ? '#c3122b' : undefined }}>{m?.moves ?? 27}</div></div>
    </div>
    {/* score road with three stars that light as you pass them */}
    <div className="absolute left-[70px] right-[112px]" style={{ top: 188, animation: 'fadein .5s .5s both' }}><div className="h-[15px] rounded-full p-[2.5px]" style={{ background: goldRim, boxShadow: '0 3px 5px rgba(14,2,30,.6)' }}><div className="h-full overflow-hidden rounded-full bg-royal-night"><div className="relative h-full rounded-full transition-[width] duration-500" style={{ width: Math.min(100, sc / 9900 * 100) + '%', background: 'linear-gradient(180deg,#ffd0fb,#e34fe0 45%,#9a22b8)' }}><span className="absolute inset-x-1 top-[1px] h-[3px] rounded-full bg-white/70" /></div></div></div>
      {marks.map((v, i) => <img key={i + '' + (sc >= v)} src={url('star')} alt="" className="absolute -top-[9px] h-[32px] w-[33px]" style={{ left: `calc(${v / 9900 * 100}% - 16px)`, filter: sc >= v ? 'drop-shadow(0 0 6px #ffd45a)' : 'brightness(.42) saturate(.6) hue-rotate(230deg)', animation: sc >= v ? 'popin .5s' : undefined }} />)}
      <span className="t-title absolute -bottom-[21px] left-1/2 -translate-x-1/2 text-[16px] leading-none">{sc.toLocaleString('en-US')}</span></div>
    <canvas ref={cv} onPointerDown={down} onPointerMove={move} onPointerUp={() => { from.current = null }} className="absolute inset-0 h-full w-full touch-none" style={{ clipPath: `inset(${oy - 40}px 0 ${h - oy - N * S - 30}px 0)` }} />
    {/* lantern in the notch burns brighter as the goals fill; the baby dragon rides on the tray */}
    <div className="pointer-events-none absolute" style={{ left: 16, top: oy - 38, width: 42, height: 88, transformOrigin: '50% 0', animation: 'sway 3.6s ease-in-out infinite' }}><span className="halo absolute -inset-x-8 -inset-y-3" style={{ opacity: .35 + done * .65 }} /><img src={url('lantern')} alt="" className="relative h-full w-full object-contain" style={{ filter: `brightness(${.85 + done * .4}) drop-shadow(0 3px 3px #12041f)` }} /></div>
    <button aria-label="Pet the dragon" onClick={() => { setJoy(n => n + 1); play.star(1); fx.sparks(322, oy - 44, '#ffb0ff', 14, 1) }} className="absolute" style={{ left: 280, top: oy - 76, width: 88, height: 82, animation: joy ? undefined : 'dealt .7s .7s both' }}><span key={joy} className="block" style={{ animation: joy ? 'hop .7s' : undefined }}><MeshArt rig="dragon" width={88} joy={joy} grid={20} style={{ filter: 'drop-shadow(0 4px 3px #12041f)' }} /></span></button>
    <style>{'@keyframes sway{0%,100%{transform:rotate(-5deg)}50%{transform:rotate(5deg)}}@keyframes hop{0%,100%{transform:none}30%{transform:translateY(-18px) scale(.95,1.08)}60%{transform:translateY(0) scale(1.08,.92)}}'}</style>
    {/* booster medallions */}
    <div className="absolute inset-x-0 flex items-end justify-center gap-[5px]" style={{ bottom: Math.max(14, foot / 2 - 44), animation: 'dealt .6s .35s both' }}>
      <button aria-label="Pause" onClick={() => { play.tap(); setMenu(true) }} className="press mr-[2px] mb-[3px]"><img src={url('b_gear')} alt="" className="h-[58px] w-[58px]" style={{ filter: 'drop-shadow(0 4px 4px rgba(14,2,30,.6))' }} /></button>
      {TOOLS.map(t => { const on = m?.tool === t.id, n = s.boosters[t.id]; return <button key={t.id} aria-label={`${t.name}, ${n} left`} onClick={() => { if (!m || m.busy) return; play.tap(); if (!n) { go('shop'); return } m.tool = on ? null : t.id; m.sel = null; tick(q => q + 1) }} className="press relative" style={{ transform: on ? 'translateY(-9px) scale(1.12)' : undefined }}>{on && <span className="halo absolute -inset-4" />}<img src={url(t.art)} alt="" className="relative h-[74px] w-[74px]" style={{ filter: `drop-shadow(0 4px 4px rgba(14,2,30,.6))${n ? '' : ' saturate(.3)'}`, animation: on ? 'wob .7s infinite' : undefined }} /><Count size={29} style={{ position: 'absolute', right: -3, bottom: -3 }}>{n || '+'}</Count></button> })}
    </div>
    {tool && <div className="absolute inset-x-0 text-center" style={{ top: oy + N * S + 14 }}><span className="t-title rounded-full bg-royal-night/85 px-4 py-1 text-[16px]" style={{ boxShadow: '0 0 0 2px #eeb045' }}>{tool.tip}</span></div>}
    <div className="pointer-events-none absolute inset-x-0 z-30 text-center" style={{ top: oy + N * S / 2 - 40 }}>{words.map(w => <div key={w.id} className="absolute inset-x-0 whitespace-nowrap" style={{ animation: 'cheer 1.45s both' }}><span style={{ fontSize: w.w.length > 13 ? 38 : 52, lineHeight: 1, background: 'linear-gradient(180deg,#fff8d0 20%,#ffd23a 52%,#f0821e 86%)', WebkitBackgroundClip: 'text', color: 'transparent', filter: 'drop-shadow(0 0 1.5px #4d0b66) drop-shadow(0 0 1.5px #4d0b66) drop-shadow(0 2px 0 #6a1c7c) drop-shadow(0 5px 6px rgba(20,2,40,.7))' }}>{w.w}</span></div>)}</div>
    {menu && <div className="absolute inset-0 z-40 grid place-items-center bg-[#12041fcc]" style={{ animation: 'fadein .2s' }}><RibbonPanel title="Paused" look="collections" height={604} onClose={() => setMenu(false)}><Settings /><div className="mt-4 flex flex-col gap-3 px-6"><GlossyButton wide onClick={() => setMenu(false)}>Resume</GlossyButton><GlossyButton wide tone="purple" onClick={() => { saved.board = null; set(a => ({ run: a.run + 1 })) }}>Start again</GlossyButton><GlossyButton wide tone="red" onClick={() => { go('map') }}>Leave level</GlossyButton></div></RibbonPanel></div>}
    <span className="hidden">{cast}{last.current}</span>
  </div>
}
export const saved: { board: Match | null } = { board: null }
export function Settings() { const { s, set } = useGame(); return <CreamCard className="mx-1 mt-1 flex flex-col gap-2 px-4 py-3">{(['sound', 'music', 'haptics'] as const).map(k => <div key={k} className="t-ink flex items-center justify-between text-[20px] capitalize">{k === 'music' ? 'Falling petals' : k === 'haptics' ? 'Haptics' : 'Sound'}<Toggle label={k} on={s.settings[k]} onChange={() => { set(a => ({ settings: { ...a.settings, [k]: !a.settings[k] } })); if (k === 'sound') sound.on = !s.settings.sound; if (k === 'haptics') sound.buzz = !s.settings.haptics }} /></div>)}</CreamCard> }
void candy; void RoundButton

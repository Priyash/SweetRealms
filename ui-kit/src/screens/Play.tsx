import { useEffect, useRef, useState } from 'react'
import { url } from '../art'
import { NativeBoard, type BoardState } from '../board/native'
import { MeshArt } from '../fx/MeshArt'
import { fx, reduced } from '../fx/particles'
import { useGame, type Screen } from '../state'
import { Count, CreamCard, GlossyButton, RibbonPanel, Toggle, goldRim } from '../kit'
import { stageOf, useStage } from '../kit/stage'
import { play, sound } from '../sound'

const K = 386 / 1672, FRAME = 386, SURROUND = 1.3, VIEW = FRAME * SURROUND
const ART: Record<string, string> = { hammer: 'x_BoosterMallet', rockets: 'x_BoosterRockets', blast: 'x_BoosterBlast', prism: 'x_PrismaticSurge', swarm: 'x_ButterflyJewel', wand: 'x_BoosterStarWand', gift: 'x_BoosterGift', crate: 'x_BoosterCrate', shuffle: 'x_BoosterShuffle' }
const HEAR: Record<string, () => void> = { swap: play.tap, invalid_move: play.nope, match_3: () => play.match(0), match_4: () => play.match(3), match_5: () => play.match(5), cascade: () => play.match(4), blocker_hit: play.crack, blocker_break: play.crack, hammer: play.boom, prism: play.magic, wrapped_jewel: play.boom, overdrive: () => { play.boom(); play.win() }, surge: play.magic, shuffle: play.whoosh, reward: () => play.star(2), star_award: () => play.star(1) }
/** The board outlives the screen, so "Play On" comes back to the very same jewels. */
export const live: { board: NativeBoard | null; canvas: HTMLCanvasElement | null; level: number } = { board: null, canvas: null, level: 0 }
export function dropBoard() { live.board?.free(); live.board = null; live.canvas?.remove(); live.canvas = null }

export function Play({ go }: { go: (s: Screen) => void }) {
  const { s, set } = useGame(), { h, scale } = useStage(), host = useRef<HTMLDivElement>(null), hud = useRef<HTMLDivElement>(null), [g, setG] = useState<BoardState | null>(null), [joy, setJoy] = useState(0), [worry, setWorry] = useState(0), [menu, setMenu] = useState(false), [fail, setFail] = useState(''), pause = useRef(false), level = s.playLevel || s.currentLevel
  pause.current = menu
  const oy = Math.round(238 + Math.max(0, (h - 844) * .40) - Math.max(0, 844 - h) * .16), foot = h - oy - FRAME
  useEffect(() => {
    fx.clear(); fx.ambient = 'night'; let raf = 0, on = true, last = 0, before: BoardState | null = null, ended = false
    const begin = async () => {
      if (!live.board || !s.extraMoves) {
        dropBoard(); const c = document.createElement('canvas'); c.className = 'absolute inset-0 h-full w-full'; const px = Math.min(1500, Math.round(VIEW * Math.min(3, (devicePixelRatio || 1) * scale))); c.width = c.height = px; live.canvas = c; host.current!.prepend(c)
        const b = new NativeBoard(c); await b.start({ level, coins: s.coins, lives: s.lives, calm: reduced(), side: VIEW, surround: SURROUND }); if (!on) { b.free(); return } live.board = b; live.level = level
      } else { host.current!.prepend(live.canvas!); live.board.call('continue'); set({ extraMoves: 0 }) }
      const b = live.board!; (window as unknown as { __board: NativeBoard }).__board = b; setG(b.read()); last = performance.now(); let tick = 0
      const loop = (t: number) => {
        if (!on) return; raf = requestAnimationFrame(loop); const dt = Math.min(.05, (t - last) / 1000); last = t; if (pause.current || document.hidden) return; b.frame(dt)
        if (++tick % 4) return; const q = b.read(); for (const n of new Set(q.sounds)) HEAR[n]?.()
        if (before) {
          q.goals.forEach((a, i) => { const was = before!.goals[i]; if (was && a.art === was.art && a.left < was.left && a.art !== 'NodeStar') { const el = hud.current?.querySelector(`[data-goal="${i}"]`); if (el) { const p = stageOf(el); fx.sparks(p.x, p.y, '#ffe08a', 7, .55); if (!was.left || !a.left) fx.ring(p.x, p.y, 40, '#fff3b0', .4) } } })
          if (q.rare.length || (q.settled > before.settled && (q.cascades >= 3 || q.chain > 0))) setJoy(n => n + 1); setWorry(q.moves <= 5 && q.status === 'playing' ? 1 : 0)
        }
        if (!before || JSON.stringify({ ...q, sounds: 0, rare: 0 }) !== JSON.stringify({ ...before, sounds: 0, rare: 0 })) setG(q); before = q
        if (!ended && q.status !== 'playing' && !q.busy) {
          ended = true; setTimeout(() => {
            if (q.status === 'won') { set(a => ({ last: { level: q.level, score: q.score, stars: q.wonStars || q.stars, coins: Math.max(0, q.coins - a.coins), missed: [], cost: 0 }, coins: q.coins, stars: { ...a.stars, [q.level]: Math.max(q.wonStars || q.stars, a.stars[q.level] ?? 0) }, events: { ...a.events, blossom: { ...a.events.blossom, progress: Math.min(60, a.events.blossom.progress + 12) } }, extraMoves: 0 })); go('win') }
            else { set({ last: { level: q.level, score: q.score, stars: 0, coins: 0, missed: q.goals.filter(x => x.left > 0).map(x => ({ piece: 'x_' + x.art, left: x.left })), cost: q.cont }, coins: q.coins }); go('lose') }
          }, 650)
        }
      }; raf = requestAnimationFrame(loop)
    }
    begin().catch(e => setFail(String((e as Error).message ?? e))); return () => { on = false; cancelAnimationFrame(raf) }
  }, []) // eslint-disable-line
  const at = (e: React.PointerEvent) => { const r = e.currentTarget.getBoundingClientRect(), k = FRAME / r.width, m = (VIEW - FRAME) / 2; return [(e.clientX - r.left) * k + m, VIEW - ((e.clientY - r.top) * k + m)] as const }, held = useRef(false)
  const moves = g?.moves ?? 0, low = moves <= 5 && g?.status === 'playing', over = (g?.over ?? 0) > 0, picked = g?.boosters.find(b => b.id === g.picked), goals = g?.goals ?? []
  return <div className="absolute inset-0 overflow-hidden">
    <div className="absolute inset-0 bg-cover bg-center" style={{ backgroundImage: `url(${url('winbg')})`, transform: 'scale(1.08)' }} />
    <div className="absolute inset-0" style={{ background: 'linear-gradient(180deg,#5a2ab0,#7a2fb8 45%,#3c1a86)', mixBlendMode: 'color', opacity: .34 }} />
    <div className="absolute inset-0" style={{ background: 'radial-gradient(circle at 50% 55%,rgba(255,150,220,.38),rgba(150,70,220,.24) 46%,transparent 74%)' }} />
    <img src={url('bloomr')} alt="" className="absolute w-[190px]" style={{ right: -42, top: oy - 122, filter: 'drop-shadow(0 6px 6px #12041f)', animation: 'bob 7s infinite' }} /><img src={url('blooml')} alt="" className="absolute w-[196px]" style={{ left: -48, top: oy - 122, filter: 'drop-shadow(0 6px 6px #12041f)', animation: 'bob 8s infinite reverse' }} />
    <img src={url('blooml')} alt="" className="absolute w-[160px]" style={{ left: -48, bottom: foot - 116, transform: 'rotate(58deg)' }} /><img src={url('bloomr')} alt="" className="absolute w-[150px]" style={{ right: -48, bottom: foot - 110, transform: 'rotate(-58deg)' }} />
    <img src={url('i_crystals')} alt="" className="absolute w-[116px]" style={{ left: -34, bottom: -24, filter: 'hue-rotate(62deg) saturate(1.25) drop-shadow(0 0 14px #7a5aff)' }} /><img src={url('i_crystals')} alt="" className="absolute w-[116px]" style={{ right: -34, bottom: -24, filter: 'hue-rotate(62deg) saturate(1.25) drop-shadow(0 0 14px #7a5aff)', scale: '-1 1' }} />
    {low && <div className="absolute inset-0" style={{ background: 'radial-gradient(circle at 50% 50%,transparent 52%,rgba(220,30,60,.5))', animation: 'pulsebig 1s infinite' }} />}

    {/* the game's own board: nothing here redraws it */}
    <div ref={host} className="pointer-events-none absolute" style={{ left: 195 - VIEW / 2, top: oy + FRAME / 2 - VIEW / 2, width: VIEW, height: VIEW, filter: 'drop-shadow(0 10px 12px rgba(14,2,30,.5))' }} />
    <div data-board className="absolute touch-none" style={{ left: 2, top: oy, width: FRAME, height: FRAME }} onPointerDown={e => { if (menu || !live.board) return; held.current = true; e.currentTarget.setPointerCapture?.(e.pointerId); live.board.touch(0, ...at(e)) }} onPointerMove={e => { if (held.current) live.board?.touch(1, ...at(e)) }} onPointerUp={e => { if (held.current) live.board?.touch(2, ...at(e)); held.current = false }} onPointerCancel={() => { held.current = false }} />
    {!g && !fail && <div className="t-title absolute inset-x-0 text-center text-[22px]" style={{ top: oy + 170 }}>Laying the jewels…</div>}
    {fail && <CreamCard className="t-ink absolute left-[40px] w-[310px] px-5 py-4 text-center text-[18px]" style={{ top: oy + 130 }}>The board could not start: {fail}</CreamCard>}

    <div ref={hud} className="absolute left-[2px] top-[50px]" style={{ width: 386, height: 509 * K, animation: 'dropin .7s both' }}>
      <MeshArt rig="portrait" width={386} joy={joy} worry={worry} grid={64} style={{ filter: 'drop-shadow(0 7px 6px rgba(14,2,30,.55))' }} />
      <button aria-label="Show a move hint" onClick={() => { play.star(0); setJoy(n => n + 1); live.board?.call('hint') }} className="press absolute rounded-full" style={{ left: 1, top: 9, width: 108, height: 108 }}><span className="absolute bottom-[2px] right-[2px] grid h-[33px] w-[33px] place-items-center"><img src={url('medal')} alt="" className="absolute inset-0" /><img src={url('x_BoosterStarWand')} alt="" className="relative h-[22px]" /></span></button>
      <div className="t-title absolute text-center text-[20px] leading-none" style={{ left: 133, width: 140, top: 7 }}>Level {g?.level ?? level}</div>
      <div className="absolute flex justify-around" style={{ left: 120, width: 188, top: 34 }}>{goals.map((a, i) => <div key={a.art} className="flex flex-col items-center" style={{ minWidth: 40 }}><img data-goal={i} src={url('x_' + a.art)} alt="" key={'i' + (a.art === 'NodeStar' ? '' : a.left)} className="object-contain" style={{ height: goals.length > 3 ? 34 : 40, width: goals.length > 3 ? 36 : 42, animation: g?.busy ? 'bump .26s' : undefined, filter: 'drop-shadow(0 2px 2px rgba(90,40,20,.5))' }} />{a.left > 0 ? <b className="t-ink mt-[1px] leading-none" style={{ fontSize: goals.length > 3 || a.left > 9999 ? 17 : 21 }}>{a.left > 9999 ? (a.left / 1000).toFixed(1) + 'k' : a.left}</b> : <b className="mt-[1px] grid h-[19px] w-[19px] place-items-center rounded-full text-[14px] leading-none text-white" style={{ background: 'linear-gradient(#7fe03e,#268a14)', boxShadow: '0 0 0 1.5px #fff6d8,0 1px 3px #4a1526' }}>✓</b>}</div>)}</div>
      <div className="absolute text-center" style={{ left: 319, width: 60, top: 32 }}><div className="t-ink text-[14px] leading-none">Moves</div><div key={moves} data-moves className="t-ink mt-[2px] text-[37px] leading-none" style={{ animation: low ? 'pulsebig .7s infinite' : 'bump .3s', color: low ? '#c3122b' : undefined }}>{g ? moves : ''}</div></div>
    </div>
    {/* Prismatic Surge fills with every match; during Overdrive the same bar counts down the multiplied moves */}
    <div className="absolute left-[16px] flex items-center gap-[7px]" style={{ top: 178, width: 262, animation: 'fadein .5s .5s both' }}><img src={url(over ? 'x_HeartlightOverdrive' : 'x_PrismaticSurge')} alt="" className="h-[40px] w-[40px] object-contain" style={{ filter: 'drop-shadow(0 2px 3px #12041f)', animation: over || (g?.surge ?? 0) > .8 ? 'pulsebig .7s infinite' : undefined }} />
      <div className="h-[18px] flex-1 rounded-full p-[2.5px]" style={{ background: goldRim, boxShadow: '0 3px 5px rgba(14,2,30,.6)' }}><div className="h-full overflow-hidden rounded-full bg-royal-night"><div className="relative h-full overflow-hidden rounded-full transition-[width] duration-500" style={{ width: Math.max(5, (over ? (g!.over / 3) : g?.surge ?? 0) * 100) + '%', background: over ? 'linear-gradient(90deg,#ff5fb4,#ffd45a)' : 'linear-gradient(90deg,#ff4d8d,#ffb53a,#f7ee57,#4fe28a,#48b6ff,#c07bff)' }}><span className="absolute inset-x-1 top-[1.5px] h-[4px] rounded-full bg-white/65" /></div></div></div>
      <b className="t-title min-w-[38px] text-center leading-none" style={{ fontSize: over ? 25 : 15, color: over ? '#ffe27a' : undefined }}>{over ? '×' + g!.times : 'Surge'}</b></div>
    <div className="absolute flex" style={{ left: 60, top: 199, animation: 'fadein .5s .6s both' }}>{[0, 1, 2].map(i => <img key={i + '' + (i < (g?.stars ?? 3))} src={url('star')} alt="" className="h-[25px] w-[26px]" style={{ filter: i < (g?.stars ?? 3) ? 'drop-shadow(0 0 4px #ffd45a)' : 'brightness(.42) saturate(.6) hue-rotate(230deg)', animation: 'popin .4s' }} />)}<b className="t-title ml-2 self-center text-[17px] leading-none">{(g?.score ?? 0).toLocaleString('en-US')}</b></div>
    <button aria-label="Pet the dragon" onClick={() => { setJoy(n => n + 1); play.star(1); fx.sparks(326, oy - 40, '#ffb0ff', 14, 1) }} className="absolute" style={{ left: 284, top: oy - 72, width: 92, height: 86, animation: 'dealt .7s .7s both' }}><span key={joy} className="block" style={{ animation: joy ? 'hop .7s' : undefined }}><MeshArt rig="dragon" width={92} joy={joy} grid={20} style={{ filter: 'drop-shadow(0 4px 3px #12041f)' }} /></span></button>
    <style>{'@keyframes hop{0%,100%{transform:none}30%{transform:translateY(-18px) scale(.95,1.08)}60%{transform:translateY(0) scale(1.08,.92)}}'}</style>

    <div className="absolute inset-x-0 flex items-center pl-[8px]" style={{ bottom: Math.max(10, foot / 2 - 50), animation: 'dealt .6s .35s both' }}>
      <button aria-label="Pause" onClick={() => { play.tap(); setMenu(true) }} className="press mr-[4px] shrink-0"><img src={url('b_gear')} alt="" className="h-[58px] w-[58px]" style={{ filter: 'drop-shadow(0 4px 4px rgba(14,2,30,.6))' }} /></button>
      <div className="no-bar flex flex-1 gap-[4px] overflow-x-auto py-[14px] pl-[4px] pr-[16px]" style={{ WebkitMaskImage: 'linear-gradient(90deg,transparent,#000 6px,#000 93%,transparent)', maskImage: 'linear-gradient(90deg,transparent,#000 6px,#000 93%,transparent)' }}>{(g?.boosters ?? []).map((b, i) => { const on = g?.picked === b.id; return <button key={b.id} aria-label={`${b.title}, ${b.n} left`} onClick={() => { const r = live.board?.call('booster', i); if (r === -1) { play.nope(); go('shop') } else if (r) play.tap() }} className="press relative h-[74px] w-[74px] shrink-0" style={{ transform: on ? 'translateY(-7px) scale(1.12)' : undefined }}>{on && <span className="halo absolute -inset-4" />}<img src={url('medal')} alt="" className="absolute inset-0" style={{ filter: 'drop-shadow(0 4px 4px rgba(14,2,30,.6))' }} /><img src={url(ART[b.id])} alt="" className="absolute inset-0 m-auto h-[50px] w-[52px] object-contain" style={{ filter: 'drop-shadow(0 3px 2px rgba(14,2,30,.6))', animation: on ? 'wob .7s infinite' : undefined }} />{b.n > 0 ? <Count size={28} style={{ position: 'absolute', right: -1, bottom: -2 }}>{b.n}</Count> : <span className="t-title absolute -bottom-[3px] left-1/2 flex -translate-x-1/2 items-center gap-[2px] rounded-full px-[6px] py-[2px] text-[14px] leading-none" style={{ background: 'linear-gradient(180deg,#8d2fa6,#430d5c)', boxShadow: '0 0 0 1.5px #f3b94a' }}><img src={url('c_coin')} alt="" className="h-[14px]" />{b.cost}</span>}</button> })}</div></div>
    {picked && <div className="absolute inset-x-0 text-center" style={{ top: oy + FRAME + 4 }}><span className="t-title rounded-full bg-royal-night/90 px-4 py-1 text-[16px]" style={{ boxShadow: '0 0 0 2px #eeb045' }}>{picked.detail} Pick a jewel.</span></div>}
    {menu && <div className="absolute inset-0 z-40 grid place-items-center bg-[#12041fcc]" style={{ animation: 'fadein .2s' }}><RibbonPanel title="Paused" look="collections" height={604} onClose={() => setMenu(false)}><Settings /><div className="mt-4 flex flex-col gap-3 px-6"><GlossyButton wide onClick={() => setMenu(false)}>Resume</GlossyButton><GlossyButton wide tone="purple" onClick={() => { dropBoard(); set(a => ({ run: a.run + 1, extraMoves: 0 })) }}>Start again</GlossyButton><GlossyButton wide tone="red" onClick={() => go('map')}>Leave level</GlossyButton></div></RibbonPanel></div>}
  </div>
}
export function Settings() { const { s, set } = useGame(); return <CreamCard className="mx-1 mt-1 flex flex-col gap-2 px-4 py-3">{(['sound', 'music', 'haptics'] as const).map(k => <div key={k} className="t-ink flex items-center justify-between text-[20px]">{k === 'music' ? 'Falling petals' : k === 'haptics' ? 'Haptics' : 'Sound'}<Toggle label={k} on={s.settings[k]} onChange={() => { set(a => ({ settings: { ...a.settings, [k]: !a.settings[k] } })); if (k === 'sound') sound.on = !s.settings.sound; if (k === 'haptics') sound.buzz = !s.settings.haptics }} /></div>)}</CreamCard> }

import { useEffect, useRef, useState } from 'react'
import { url } from '../art'
import { MeshArt } from '../fx/MeshArt'
import { fx } from '../fx/particles'
import { CreamCard, GlossyButton, Ribbon, StarRating, RoundButton } from '../kit'
import { num, stageOf, useStage } from '../kit/stage'
import { play } from '../sound'
import { useGame, type Screen } from '../state'
const Forest = ({ dim = 0 }) => <><div className="absolute inset-0 bg-cover bg-center" style={{ backgroundImage: `url(${url('winbg')})` }} />{dim > 0 && <div className="absolute inset-0" style={{ background: `rgba(20,8,60,${dim})` }} />}</>
/** The four beats: stars slam in, ribbon snaps open, fox leaps up behind the plaque, treasure bursts and settles. */
export function Win({ go }: { go: (s: Screen) => void }) {
  const { s, set } = useGame(), { h } = useStage(), L = s.last, [score, setScore] = useState(0), [joy, setJoy] = useState(0), plaque = useRef<HTMLDivElement>(null), y0 = Math.max(56, (h - 760) / 2 + 26)
  useEffect(() => {
    fx.clear(); fx.ambient = 'night'; play.win(); const T: ReturnType<typeof setTimeout>[] = [], at = (ms: number, f: () => void) => T.push(setTimeout(f, ms))
    at(1500, () => { play.whoosh(); fx.sparks(60, y0 + 215, '#ff9af0', 14, 1.2); fx.sparks(330, y0 + 215, '#ff9af0', 14, 1.2) }); at(1950, () => { setJoy(1); play.magic(); fx.smoke(195, y0 + 470, 6, 90) })
    at(2100, () => { const t0 = performance.now(), dur = 1500, f = (t: number) => { const k = Math.min(1, (t - t0) / dur); setScore(Math.round(L.score * (1 - (1 - k) ** 3))); if (k < 1) requestAnimationFrame(f) }; requestAnimationFrame(f) })
    const burst = (n: number) => { const b = stageOf(plaque.current, 0, 0), e = stageOf(plaque.current, 1, 1); fx.walls = [{ x: b.x + 22, y: b.y + 12, w: e.x - b.x - 44, h: 20 }]; play.boom(); fx.shake = 1; fx.ring(195, b.y - 10, 210, '#ffe08a', .6); fx.glow(195, b.y - 20, 330, '#ffb84a', .6); fx.fountain(195, b.y - 16, n, ['coin', 'ruby', 'coin', 'amethyst', 'citrine', 'coin', 'emerald', 'sapphire'], h - 2, 1.25) }
    at(2300, () => burst(40)); at(3500, () => { play.star(2); fx.sparks(195, y0 + 505, '#ffe08a', 24, 1.4); fx.ring(195, y0 + 505, 120, '#fff3b0', .5) }); const again = setInterval(() => { if (!document.hidden) { setJoy(n => n + 1); burst(16) } }, 8200)
    return () => { T.forEach(clearTimeout); clearInterval(again); fx.walls = [] }
  }, []) // eslint-disable-line
  const land = (i: number, el: HTMLElement) => { const p = stageOf(el); fx.ring(p.x, p.y, 95, '#ffe9a0', .45); fx.glow(p.x, p.y, 200, '#ffc84a', .5); fx.sparks(p.x, p.y, '#ffe27a', 22, 1.5); for (let k = 0; k < 5; k++) fx.treasure('citrine', p.x, p.y, { vx: (Math.random() - .5) * 420, vy: -200 - Math.random() * 260, size: 17, life: 1.4 }); play.star(i) }
  return <div className="absolute inset-0 overflow-hidden"><Forest />
    <div className="absolute left-1/2 -translate-x-1/2" style={{ top: y0 - 130, width: 620, height: 620, background: `conic-gradient(from 0deg,${Array.from({ length: 24 }, (_, i) => `rgba(255,205,110,${i % 2 ? 0 : .13}) ${i * 15}deg ${(i + 1) * 15}deg`).join(',')})`, WebkitMaskImage: 'radial-gradient(closest-side,#000 12%,transparent 88%)', maskImage: 'radial-gradient(closest-side,#000 12%,transparent 88%)', animation: 'spin 60s linear infinite' }} />
    <div className="halo absolute left-1/2 -translate-x-1/2" style={{ top: y0 - 60, width: 430, height: 330, animation: 'pulsebig 3s infinite' }} />
    <div className="absolute inset-x-0" style={{ top: y0 }}><StarRating value={L.stars} size={117} animate onLand={land} /></div>
    <div className="absolute" style={{ left: 0, top: y0 + 143 }}><Ribbon width={390} size={36} animate>Level Complete!</Ribbon></div>
    <div className="absolute" style={{ left: 195 - 142 + 2, top: y0 + 236, width: 284, height: 200, animation: 'dealt .75s 1.9s both' }}><div className="absolute left-1/2 top-[10px] h-[250px] w-[330px] -translate-x-1/2" style={{ background: 'radial-gradient(closest-side,rgba(200,120,255,.75),rgba(140,60,220,.35) 55%,transparent)' }} /><MeshArt rig="goggles" width={284} joy={joy} className="relative" /></div>
    <img src={url('crystal')} alt="" className="absolute w-[62px]" style={{ left: 34, top: y0 + 372, filter: 'drop-shadow(0 0 12px #d06aff)', animation: 'bob 4s ease-in-out infinite' }} /><img src={url('crystal')} alt="" className="absolute w-[70px]" style={{ right: 26, top: y0 + 350, filter: 'drop-shadow(0 0 12px #d06aff)', animation: 'bob 4.6s ease-in-out infinite reverse', scale: '-1 1' }} />
    <div ref={plaque} className="absolute" style={{ left: 195 - 146, top: y0 + 418, width: 292, height: 124, animation: 'popin .6s 1.75s both' }}><img src={url('plaque')} alt="" className="h-full w-full" style={{ filter: 'drop-shadow(0 8px 8px rgba(20,4,40,.6))' }} /><div className="t-ink absolute inset-x-0 top-[17px] text-center text-[22px] leading-none">Score</div><div className="t-ink absolute inset-x-0 top-[40px] text-center text-[45px] leading-none">{num(score)}</div></div>
    <div className="absolute inset-x-0 flex justify-center gap-6" style={{ top: y0 + 551, animation: 'dealt .5s 2.6s both' }}>{[['c_coin', '+' + L.coins], ['i_bloom', '+12']].map(([a, n]) => <span key={a} className="t-title flex items-center gap-1.5 text-[23px]"><img src={url(a)} alt="" className="h-[34px]" />{n}</span>)}</div>
    <div className="absolute" style={{ left: 195 - 181, top: Math.min(y0 + 578, h - 176), width: 362, height: 152, animation: 'dealt .6s 2.9s both' }}><img src={url('nextbar')} alt="" className="absolute inset-0 h-full w-full" style={{ filter: 'drop-shadow(0 9px 8px rgba(10,2,30,.6))' }} />
      <button aria-label="Play this level again" onClick={() => { set(a => ({ run: a.run + 1 })); go('play') }} className="press absolute rounded-full" style={{ left: 12, top: 58, width: 88, height: 88 }} />
      <button onClick={e => { const p = stageOf(e.currentTarget); fx.sparks(p.x, p.y, '#d8ff9a', 24, 1.5); play.tap(); set(a => ({ currentLevel: Math.max(a.currentLevel, L.level + 1), run: a.run + 1 })); setTimeout(() => go('map'), 180) }} className="press absolute overflow-hidden rounded-full" style={{ left: 114, top: 59, width: 232, height: 78 }}><span className="absolute inset-y-0 left-0 w-[24%] bg-white/45 blur-[5px]" style={{ animation: 'sheen 3.4s infinite' }} /><b className="t-green relative text-[35px] leading-none">Next Level</b></button></div>
  </div>
}
export function Lose({ go }: { go: (s: Screen) => void }) {
  const { s, set, spend } = useGame(), L = s.last, [no, setNo] = useState(false), { h } = useStage(), dy = Math.max(0, (h - 700) / 2)
  useEffect(() => { fx.clear(); fx.ambient = 'night'; const t = setTimeout(() => { fx.crumble('g_heart', 195, 258 + dy, 16, 1.1, 17); fx.sparks(195, 258 + dy, '#ff8a7a', 14, 1); play.crack() }, 900); return () => clearTimeout(t) }, [])
  const retry = () => { set(a => ({ lives: Math.max(0, a.lives - 1), run: a.run + 1 })); go('play') }
  return <div className="absolute inset-0 overflow-hidden"><Forest dim={.5} />
    <div className="absolute inset-x-0 text-center" style={{ top: 66 + dy }}><div style={{ animation: 'ribbon .6s .1s both' }}><Ribbon width={390} size={33}>Out of Moves!</Ribbon></div></div>
    <div className="absolute left-1/2 z-10 w-[150px] -translate-x-1/2" style={{ top: 178 + dy, height: 140 }}><span className="halo absolute -inset-8" style={{ filter: 'hue-rotate(-40deg)' }} />{[0, 1].map(i => <img key={i} src={url('g_heart')} alt={i ? '' : 'Broken heart'} className="absolute inset-0 h-[140px] w-[150px]" style={{ clipPath: i ? 'polygon(50% 0,60% 22%,42% 40%,60% 58%,46% 76%,52% 100%,100% 100%,100% 0)' : 'polygon(0 0,50% 0,60% 22%,42% 40%,60% 58%,46% 76%,52% 100%,0 100%)', transformOrigin: '50% 95%', animation: `${i ? 'crackR' : 'crackL'} 3s .85s cubic-bezier(.3,1.4,.5,1) both` }} />)}</div>
    <style>{'@keyframes crackL{0%{transform:none}8%{transform:rotate(-13deg) translateX(-7px)}20%,100%{transform:rotate(-8deg) translateX(-4px)}}@keyframes crackR{0%{transform:none}8%{transform:rotate(13deg) translateX(7px)}20%,100%{transform:rotate(8deg) translateX(4px)}}'}</style>
    <CreamCard i={2} className="absolute left-[27px] w-[336px] px-5 pb-5 pt-[34px]" style={{ top: 296 + dy, borderRadius: 28, boxShadow: 'inset 0 2px 0 #fff, inset 0 -5px 9px rgba(176,104,56,.4), 0 0 0 5px #f0b545, 0 0 0 7px #a75d18, 0 14px 22px rgba(10,2,30,.6)' }}>
      <p className="t-ink text-center text-[21px] leading-tight">So close! Still to collect:</p>
      <div className="mt-2 flex justify-center gap-7">{L.missed.map(m => <span key={m.piece} className="flex flex-col items-center"><img src={url('g_' + m.piece)} alt={m.piece} className="h-[58px]" style={{ animation: 'bob 2.4s infinite', filter: 'drop-shadow(0 3px 3px rgba(90,40,20,.5))' }} /><b className="t-ink text-[26px] leading-none">{m.left}</b></span>)}</div>
      <GlossyButton size="lg" wide sheen className="mt-4" onClick={() => { if (spend(100)) { set({ extraMoves: 5 }); play.magic(); go('play') } else setNo(true) }}><span className="flex flex-col items-center leading-none"><b className="text-[23px] leading-none">Play On +5 Moves</b><span className="mt-[3px] flex items-center gap-1 text-[18px]"><img src={url('c_coin')} alt="coins" className="h-[21px]" />100</span></span></GlossyButton>
      {no && <p className="mt-2 text-center text-[17px] text-ruby-deep">Not enough coins yet. Visit the shop.</p>}
      <div className="mt-3 flex gap-3"><GlossyButton wide tone="purple" onClick={retry}>Retry <img src={url('c_heart')} alt="costs one life" className="h-[23px]" /></GlossyButton><GlossyButton wide tone="red" onClick={() => { set(a => ({ lives: Math.max(0, a.lives - 1) })); go('map') }}>Give Up</GlossyButton></div>
    </CreamCard>
    <RoundButton kind="close" size={50} className="absolute z-20" style={{ right: 14, top: 54 }} onClick={() => go('map')} />
  </div>
}

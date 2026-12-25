import { useEffect, useState } from 'react'
import { url } from '../art'
import { MeshArt } from '../fx/MeshArt'
import { fx } from '../fx/particles'
import { Medallion, ResourcePill } from '../kit'
import { stageOf, useStage } from '../kit/stage'
import { play } from '../sound'
import { useGame, type Screen } from '../state'
export function TopBar({ go, gear = true }: { go: (s: Screen) => void; gear?: boolean }) { const { s } = useGame()
  return <div className="absolute inset-x-0 top-[50px] z-30 flex items-center justify-between pl-[9px] pr-[7px]"><ResourcePill kind="heart" value={s.lives} max={s.livesMax} nextAt={s.nextLifeAt} endlessUntil={s.endlessUntil} onPlus={() => go('shop')} /><ResourcePill id="coins" kind="coin" value={s.coins} onPlus={() => go('shop')} /><ResourcePill id="gems" kind="gem" value={s.gems} onPlus={() => go('shop')} />
    {gear && <button aria-label="Style guide and settings" onClick={() => { play.tap(); go('kit') }} className="press"><img src={url('b_gear')} alt="" className="h-[43px] w-[43px]" style={{ filter: 'drop-shadow(0 3px 3px rgba(30,6,50,.55))' }} /></button>}</div> }
export function Home({ go }: { go: (s: Screen) => void }) {
  const { s } = useGame(), { h } = useStage(), [cast, setCast] = useState(0), z = Math.max(1, h / 844), pic = 590 * z, base = h - (h < 770 ? 114 : 124), short = h < 770, k = short ? .345 : .400, px = 195 - 798 * k / 2 + 10, fy = base - 128 - 621 * k, star = { x: px - 199 * k + 846 * k, y: fy + 330 * k }
  useEffect(() => {
    fx.clear(); fx.ambient = 'petals'
    const i = setInterval(() => { if (document.hidden) return; fx.sparks(star.x + Math.random() * 40 - 20, star.y + Math.random() * 40 - 20, '#ffe48a', 2, .35); if (Math.random() < .5) fx.glow(105 + Math.random() * 210, 118 + Math.random() * 120, 34, '#fff6c0', .5) }, 420)
    const c = setInterval(() => { if (!document.hidden) wand() }, 6800); return () => { clearInterval(i); clearInterval(c) }
  }, []) // eslint-disable-line
  const wand = () => { setCast(n => n + 1); setTimeout(() => { const { x, y } = star; fx.ring(x, y, 70, '#ffe08a', .5); fx.glow(x, y, 170, '#ffd95e', .55); for (let i = 0; i < 22; i++) { const a = -1.9 + i * .11; fx.add({ kind: 'spark', color: ['#ffe08a', '#ff9af0', '#9af0ff'][i % 3], x, y, vx: Math.cos(a) * (170 + (i % 5) * 45), vy: Math.sin(a) * (190 + (i % 4) * 50), g: 420, drag: .7, size: 4 + i % 5, life: 1.1 + (i % 4) * .2 }) } }, 330) }
  return <div className="absolute inset-0 overflow-hidden bg-sky">
    <div className="absolute inset-0" style={{ background: 'linear-gradient(180deg,#38309a,#5a4ac4 14%,#b98be0 40%,#6a4a9a 80%,#1c1034)' }} />
    <div className="absolute left-1/2" style={{ top: 0, transform: `translateX(calc(-50% - ${86 * z}px))` }}><MeshArt rig="castle" width={pic} grid={26} /></div>
    <img src={url('cloud1')} alt="" className="absolute opacity-60" style={{ left: -120, top: h * .33, width: 300, animation: 'drift 13s ease-in-out infinite alternate' }} /><img src={url('cloud2')} alt="" className="absolute opacity-55" style={{ right: -130, top: h * .47, width: 320, animation: 'drift 17s ease-in-out infinite alternate-reverse' }} />
    <div className="absolute inset-x-0 bottom-0" style={{ height: h * .33, background: 'linear-gradient(0deg,#170a30 22%,#2b1450cc 52%,transparent)' }} />
    <div className="absolute" style={{ left: 195 - (short ? 145 : 176), top: short ? 88 : 98 * z, width: short ? 290 : 352, animation: 'dropin .9s .05s both' }}><div style={{ animation: 'breathe 5s ease-in-out infinite' }}><img src={url('logo')} alt="SweetRealms" className="w-full" style={{ filter: 'drop-shadow(0 9px 8px rgba(40,10,80,.5))' }} /><span className="absolute inset-0 overflow-hidden" style={{ WebkitMaskImage: `url(${url('logo')})`, maskImage: `url(${url('logo')})`, WebkitMaskSize: '100% 100%', maskSize: '100% 100%' }}><span className="absolute inset-y-0 left-0 w-[22%] bg-white/60 blur-[7px]" style={{ animation: 'sheen 5s 1.2s infinite' }} /></span></div></div>
    <button aria-label="Wave to the fox" onClick={() => { play.magic(); wand() }} className="absolute" style={{ left: px - 199 * k, top: fy, width: 942 * k, height: 640 * k, animation: 'dealt .8s .25s both' }}>
      <span className="halo absolute" style={{ left: 846 * k - 78, top: 330 * k - 78, width: 156, height: 156, animation: 'pulsebig 2.2s infinite' }} /><MeshArt rig="wizard" width={942 * k} cast={cast} joy={cast} className="relative" style={{ filter: 'drop-shadow(0 8px 8px rgba(30,6,60,.45))' }} /></button>
    <button aria-label={`Play level ${s.currentLevel}`} onClick={e => { const p = stageOf(e.currentTarget); fx.sparks(p.x, p.y, '#d8ff9a', 26, 1.5); fx.ring(p.x, p.y, 190, '#eaffb0', .5); play.star(1); setTimeout(() => go('play'), 200) }} className="press absolute" style={{ left: px, top: base - 128, width: 798 * k, height: 302 * k, animation: 'dealt .7s .45s both' }}>
      <span className="absolute inset-0" style={{ animation: 'breathe 2.6s ease-in-out infinite' }}><img src={url('playplate')} alt="" className="absolute inset-0 h-full w-full" style={{ filter: 'drop-shadow(0 9px 8px rgba(20,4,40,.55))' }} /><span className="absolute overflow-hidden rounded-full" style={{ left: '7%', right: '7%', top: '14%', bottom: '16%' }}><span className="absolute inset-y-0 left-0 w-[20%] bg-white/45 blur-[5px]" style={{ animation: 'sheen 3.8s 1s infinite' }} /></span>
        <span className="t-green absolute text-center leading-none" style={{ left: 310 * k, right: 90 * k, top: 62 * k }}><b className="block leading-[.95]" style={{ fontSize: 107 * k }}>Play</b><b className="block" style={{ fontSize: 67 * k }}>Level {s.currentLevel}</b></span></span></button>
    <img src={url('blooml')} alt="" className="absolute -left-9 w-[150px]" style={{ bottom: 62, transform: 'rotate(38deg)', filter: 'drop-shadow(0 4px 4px #1c0838)' }} /><img src={url('bloomr')} alt="" className="absolute -right-10 w-[128px]" style={{ bottom: 66, transform: 'rotate(-34deg)', filter: 'drop-shadow(0 4px 4px #1c0838)' }} />
    <div className="absolute inset-x-0 flex justify-center gap-[9px]" style={{ bottom: 26 }}>{([['n_shop', 'Shop', 'shop'], ['n_atlas', 'Atlas', 'map'], ['n_events', 'Events', 'events'], ['n_coll', 'Collection', 'collections']] as const).map(([a, l, to], i) => <div key={l} style={{ animation: `dealt .6s ${.5 + i * .08}s both` }}><Medallion art={a} label={l} badge={l === 'Events'} size={84} onClick={() => go(to)} /></div>)}</div>
    <TopBar go={go} />
  </div>
}

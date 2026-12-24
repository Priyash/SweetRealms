import { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react'
import { url } from './art'
import { fx } from './fx/particles'
import { StageCtx } from './kit/stage'
import { Atlas } from './screens/Atlas'
import { Collections } from './screens/Collections'
import { Events } from './screens/Events'
import { Home } from './screens/Home'
import { Kit } from './screens/Kit'
import { Play } from './screens/Play'
import { Lose, Win } from './screens/Results'
import { Shop } from './screens/Shop'
import { play, sound } from './sound'
import { useGame, type Screen } from './state'
const SCREENS = { home: Home, map: Atlas, play: Play, win: Win, lose: Lose, shop: Shop, collections: Collections, events: Events, kit: Kit }
const fromHash = (): Screen => { const h = location.hash.slice(1) as Screen; return h in SCREENS ? h : 'home' }
function fit() { const w = innerWidth, h = innerHeight, tall = w / h < .64; if (tall) { const s = w / 390, H = h / s; return H < 690 ? { h: 690, scale: h / 690, boxed: true } : { h: H, scale: s, boxed: false } } const H = 844; return { h: H, scale: Math.min((h - 28) / H, (w - 28) / 390), boxed: true } }
export function App() {
  const { s } = useGame(), [size, setSize] = useState(fit), [screen, setScreen] = useState<Screen>(fromHash), [wipe, setWipe] = useState(0), cv = useRef<HTMLCanvasElement>(null), stage = useRef<HTMLDivElement>(null), busy = useRef(false); sound.on = s.settings.sound
  useEffect(() => { const f = () => setSize(fit()), g = () => setScreen(fromHash()); addEventListener('resize', f); addEventListener('hashchange', g); return () => { removeEventListener('resize', f); removeEventListener('hashchange', g) } }, [])
  const go = useCallback((to: Screen) => { if (busy.current) return; busy.current = true; play.whoosh(); setWipe(n => n + 1); setTimeout(() => { setScreen(to); try { history.replaceState(null, '', '#' + to) } catch { /* framed */ } }, 330); setTimeout(() => { busy.current = false }, 560) }, [])
  useLayoutEffect(() => { fx.attach(cv.current!, 390, size.h, Math.min(3, (devicePixelRatio || 1) * size.scale)) }, [size])
  useEffect(() => { let raf = 0, t0 = performance.now(); const loop = (t: number) => { raf = requestAnimationFrame(loop); const dt = Math.min(.034, (t - t0) / 1000); t0 = t; fx.step(dt); fx.draw(); if (stage.current) stage.current.style.translate = fx.shake > .01 ? `${Math.sin(t * .07) * fx.shake * 4}px ${Math.cos(t * .06) * fx.shake * 4}px` : '' }; raf = requestAnimationFrame(loop); return () => cancelAnimationFrame(raf) }, [])
  useEffect(() => { if (!s.settings.music) fx.ambient = 'none' }, [screen, s.settings.music])
  const S = SCREENS[screen]
  return <StageCtx.Provider value={size}>
    {size.boxed && <div className="absolute inset-0" style={{ background: '#1b0b33' }}><div className="absolute -inset-10 bg-cover bg-center opacity-70 blur-xl" style={{ backgroundImage: `url(${url('homebg')})` }} /></div>}
    <div className="absolute" style={{ width: 390 * size.scale, height: size.h * size.scale, left: (innerWidth - 390 * size.scale) / 2, top: (innerHeight - size.h * size.scale) / 2, borderRadius: size.boxed ? 34 * size.scale : 0, boxShadow: size.boxed ? '0 0 0 4px #ffe08a,0 0 0 8px #b8651a,0 0 0 11px #ffd95e,0 24px 60px rgba(0,0,0,.6)' : 'none', overflow: 'hidden' }}>
      <div id="stage" ref={stage} className="absolute left-0 top-0 origin-top-left overflow-hidden" style={{ width: 390, height: size.h, transform: `scale(${size.scale})` }}>
        <S key={screen + (screen === 'play' ? s.run + '-' : '') + Math.round(size.h)} go={go} />
        <canvas ref={cv} className="pointer-events-none absolute inset-0 z-[60] h-full w-full" />
        {wipe > 0 && <div key={wipe} className="pointer-events-none absolute inset-0 z-[70]" aria-hidden>{[0, 1, 2, 3, 4].map(i => <span key={i} className="absolute left-1/2 top-1/2 h-[1100px] w-[1100px] rounded-full" style={{ margin: -550, background: ['#ffd95e', '#d24be0', '#8d23a6', '#5b1c96', '#2a0d4a'][i], animation: `iris .72s ${i * .028}s cubic-bezier(.6,0,.3,1) both` }} />)}</div>}
        <style>{'@keyframes iris{0%{transform:scale(0)}48%{transform:scale(1);opacity:1}62%{transform:scale(1);opacity:1}100%{transform:scale(1.15);opacity:0}}'}</style>
      </div></div>
  </StageCtx.Provider>
}

/** SweetRealms UI kit. Each component takes live text; the painted parts are blank frames from the reference art. */
import { useRef, type CSSProperties, type ReactNode } from 'react'
import { url } from '../art'
import { fx } from '../fx/particles'
import { play } from '../sound'
import { clock, num, stageOf, useCount, useNow } from './stage'

const tapFx = (e: React.MouseEvent) => { const p = stageOf(e.currentTarget, .5, .5); fx.sparks(p.x, p.y, '#ffe08a', 8, .8); play.tap() }
type Tone = 'green' | 'purple' | 'red' | 'gold'
const tones: Record<Tone, { face: string; rim: string; text: string }> = {
  green: { face: 'linear-gradient(180deg,#9bf05a 0%,#5fcf2e 30%,#3fae1d 62%,#268a14 100%)', rim: '#0e5a0a', text: 't-green' },
  purple: { face: 'linear-gradient(180deg,#d565e6 0%,#ad38c4 32%,#8a26a8 64%,#641789 100%)', rim: '#41106a', text: 't-title' },
  red: { face: 'linear-gradient(180deg,#ff8f6c 0%,#ee4a3c 34%,#cf2434 66%,#9c1220 100%)', rim: '#6d0a18', text: 't-title' },
  gold: { face: 'linear-gradient(180deg,#fff0a0 0%,#ffd045 34%,#f0a92a 66%,#c97a1a 100%)', rim: '#7a3a0c', text: 't-ink' },
}
const goldRim = 'linear-gradient(180deg,#fff3b0 0%,#ffd45a 22%,#e89a24 55%,#b8651a 82%,#f0b545 100%)'

/** Glossy 3D pill. Sinks and flattens when pressed, sheds sparks, and a light sweeps across it now and then. */
export function GlossyButton({ children, onClick, tone = 'green', size = 'md', wide, disabled, sheen, className = '', style, label }: { children: ReactNode; onClick?: (e: React.MouseEvent) => void; tone?: Tone; size?: 'sm' | 'md' | 'lg'; wide?: boolean; disabled?: boolean; sheen?: boolean; className?: string; style?: CSSProperties; label?: string }) {
  const t = tones[tone], h = { sm: 34, md: 46, lg: 60 }[size], f = { sm: 17, md: 22, lg: 29 }[size]
  return <button aria-label={label} disabled={disabled} onClick={e => { tapFx(e); onClick?.(e) }} className={`press relative inline-block rounded-full p-[3px] align-middle disabled:opacity-55 disabled:saturate-50 ${wide ? 'w-full' : ''} ${className}`} style={{ background: goldRim, boxShadow: '0 1.5px 0 #7a3a0c, 0 5px 8px rgba(40,8,50,.5)', ...style }}>
    <span className={`relative flex items-center justify-center gap-1.5 overflow-hidden rounded-full whitespace-nowrap ${t.text}`} style={{ height: h - 6, paddingInline: h * .42, fontSize: f, lineHeight: 1, background: t.face, boxShadow: `inset 0 0 0 1.5px ${t.rim}, inset 0 -5px 6px rgba(0,0,0,.22)` }}>
      <span className="absolute inset-x-[5%] top-[7%] h-[40%] rounded-full" style={{ background: 'linear-gradient(180deg,rgba(255,255,255,.78),rgba(255,255,255,.10))' }} />
      <span className="absolute bottom-[9%] left-[16%] h-[9%] w-[68%] rounded-full bg-white/25 blur-[1px]" />
      {sheen && <span className="absolute inset-y-0 left-0 w-[26%] bg-white/45 blur-[3px]" style={{ animation: 'sheen 4.2s ease-in-out infinite' }} />}
      <span className="relative flex items-center gap-1.5">{children}</span>
    </span>
  </button>
}
/** Small round button: +, close, back. */
export function RoundButton({ kind, onClick, size = 34, className = '', style, label }: { kind: 'plus' | 'close' | 'back'; onClick?: (e: React.MouseEvent) => void; size?: number; className?: string; style?: CSSProperties; label?: string }) {
  if (kind === 'close') return <button aria-label={label ?? 'Close'} onClick={e => { tapFx(e); onClick?.(e) }} className={'press block ' + className} style={{ width: size, height: size, ...style }}><img src={url('close')} alt="" className="h-full w-full" draggable={false} /></button>
  const t = kind === 'plus' ? tones.green : tones.purple
  return <button aria-label={label ?? (kind === 'plus' ? 'Get more' : 'Back')} onClick={e => { tapFx(e); onClick?.(e) }} className={'press grid place-items-center rounded-full ' + className} style={{ width: size, height: size, padding: size * .09, background: goldRim, boxShadow: '0 2px 4px rgba(40,8,50,.5)', ...style }}>
    <span className="relative grid h-full w-full place-items-center overflow-hidden rounded-full" style={{ background: t.face, boxShadow: `inset 0 0 0 1px ${t.rim}` }}><span className="absolute inset-x-[14%] top-[8%] h-[38%] rounded-full bg-white/55" />
      <svg viewBox="0 0 24 24" className="relative h-[72%] w-[72%]" style={{ filter: 'drop-shadow(0 1px 0 rgba(20,60,10,.8))' }}><path d={kind === 'plus' ? 'M12 4v16M4 12h16' : 'M15 4 7 12l8 8'} stroke="#fff" strokeWidth="5" strokeLinecap="round" strokeLinejoin="round" fill="none" /></svg></span>
  </button>
}
/** Top bar counter: icon overlapping a plum capsule with a gold rim, plus button and optional countdown. */
export function ResourcePill({ kind, value, onPlus, id, max, nextAt, endlessUntil }: { kind: 'heart' | 'coin' | 'gem'; value: number; onPlus?: () => void; id?: string; max?: number; nextAt?: number; endlessUntil?: number }) {
  const now = useNow(1000), shown = useCount(value), life = kind === 'heart', endless = life && (endlessUntil ?? 0) > now
  const text = life ? (endless ? clock(endlessUntil! - now) : value >= (max ?? 5) ? 'Full' : clock((nextAt || now) - now)) : num(shown)
  return <div id={id} className="relative ml-[13px] flex h-[31px] items-center rounded-full pr-[2px]" style={{ background: 'linear-gradient(180deg,#8d2fa6,#561579 48%,#3b0d5c)', boxShadow: '0 0 0 1.5px #5a1d10, 0 0 0 3.2px #e8a63a, 0 0 0 4.4px #8a4a14, inset 0 2px 2px rgba(255,190,255,.45), 0 5px 7px rgba(30,6,50,.5)' }}>
    <span className="absolute -left-[17px] top-1/2 grid h-[39px] w-[39px] -translate-y-1/2 place-items-center"><img src={url('c_' + kind)} alt="" className="h-full w-full object-contain" style={{ filter: 'drop-shadow(0 2px 2px rgba(30,6,50,.55))' }} draggable={false} />{life && <b className="t-title absolute text-[17px] leading-none">{endless ? '∞' : value}</b>}</span>
    <span className="t-title min-w-[42px] pl-[26px] pr-[5px] text-center text-[15.5px] leading-none">{text}</span>
    {onPlus && <RoundButton kind="plus" size={27} onClick={onPlus} label={`Get more ${kind === 'heart' ? 'lives' : kind + 's'}`} />}
  </div>
}
/** 1 to 3 stars; lit ones slam in from below one after another. */
export function StarRating({ value, size = 104, animate, onLand }: { value: number; size?: number; animate?: boolean; onLand?: (i: number, el: HTMLElement) => void }) {
  return <div className="flex items-end justify-center" role="img" aria-label={`${value} of 3 stars`}>{[0, 1, 2].map(i => { const mid = i === 1, z = mid ? size * 1.24 : size
    return <span key={i} className="relative block" style={{ width: z, height: z * .97, marginInline: -size * .045, marginBottom: mid ? size * .20 : 0, transform: `rotate(${(i - 1) * 8}deg)` }}>
      <img src={url('star')} alt="" className="absolute inset-0 h-full w-full" style={{ filter: 'brightness(.28) saturate(.55) hue-rotate(235deg)', opacity: .8 }} draggable={false} />
      {i < value && <img src={url('star')} alt="" onAnimationEnd={e => animate && onLand?.(i, e.currentTarget)} className="absolute inset-0 h-full w-full" style={{ filter: 'drop-shadow(0 0 9px rgba(255,190,60,.95)) drop-shadow(0 3px 2px rgba(80,20,0,.5))', animation: animate ? `starin .62s ${.5 + i * .34}s cubic-bezier(.3,.7,.4,1) both` : undefined }} draggable={false} />}</span> })}</div>
}
/** Curved cloth ribbon with lettering set along its arc. */
export function Ribbon({ children, width = 380, size = 33, animate, className = '' }: { children: string; width?: number; size?: number; animate?: boolean; className?: string }) {
  const id = useRef('r' + Math.random().toString(36).slice(2)).current
  return <div className={'relative ' + className} style={{ width, height: width * 470 / 1368, animation: animate ? 'ribbon .6s 1.45s both' : undefined }}><img src={url('ribbon')} alt="" className="absolute inset-0 h-full w-full" style={{ filter: 'drop-shadow(0 6px 5px rgba(20,4,40,.5))' }} draggable={false} />
    <svg viewBox="0 0 380 130" className="absolute inset-0 h-full w-full overflow-visible"><path id={id} d="M58 62 Q190 27 322 62" fill="none" />
      {[['#4d1062', 5.5, 3], ['#6a1c7c', 4, 0], ['#fff', 0, 0]].map(([c, w, dy], i) => <text key={i} wordSpacing={size * .12} fontSize={size} fontWeight={800} fill={c as string} stroke={w ? c as string : 'none'} strokeWidth={w as number} strokeLinejoin="round" transform={`translate(0 ${dy})`} textAnchor="middle"><textPath href={'#' + id} startOffset="50%">{children}</textPath></text>)}</svg></div>
}
/** Painted window: garland and curved ribbon on top, stretchable body, floral or gold foot, round close button. */
export function RibbonPanel({ title, look = 'collections', onClose, children, height, footer }: { title: string; look?: 'collections' | 'events' | 'shop' | 'plain'; onClose?: () => void; children: ReactNode; height: number; footer?: ReactNode }) {
  const shop = look === 'shop', W = 386, k = W / (shop ? 776 : 820), top = (shop ? 332 : 400) * k, bot = (shop ? 30 : 227) * k, art = shop ? 'p_shop' : look === 'events' ? 'p_ev' : 'p_coll', w = shop ? 796 * k : W
  return <div role="dialog" aria-label={title} className="relative" style={{ width: W, height, animation: 'dropin .72s cubic-bezier(.3,.8,.4,1) both' }}>
    <img src={url(art + '_top')} alt="" className="absolute left-0 top-0 z-10" style={{ width: w }} draggable={false} />
    <div className="absolute left-0" style={{ top: top - 1, bottom: bot - 1, width: w, backgroundImage: `url(${url(shop ? 'p_shop_mid' : 'p_mid')})`, backgroundSize: '100% 100%' }} />
    <img src={url(shop ? 'p_shop_bot' : 'p_bot')} alt="" className="absolute bottom-0 left-0" style={{ width: w }} draggable={false} />
    <h2 className="t-title absolute z-20 text-center leading-none" style={{ left: (shop ? 396 : 420) * k - 100, width: 200, top: (shop ? 217 : 232) * k - 19, fontSize: 33 }}>{title}</h2>
    {onClose && <RoundButton kind="close" onClick={onClose} size={56} className="absolute z-20" style={{ left: (shop ? 724 : look === 'events' ? 753 : 739) * k - 28, top: (shop ? 229 : 239) * k - 28 }} />}
    <div className="no-bar absolute z-[5] overflow-y-auto overflow-x-hidden" style={{ left: shop ? 12 : 22, width: shop ? 362 : 344, paddingInline: shop ? 6 : 6, top: top - (shop ? 6 : 26), bottom: shop ? 13 : footer ? 116 : 58, paddingTop: shop ? 6 : 29 }}>{children}</div>
    {footer && <div className="absolute z-10 flex justify-center" style={{ left: 40, right: 40, bottom: 52 }}>{footer}</div>}
  </div>
}
/** Gold medallion with a plum name plate, as along the bottom of the home screen. */
export function Medallion({ art, label, onClick, badge, size = 82, className = '', style }: { art: string; label: string; onClick?: () => void; badge?: boolean | number; size?: number; className?: string; style?: CSSProperties }) {
  return <button onClick={e => { tapFx(e); onClick?.() }} className={'press relative block ' + className} style={{ width: size, height: size * 1.02, ...style }} aria-label={label}>
    <img src={url(art)} alt="" draggable={false} className="absolute left-0 top-0 w-full" style={{ filter: 'drop-shadow(0 4px 4px rgba(30,6,50,.55))', clipPath: 'inset(0 0 21% 0)' }} />
    <span className="t-title absolute bottom-0 left-1/2 grid h-[25px] -translate-x-1/2 place-items-center whitespace-nowrap rounded-[11px] text-[14.5px] leading-none" style={{ width: size * .985, background: 'linear-gradient(180deg,#b445c8,#7f259c 45%,#54157a)', boxShadow: '0 0 0 1px #5a1d10, 0 0 0 2.8px #eeb045, 0 0 0 3.8px #8a4a14, inset 0 1.5px 1px rgba(255,205,255,.6), 0 5px 6px rgba(30,6,50,.5)' }}>{label}</span>
    {badge && <span className="t-title absolute -right-[3px] -top-[2px] z-10 grid h-[25px] w-[25px] place-items-center rounded-full text-[17px] leading-none" style={{ background: 'radial-gradient(circle at 38% 28%,#ff8c78,#e3262f 52%,#a20d1f)', boxShadow: '0 0 0 1.8px #ffe9d2, 0 2px 4px rgba(40,6,40,.6)', animation: 'pulsebig 1.3s ease-in-out infinite' }}>{badge === true ? '!' : badge}</span>}
  </button>
}
/** Track with chests standing on its milestones. */
export function MilestoneTrack({ value, max, marks, claimed, onClaim }: { value: number; max: number; marks: { at: number; art: string; reward: string }[]; claimed: number[]; onClaim: (i: number, el: HTMLElement) => void }) {
  const v = useCount(value, 900)
  return <div className="relative mx-3 mt-[62px] h-[78px]">
    <div className="absolute inset-x-0 top-0 h-[22px] rounded-full p-[3px]" style={{ background: goldRim, boxShadow: '0 3px 5px rgba(70,20,50,.45)' }}><div className="h-full overflow-hidden rounded-full" style={{ background: 'linear-gradient(180deg,#2c0b4c,#5a2185)' }}><div className="relative h-full overflow-hidden rounded-full" style={{ width: Math.min(100, v / max * 100) + '%', background: tones.green.face }}><span className="absolute inset-x-1 top-[2px] h-[5px] rounded-full bg-white/60" /><span className="absolute inset-y-0 left-0 w-[24%] bg-white/50 blur-[3px]" style={{ animation: 'sheen 3s infinite' }} /></div></div></div>
    {marks.map((m, i) => { const open = claimed.includes(i), ready = !open && value >= m.at
      return <button key={i} disabled={!ready} onClick={e => onClaim(i, e.currentTarget)} aria-label={`${m.reward} at ${m.at}`} className="absolute top-[-54px] w-[74px] -translate-x-1/2" style={{ left: m.at / max * 100 + '%', marginLeft: i === marks.length - 1 ? -20 : 0 }}>
        {ready && <span className="halo absolute -inset-x-4 -top-4 h-[96px]" style={{ animation: 'pulsebig 1.1s infinite' }} />}
        <img src={url(m.art)} alt="" draggable={false} className="relative mx-auto h-[56px] object-contain" style={{ filter: `drop-shadow(0 4px 3px rgba(60,16,50,.5))${open ? ' grayscale(.7) brightness(.85)' : ''}`, animation: ready ? 'wob .5s ease-in-out infinite' : undefined }} />
        <span className="t-title relative mx-auto mt-[1px] grid h-[23px] w-[34px] place-items-center rounded-full text-[14px] leading-none" style={{ background: tones[open ? 'green' : 'purple'].face, boxShadow: '0 0 0 2px #f3b94a, 0 0 0 3px #8a4a14' }}>{open ? '✓' : m.at}</span><span className="t-ink relative mt-[5px] block text-[13px] leading-tight">{m.reward}</span></button> })}
  </div>
}
export function ProgressBar({ value, max, height = 18 }: { value: number; max: number; height?: number }) { return <div className="overflow-hidden rounded-full p-[2.5px]" style={{ height, background: goldRim, boxShadow: '0 2px 3px rgba(70,20,40,.4)' }}><div className="h-full overflow-hidden rounded-full" style={{ background: '#3b1260' }}><div className="relative h-full rounded-full transition-[width] duration-700" style={{ width: value / max * 100 + '%', background: tones.green.face }}><span className="absolute inset-x-1 top-[1px] h-[36%] rounded-full bg-white/55" /></div></div></div> }
/** Cream card with a bevelled edge, dealt in with a small bounce. */
export function CreamCard({ children, i = 0, onClick, className = '', style }: { children: ReactNode; i?: number; onClick?: (e: React.MouseEvent) => void; className?: string; style?: CSSProperties }) {
  const C = onClick ? 'button' : 'div'
  return <C onClick={onClick ? e => { tapFx(e); onClick(e) } : undefined} className={`relative rounded-card shadow-card ${onClick ? 'press' : ''} ${className}`} style={{ background: 'linear-gradient(180deg,#fff0d6 0%,#fbe3bd 45%,#f0c998 100%)', animation: `dealt .55s ${.25 + i * .07}s both`, ...style }}>{children}</C>
}
export function BestValue({ children = 'Best Value' }: { children?: string }) { return <span className="relative inline-grid h-[25px] place-items-center px-5"><svg viewBox="0 0 130 30" preserveAspectRatio="none" className="absolute inset-0 h-full w-full overflow-visible"><path d="M0 7 14 5v20L2 28l6-10z M130 7l-14-2v20l12 3-6-10z" fill="#9c1220" /><path d="M9 3Q65-3 121 3v21Q65 18 9 24z" fill="#e23f35" stroke="#ffb09a" strokeWidth="1" /><path d="M11 5Q65-1 119 5v5Q65 4 11 10z" fill="#ff8d74" opacity=".75" /></svg><b className="t-title relative -mt-[3px] text-[14.5px] leading-none">{children}</b></span> }
export function Count({ children, size = 27, style }: { children: ReactNode; size?: number; style?: CSSProperties }) { return <span className="t-title grid place-items-center rounded-full leading-none" style={{ width: size, height: size, fontSize: size * .62, background: 'radial-gradient(circle at 38% 26%,#ff9ac0,#e5306f 50%,#a30f48)', boxShadow: '0 0 0 1.8px #ffd9dd, 0 2px 4px rgba(40,6,40,.55)', ...style }}>{children}</span> }
export function Toggle({ on, onChange, label }: { on: boolean; onChange: () => void; label: string }) { return <button role="switch" aria-checked={on} aria-label={label} onClick={e => { tapFx(e); onChange() }} className="relative h-[34px] w-[66px] rounded-full p-[3px]" style={{ background: goldRim, boxShadow: '0 2px 4px rgba(70,20,40,.4)' }}><span className="block h-full rounded-full transition-colors" style={{ background: on ? tones.green.face : 'linear-gradient(180deg,#7b6a8c,#a99cb8)', boxShadow: 'inset 0 2px 3px rgba(0,0,0,.35)' }} /><span className="absolute top-[4px] h-[26px] w-[26px] rounded-full transition-all duration-200" style={{ left: on ? 36 : 4, background: 'radial-gradient(circle at 38% 28%,#fff,#f4dfc0 60%,#cf9f68)', boxShadow: '0 2px 3px rgba(40,10,30,.5)' }} /></button> }
export { goldRim, tones }

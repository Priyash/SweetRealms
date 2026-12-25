import { useEffect, useState } from 'react'
import { url } from '../art'
import { fx } from '../fx/particles'
import { MeshArt } from '../fx/MeshArt'
import { BestValue, Count, CreamCard, GlossyButton, Medallion, MilestoneTrack, ProgressBar, ResourcePill, Ribbon, RoundButton, StarRating } from '../kit'
import { useGame, initialState, type Screen } from '../state'
import { Settings } from './Play'
const PALETTE: [string, [string, string][]][] = [
  ['Primary button', [['#BDF56A', 'Gloss'], ['#7FE03E', 'Top'], ['#43B51F', 'Face'], ['#1F8A12', 'Base'], ['#0E5A0A', 'Edge']]], ['Royal plum', [['#D24BE0', 'Lit'], ['#A42BB4', 'Ribbon'], ['#6D1A93', 'Shade'], ['#41106A', 'Edge'], ['#2A0D4A', 'Night']]],
  ['Gold frame', [['#FFF3B0', 'Shine'], ['#FFD95E', 'Light'], ['#F0A92A', 'Gold'], ['#C0701A', 'Deep'], ['#7A3A0C', 'Line']]], ['Parchment', [['#FFF1D8', 'Lit'], ['#F6DDB6', 'Card'], ['#E6BD8A', 'Shade'], ['#B4734C', 'Edge'], ['#4A1526', 'Ink']]],
  ['Board and sky', [['#2B1C4E', 'Tray'], ['#5A4A92', 'Grid'], ['#F0BCC4', 'Rim'], ['#5452C0', 'Sky'], ['#D9A6EE', 'Haze']]],
]
const H = ({ children }: { children: string }) => <h3 className="t-title mb-2 mt-6 text-[25px] leading-none">{children}</h3>
export function Kit({ go }: { go: (s: Screen) => void }) {
  const { set } = useGame(), [stars, setStars] = useState(3), [run, setRun] = useState(0); useEffect(() => { fx.clear(); fx.ambient = 'none' }, [])
  return <div className="absolute inset-0" style={{ background: 'linear-gradient(180deg,#43206e,#26103f 60%,#1b0b33)' }}><div className="no-bar absolute inset-0 overflow-y-auto px-5 pb-16 pt-[54px]">
    <div className="flex items-center gap-3"><RoundButton kind="back" size={46} onClick={() => go('home')} label="Home" /><h2 className="t-title text-[31px] leading-none">Style guide</h2></div>
    <H>Jump to a screen</H><div className="grid grid-cols-3 gap-2">{([['home', 'Home'], ['map', 'Atlas'], ['play', 'Level'], ['win', 'Win'], ['lose', 'Fail'], ['shop', 'Shop'], ['collections', 'Album'], ['events', 'Events']] as const).map(([id, l]) => <GlossyButton key={id} size="sm" tone="purple" wide onClick={() => go(id)}>{l}</GlossyButton>)}<GlossyButton size="sm" tone="red" wide onClick={() => set(initialState())}>Reset</GlossyButton></div>
    <H>Settings</H><Settings />
    <H>Colours</H>{PALETTE.map(([n, row]) => <div key={n} className="mb-3"><b className="text-[16px] text-cream">{n}</b><div className="mt-1 grid grid-cols-5 gap-1.5">{row.map(([c, l]) => <div key={c}><div className="h-[42px] rounded-[12px]" style={{ background: c, boxShadow: 'inset 0 2px 1px rgba(255,255,255,.35),0 2px 4px rgba(0,0,0,.4)' }} /><span className="mt-1 block text-center text-[13px] leading-tight text-cream-light">{l}<br />{c}</span></div>)}</div></div>)}
    <H>Lettering</H><CreamCard className="px-4 py-3"><b className="t-title block text-[36px] leading-none">Title 36</b><b className="t-green block text-[27px]">Button 27</b><b className="t-ink block text-[21px]">Counts and labels 21</b><span className="block text-[16px] leading-snug text-ink">Alegreya Sans ExtraBold: rounded, warm, upright. White letters carry a 1.4 pt plum line, a 2 pt solid drop and a soft shadow.</span></CreamCard>
    <H>Buttons</H><div className="flex flex-wrap items-center gap-3"><GlossyButton size="lg" sheen>Play</GlossyButton><GlossyButton tone="purple">Retry</GlossyButton><GlossyButton tone="red">Give up</GlossyButton><GlossyButton tone="gold" size="sm">Gold</GlossyButton><GlossyButton disabled>Locked</GlossyButton><RoundButton kind="plus" size={40} /><RoundButton kind="close" size={50} /></div>
    <H>Counters</H><div className="flex justify-between"><ResourcePill kind="heart" value={3} max={5} nextAt={Date.now() + 14 * 60e3} /><ResourcePill kind="coin" value={12350} onPlus={() => {}} /><ResourcePill kind="gem" value={340} onPlus={() => {}} /></div>
    <H>Ribbon and stars</H><div className="-mx-5"><Ribbon width={390} size={36}>Level Complete!</Ribbon></div><div key={stars + '-' + run} className="mt-2"><StarRating value={stars} size={84} animate /></div><div className="mt-2 flex justify-center gap-2">{[1, 2, 3].map(n => <GlossyButton key={n} size="sm" tone="gold" onClick={() => { setStars(n); setRun(r => r + 1) }}>{n} star{n > 1 ? 's' : ''}</GlossyButton>)}</div>
    <H>Medallions and badges</H><div className="flex items-end justify-between"><Medallion art="n_shop" label="Shop" size={78} /><Medallion art="n_events" label="Events" badge size={78} /><div className="flex flex-col items-center gap-3"><BestValue /><Count>3</Count></div></div>
    <H>Progress</H><CreamCard className="px-4 pb-1 pt-4"><ProgressBar value={9} max={12} /><MilestoneTrack value={26} max={60} marks={[{ at: 10, art: 'i_chest', reward: '200' }, { at: 25, art: 's_royal', reward: '30 gems' }, { at: 50, art: 's_chest', reward: '1,000' }]} claimed={[0]} onClaim={() => {}} /></CreamCard>
    <H>Candies</H><div className="grid grid-cols-4 gap-2 rounded-card bg-board p-3" style={{ boxShadow: '0 0 0 3px #f0bcc4' }}>{['heart', 'star', 'drop', 'leaf', 'flower', 'moon', 'ice', 'crate'].map(n => <img key={n} src={url('g_' + n)} alt={n} />)}</div>
    <H>Mesh characters</H><div className="flex items-end justify-between"><MeshArt rig="wizard" width={170} /><MeshArt rig="goggles" width={170} /></div>
  </div></div>
}

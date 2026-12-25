/** Dummy player state: every screen reads and writes this one object, so the whole flow can be clicked through. */
import { createContext, useContext, useEffect, useMemo, useReducer, useRef, type ReactNode } from 'react'
export type Screen = 'home' | 'map' | 'play' | 'win' | 'lose' | 'shop' | 'collections' | 'events' | 'kit'
export type Booster = 'hammer' | 'hand' | 'prism' | 'rocket'
export interface GameState {
  coins: number; gems: number; lives: number; livesMax: number; nextLifeAt: number; endlessUntil: number; currentLevel: number; stars: Record<number, number>
  boosters: Record<Booster, number>; album: Record<string, number>; events: Record<string, { progress: number; claimed: number[]; endsAt: number }>
  last: { level: number; score: number; stars: number; coins: number; missed: { piece: string; left: number }[] }; settings: { sound: boolean; music: boolean; haptics: boolean }; extraMoves: number; run: number
}
const H = 3600e3
export const initialState = (): GameState => ({
  coins: 12350, gems: 340, lives: 5, livesMax: 5, nextLifeAt: 0, endlessUntil: 0, currentLevel: 31, stars: Object.fromEntries(Array.from({ length: 30 }, (_, i) => [i + 1, [3, 2, 3, 3, 1, 3, 2][i % 7]])),
  boosters: { hammer: 3, hand: 3, prism: 1, rocket: 2 }, album: { bloom: 9, crystals: 9, elixirs: 8, artifacts: 6, companions: 5, relics: 5 },
  events: { blossom: { progress: 26, claimed: [0], endsAt: Date.now() + 60 * H }, crystal: { progress: 11, claimed: [], endsAt: Date.now() + 32 * H }, treasure: { progress: 4, claimed: [], endsAt: Date.now() + 123 * H } },
  last: { level: 31, score: 186420, stars: 3, coins: 120, missed: [{ piece: 'heart', left: 6 }, { piece: 'flower', left: 3 }] }, settings: { sound: true, music: true, haptics: true }, extraMoves: 0, run: 0,
})
type Patch = Partial<GameState> | ((s: GameState) => Partial<GameState>)
interface Store { s: GameState; set: (p: Patch) => void; spend: (coins: number) => boolean }
const Ctx = createContext<Store>(null!)
export const useGame = () => useContext(Ctx)
type Hot = { ready?: (f: (d: { s?: GameState }) => void) => void; snapshot?: (f: () => unknown) => void }
export const hot = () => (window as unknown as { claude?: { hot?: Hot } }).claude?.hot
export function GameProvider({ children, saved }: { children: ReactNode; saved?: GameState }) {
  const [s, dispatch] = useReducer((a: GameState, p: Patch) => ({ ...a, ...(typeof p === 'function' ? p(a) : p) }), saved ?? null, v => v ?? initialState()), ref = useRef(s); ref.current = s
  useEffect(() => { hot()?.snapshot?.(() => ({ s: ref.current })) }, [])
  useEffect(() => { if (s.lives < s.livesMax && !s.nextLifeAt) dispatch({ nextLifeAt: Date.now() + 30 * 60e3 }) }, [s.lives, s.nextLifeAt, s.livesMax])
  const store = useMemo<Store>(() => ({ s, set: dispatch, spend: c => { if (ref.current.coins < c) return false; dispatch(a => ({ coins: a.coins - c })); return true } }), [s])
  return <Ctx.Provider value={store}>{children}</Ctx.Provider>
}

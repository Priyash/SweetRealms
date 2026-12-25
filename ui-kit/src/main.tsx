import { createRoot } from 'react-dom/client'
import './index.css'
import { App } from './App'
import { loadArt } from './art'
import { GameProvider, hot, type GameState } from './state'
const boot = document.getElementById('boot'), bar = boot?.querySelector('b')
const start = async (d: { s?: GameState }) => { await Promise.all([loadArt(p => { if (bar) bar.style.width = 4 + p * 96 + '%' }), document.fonts?.load('800 20px "Alegreya Sans SC Game"').catch(() => {})]); boot?.remove(); createRoot(document.getElementById('root')!).render(<GameProvider saved={d.s}><App /></GameProvider>) }
const h = hot(); if (h?.ready) h.ready(d => { start(d ?? {}) }); else start({})

// The published page loads one plain deferred script, so it needs no module or cross-origin attributes.
import { readFileSync, writeFileSync } from 'node:fs'
const f = 'dist/index.html'; writeFileSync(f, readFileSync(f, 'utf8').replace(/<script type="module" crossorigin/, '<script defer').replace(/ crossorigin/g, ''))

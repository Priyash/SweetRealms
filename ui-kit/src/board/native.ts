/**
 * Runs the iPhone game's own board. `board.wasm` is GameScene, BoardVFX, PowerVFX, DebrisField, JewelPhysics,
 * GameSession and GameCore compiled from the Swift sources in SweetRealms/ and Packages/GameCore, unmodified.
 * This file only hands it touches and time, and draws the list of pictures it returns.
 */
export interface BoardState { level: number; score: number; target: number; moves: number; status: 'playing' | 'won' | 'lost'; busy: boolean; goals: { art: string; left: number }[]; stars: number; wonStars: number; surge: number; over: number; times: number; tier: number; coins: number; cont: number; picked: string; boosters: { id: string; title: string; detail: string; n: number; cost: number; target: boolean }[]; sounds: string[]; rare: string[]; settled: number; cascades: number; chain: number }
type Fn = (...a: number[]) => number
interface Atlas { pages: number[]; at: Record<string, [number, number, number, number, number]>; size: Record<string, [number, number]> }
let bytes: Promise<ArrayBuffer> | null = null, atlas: Atlas, pages: ImageBitmap[] = [], module: WebAssembly.Module
/** Downloads the board once, reporting real progress. */
export async function loadBoard(progress: (p: number) => void) {
  if (module) return
  bytes ??= (async () => { const r = await fetch('./board/board.wasm.bin'), total = Number(r.headers.get('content-length')) || 13e6; if (!r.body) return r.arrayBuffer(); const rd = r.body.getReader(), parts: Uint8Array[] = []; let got = 0; for (;;) { const { done, value } = await rd.read(); if (done) break; parts.push(value); got += value.length; progress(Math.min(.85, got / Math.max(total, got) * .85)) } const all = new Uint8Array(got); let o = 0; for (const p of parts) { all.set(p, o); o += p.length } return all.buffer })()
  const [buf, a] = await Promise.all([bytes, fetch('./board/atlas.json').then(r => r.json() as Promise<Atlas>)]); atlas = a
  pages = await Promise.all(a.pages.map((_, i) => new Promise<ImageBitmap>((ok, no) => { const im = new Image(); im.onload = () => createImageBitmap(im, { premultiplyAlpha: 'premultiply' }).then(ok, no); im.onerror = no; im.src = `./board/page${i}.webp` }))); progress(.95)
  module = await WebAssembly.compile(buf); progress(1)
}

const VS = `#version 300 es
in vec2 q;in vec4 m;in vec4 t;in vec4 uv;in vec4 c;in vec4 k;uniform vec2 view;out vec2 v;out vec2 l;out vec4 col;out vec4 par;flat out vec2 wh;
void main(){vec2 p=(q-t.zw)*uv.zw*vec2(1.);vec2 s=vec2(uv.z,uv.w);v=vec2(q.x,1.-q.y);l=(q-.5);wh=s;col=c;par=k;vec2 w=vec2(m.x*p.x+m.z*p.y+t.x,m.y*p.x+m.w*p.y+t.y);gl_Position=vec4(w/view*2.-1.,0.,1.);}`
const FS = `#version 300 es
precision highp float;in vec2 v;in vec2 l;in vec4 col;in vec4 par;flat in vec2 wh;uniform sampler2D pg;uniform vec4 box;uniform float mode;out vec4 o;
float rr(vec2 p,vec2 b,float r){vec2 d=abs(p)-b+r;return length(max(d,0.))+min(max(d.x,d.y),0.)-r;}
void main(){if(mode<.5){vec4 x=texture(pg,box.xy+v*box.zw);x.rgb*=mix(vec3(1.),col.rgb,col.a);x*=par.x;o=vec4(x.rgb,x.a*(1.-par.y));}
else if(mode<1.5){o=vec4(col.rgb*par.x,par.x*(1.-par.y));}
else{float r=min(par.z,min(wh.x,wh.y)*.5);float d=rr(l*wh,wh*.5,r),e=fwidth(d);float a=mode<2.5?smoothstep(e,-e,d):smoothstep(e,-e,abs(d)-par.w*.5);a*=par.x;o=vec4(col.rgb*a,a);}}`

export class NativeBoard {
  private x!: Record<string, Fn> & { memory: WebAssembly.Memory }; private gl: WebGL2RenderingContext; private pr: WebGLProgram; private tex: WebGLTexture[] = []; private words = new Map<string, { t: WebGLTexture; w: number; h: number; used: number }>(); private names: string[] = []; private buf: WebGLBuffer; private u: Record<string, WebGLUniformLocation | null> = {}; private inst = new Float32Array(20 * 512); private frameNo = 0; side = 420; state!: BoardState
  constructor(public canvas: HTMLCanvasElement) {
    const g = this.gl = canvas.getContext('webgl2', { alpha: true, premultipliedAlpha: true, antialias: true })!; if (!g) throw new Error('This browser has no WebGL 2')
    const sh = (t: number, s: string) => { const o = g.createShader(t)!; g.shaderSource(o, s); g.compileShader(o); if (!g.getShaderParameter(o, g.COMPILE_STATUS)) throw new Error(g.getShaderInfoLog(o) ?? 'shader'); return o }
    const p = this.pr = g.createProgram()!; g.attachShader(p, sh(g.VERTEX_SHADER, VS)); g.attachShader(p, sh(g.FRAGMENT_SHADER, FS)); g.linkProgram(p); g.useProgram(p); for (const n of ['view', 'pg', 'box', 'mode']) this.u[n] = g.getUniformLocation(p, n)
    const quad = g.createBuffer(); g.bindBuffer(g.ARRAY_BUFFER, quad); g.bufferData(g.ARRAY_BUFFER, new Float32Array([0, 0, 1, 0, 0, 1, 1, 1]), g.STATIC_DRAW); const lq = g.getAttribLocation(p, 'q'); g.enableVertexAttribArray(lq); g.vertexAttribPointer(lq, 2, g.FLOAT, false, 0, 0)
    this.buf = g.createBuffer()!; g.bindBuffer(g.ARRAY_BUFFER, this.buf); g.bufferData(g.ARRAY_BUFFER, this.inst.byteLength, g.DYNAMIC_DRAW);['m', 't', 'uv', 'c', 'k'].forEach((n, i) => { const l = g.getAttribLocation(p, n); g.enableVertexAttribArray(l); g.vertexAttribPointer(l, 4, g.FLOAT, false, 80, i * 16); g.vertexAttribDivisor(l, 1) })
    g.enable(g.BLEND); g.blendFunc(g.ONE, g.ONE_MINUS_SRC_ALPHA); g.pixelStorei(g.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true)
    const max = g.getParameter(g.MAX_TEXTURE_SIZE) as number; if (max < 4096) throw new Error('Graphics memory too small')
    for (const b of pages) { const t = g.createTexture()!; g.bindTexture(g.TEXTURE_2D, t); g.pixelStorei(g.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false); g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, g.RGBA, g.UNSIGNED_BYTE, b); g.generateMipmap(g.TEXTURE_2D); g.texParameteri(g.TEXTURE_2D, g.TEXTURE_MIN_FILTER, g.LINEAR_MIPMAP_LINEAR); g.texParameteri(g.TEXTURE_2D, g.TEXTURE_WRAP_S, g.CLAMP_TO_EDGE); g.texParameteri(g.TEXTURE_2D, g.TEXTURE_WRAP_T, g.CLAMP_TO_EDGE); g.texParameterf(g.TEXTURE_2D, g.TEXTURE_MAX_LOD, 3); this.tex.push(t) }
    g.pixelStorei(g.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true)
  }
  async start(o: { level: number; coins: number; lives: number; calm: boolean; side: number; surround: number }) {
    let mem!: WebAssembly.Memory; const dv = () => new DataView(mem.buffer), ok = () => 0
    const wasi: Record<string, unknown> = {
      fd_write: (fd: number, iov: number, n: number, out: number) => { let s = 0, txt = ''; const d = dv(); for (let i = 0; i < n; i++) { const p = d.getUint32(iov + i * 8, true), l = d.getUint32(iov + i * 8 + 4, true); s += l; txt += new TextDecoder().decode(new Uint8Array(mem.buffer, p, l)) } d.setUint32(out, s, true); if (fd === 2 && txt.trim()) console.warn(txt.trim()); return 0 },
      clock_time_get: (id: number, _p: bigint, out: number) => { dv().setBigUint64(out, BigInt(Math.round((id === 0 ? Date.now() : performance.now()) * 1e6)), true); return 0 }, clock_res_get: (_: number, out: number) => { dv().setBigUint64(out, 1000n, true); return 0 },
      random_get: (p: number, n: number) => { for (let i = 0; i < n; i += 65536) crypto.getRandomValues(new Uint8Array(mem.buffer, p + i, Math.min(65536, n - i))); return 0 },
      environ_sizes_get: (a: number, b: number) => { dv().setUint32(a, 0, true); dv().setUint32(b, 0, true); return 0 }, environ_get: ok, args_sizes_get: (a: number, b: number) => { dv().setUint32(a, 0, true); dv().setUint32(b, 0, true); return 0 }, args_get: ok, proc_exit: (c: number) => { throw new Error('board stopped ' + c) }, sched_yield: ok,
    }
    const stub = new Proxy(wasi, { get: (t, k: string) => t[k] ?? (() => 8), has: () => true }), imports: Record<string, Record<string, unknown>> = {}
    for (const i of WebAssembly.Module.imports(module)) (imports[i.module] ??= {})[i.name] = (stub as Record<string, unknown>)[i.name]
    const inst = await WebAssembly.instantiate(module, imports as WebAssembly.Imports); this.x = inst.exports as never; mem = this.x.memory; (this.x._initialize as Fn | undefined)?.()
    const s = new TextEncoder().encode(Object.entries(atlas.size).map(([n, [w, h]]) => `${n} ${w} ${h}`).join('\n')), p = this.x.bd_alloc(s.length); new Uint8Array(mem.buffer, p, s.length).set(s); this.x.bd_sizes(p, s.length)
    this.side = o.side; this.x.bd_start(o.level, o.coins, o.lives, o.calm ? 1 : 0, o.side, o.surround); this.names = []; this.read()
  }
  private text(n: number) { return new TextDecoder().decode(new Uint8Array(this.x.memory.buffer, this.x.bd_text(), n)) }
  read() { return this.state = JSON.parse(this.text(this.x.bd_state())) as BoardState }
  call(n: 'booster' | 'hint' | 'continue' | 'auto' | 'stage' | 'grant' | 'busy', ...a: number[]) { return this.x['bd_' + n](...a) }
  touch(phase: 0 | 1 | 2, x: number, y: number) { this.x.bd_touch(phase, x, y) }
  private word(s: string) {
    let e = this.words.get(s); if (!e) { const c = document.createElement('canvas'), x = c.getContext('2d')!, f = '900 96px "Nunito Black","Avenir Next",sans-serif'; x.font = f; c.width = Math.ceil(x.measureText(s).width) + 24; c.height = 136; x.font = f; x.textBaseline = 'middle'; x.fillStyle = '#fff'; x.fillText(s, 12, 71); const g = this.gl, t = g.createTexture()!; g.bindTexture(g.TEXTURE_2D, t); g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, g.RGBA, g.UNSIGNED_BYTE, c); g.generateMipmap(g.TEXTURE_2D); g.texParameteri(g.TEXTURE_2D, g.TEXTURE_MIN_FILTER, g.LINEAR_MIPMAP_LINEAR); g.texParameteri(g.TEXTURE_2D, g.TEXTURE_WRAP_S, g.CLAMP_TO_EDGE); g.texParameteri(g.TEXTURE_2D, g.TEXTURE_WRAP_T, g.CLAMP_TO_EDGE); this.words.set(s, e = { t, w: c.width / 96, h: c.height / 96, used: 0 }) }
    e.used = this.frameNo; if (this.words.size > 60) for (const [k, v] of this.words) if (this.frameNo - v.used > 240) { this.gl.deleteTexture(v.t); this.words.delete(k) } return e
  }
  frame(dt: number) {
    const n = this.x.bd_step(dt), g = this.gl, F = new Float32Array(this.x.memory.buffer, this.x.bd_ptr(), n * 19); this.frameNo++
    let top = -1; for (let i = 0; i < n; i++) top = Math.max(top, F[i * 19 + 1]); if (top >= this.names.length) this.names.push(...this.text(this.x.bd_names(this.names.length)).split('\n'))
    g.viewport(0, 0, this.canvas.width, this.canvas.height); g.clearColor(0, 0, 0, 0); g.clear(g.COLOR_BUFFER_BIT); g.uniform2f(this.u.view, this.side, this.side); g.bindBuffer(g.ARRAY_BUFFER, this.buf)
    let key = '', count = 0, mode = 0, tx: WebGLTexture | null = null, box: number[] = [0, 0, 1, 1]
    const flush = () => { if (!count) return; g.bufferSubData(g.ARRAY_BUFFER, 0, this.inst, 0, count * 20); g.uniform1f(this.u.mode, mode); g.uniform4f(this.u.box, box[0], box[1], box[2], box[3]); if (tx) g.bindTexture(g.TEXTURE_2D, tx); g.drawArraysInstanced(g.TRIANGLE_STRIP, 0, 4, count); count = 0 }
    for (let i = 0; i < n; i++) {
      const o = i * 19, kind = F[o], id = F[o + 1]; let w = F[o + 8], h = F[o + 9], ax = F[o + 10], ay = F[o + 11], k = String(kind), b = box, t = tx, a = F[o + 15]
      if (kind === 0) { const name = this.names[id], e = atlas.at[name]; if (!e) continue; k = name; if (k !== key) { t = this.tex[e[0]]; b = [e[1] / 4096, e[2] / atlas.pages[e[0]], e[3] / 4096, e[4] / atlas.pages[e[0]]] } }
      else if (kind === 4) { const s = this.names[id].slice(1), e = this.word(s); k = 'w' + s; t = e.t; b = [0, 0, 1, 1]; const z = w; w = e.w * z; h = e.h * z; ay = ay || .3; a = 1 }
      if (k !== key || count === 512) { flush(); key = k; box = b; tx = t; mode = kind === 0 || kind === 4 ? 0 : kind } const d = this.inst, q = count++ * 20
      for (let j = 0; j < 4; j++) d[q + j] = F[o + 2 + j]; d[q + 4] = F[o + 6]; d[q + 5] = F[o + 7]; d[q + 6] = ax; d[q + 7] = ay; d[q + 8] = 0; d[q + 9] = 0; d[q + 10] = w; d[q + 11] = h; d[q + 12] = F[o + 12]; d[q + 13] = F[o + 13]; d[q + 14] = F[o + 14]; d[q + 15] = a; d[q + 16] = F[o + 16]; d[q + 17] = F[o + 17]; d[q + 18] = F[o + 15]; d[q + 19] = F[o + 18]
    } flush()
  }
  free() { this.gl.getExtension('WEBGL_lose_context')?.loseContext() }
}

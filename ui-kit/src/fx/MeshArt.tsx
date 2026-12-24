import { useEffect, useRef, useState } from 'react'
import { img, url as pic0 } from '../art'
import { rigs, type Pose } from './rigs'
import { reduced } from './particles'

const VS = `attribute vec2 p,u;uniform vec2 size;varying vec2 v;void main(){v=u;gl_Position=vec4(p.x/size.x*2.-1.,1.-p.y/size.y*2.,0.,1.);}`
const FS = `precision mediump float;varying vec2 v;uniform sampler2D t;uniform vec2 px;uniform vec4 eye[2];uniform float shut,time;uniform vec4 water[2];
float h(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5);}float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
void main(){vec2 q=v*px;vec4 c;vec2 s=q;float lash=0.;
for(int i=0;i<2;i++){vec4 e=eye[i];if(e.z<1.)continue;vec2 d=(q-e.xy)/e.zw;float r=length(d);if(r<1.){float edge=sqrt(max(0.,1.-d.x*d.x));float lid=mix(-edge,edge*.72,shut)+.10*d.x*d.x;if(d.y<lid&&shut>.02){s=vec2(q.x,e.y-e.w*(1.32+.30*(lid-d.y)/max(.2,lid+edge)));lash=max(lash,smoothstep(.17,.02,abs(d.y-lid+.05))*smoothstep(1.,.86,r));}}}
c=texture2D(t,s/px);c.rgb=mix(c.rgb,vec3(.16,.06,.05)*c.a,lash*.92);
for(int i=0;i<2;i++){vec4 w=water[i];if(w.z<1.)continue;vec2 d=(q-w.xy)/(w.zw-w.xy);if(d.x>-.1&&d.x<1.1&&d.y>-.05&&d.y<1.1){float m=smoothstep(-.06,.12,d.x)*smoothstep(1.06,.88,d.x)*smoothstep(-.04,.05,d.y)*smoothstep(1.08,.85,d.y)*smoothstep(.12,.42,c.b-c.r*.55);
float f=n(vec2(q.x*.13,q.y*.022-time*5.2))*.6+n(vec2(q.x*.30,q.y*.05-time*8.3))*.4;c.rgb+=m*(smoothstep(.50,.86,f)*vec3(.55,.62,.62)-.10*smoothstep(.45,.15,f));}}
gl_FragColor=c;}`
const smooth = (a: number, b: number, x: number) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t) }

/** A painting drawn as a bendable mesh. `joy`, `cast` and `worry` are one-shot or held moods from 0 to 1. */
export function MeshArt({ rig: name, width, className = '', style, joy = 0, worry = 0, cast = 0, grid = 34 }: { rig: string; width: number; className?: string; style?: React.CSSProperties; joy?: number; worry?: number; cast?: number; grid?: number }) {
  const [still, setStill] = useState(false), ref = useRef<HTMLCanvasElement>(null), mood = useRef({ joy: 0, worry: 0, cast: 0, joyHit: 0, castHit: 0 })
  const rig = rigs[name], W = rig.w + rig.pad * 2, H = rig.h + rig.pad * 2, k = width / rig.w
  useEffect(() => { if (joy) mood.current.joyHit = 1 }, [joy]); useEffect(() => { if (cast) mood.current.castHit = 1 }, [cast]); useEffect(() => { mood.current.worry = worry }, [worry])
  useEffect(() => {
    if (!ref.current) return; const c = ref.current, pic = img[rig.art], dpr = Math.min(3, (devicePixelRatio || 1) * (c.getBoundingClientRect().width / (W * k) || 1))
    c.width = Math.min(1400, Math.round(W * k * dpr)); c.height = Math.round(c.width * H / W)
    const g = c.getContext('webgl', { alpha: true, premultipliedAlpha: true, antialias: true, preserveDrawingBuffer: false })
    if (!g) { setStill(true); return }
    const sh = (t: number, s: string) => { const o = g.createShader(t)!; g.shaderSource(o, s); g.compileShader(o); if (!g.getShaderParameter(o, g.COMPILE_STATUS)) console.error(g.getShaderInfoLog(o)); return o }
    const pr = g.createProgram()!; g.attachShader(pr, sh(g.VERTEX_SHADER, VS)); g.attachShader(pr, sh(g.FRAGMENT_SHADER, FS)); g.linkProgram(pr); g.useProgram(pr)
    const nx = grid, ny = Math.round(grid * rig.h / rig.w), nv = (nx + 1) * (ny + 1), base = new Float32Array(nv * 2), uv = new Float32Array(nv * 2), pos = new Float32Array(nv * 2), idx: number[] = []
    for (let j = 0, i = 0; j <= ny; j++) for (let a = 0; a <= nx; a++, i++) { uv[i * 2] = a / nx; uv[i * 2 + 1] = j / ny; base[i * 2] = a / nx * rig.w; base[i * 2 + 1] = j / ny * rig.h; if (a < nx && j < ny) idx.push(i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1) }
    const wt = rig.bones.map(b => { const w = new Float32Array(nv); for (let i = 0; i < nv; i++) w[i] = 1 - smooth(b.hard ?? .4, 1, Math.hypot((base[i * 2] - b.at[0]) / b.r[0], (base[i * 2 + 1] - b.at[1]) / b.r[1])); return w })
    const buf = (d: Float32Array, n: string, u: number) => { const b = g.createBuffer(); g.bindBuffer(g.ARRAY_BUFFER, b); g.bufferData(g.ARRAY_BUFFER, d, u); const l = g.getAttribLocation(pr, n); g.enableVertexAttribArray(l); g.vertexAttribPointer(l, 2, g.FLOAT, false, 0, 0); return b }
    buf(uv, 'u', g.STATIC_DRAW); const pb = buf(pos, 'p', g.DYNAMIC_DRAW); g.bindBuffer(g.ELEMENT_ARRAY_BUFFER, g.createBuffer()); g.bufferData(g.ELEMENT_ARRAY_BUFFER, new Uint16Array(idx), g.STATIC_DRAW)
    const tx = g.createTexture(); g.bindTexture(g.TEXTURE_2D, tx); g.pixelStorei(g.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true); try { g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, g.RGBA, g.UNSIGNED_BYTE, pic) } catch { setStill(true); return }
    for (const [a, b] of [[g.TEXTURE_MIN_FILTER, g.LINEAR], [g.TEXTURE_MAG_FILTER, g.LINEAR], [g.TEXTURE_WRAP_S, g.CLAMP_TO_EDGE], [g.TEXTURE_WRAP_T, g.CLAMP_TO_EDGE]]) g.texParameteri(g.TEXTURE_2D, a, b)
    const U = (n: string) => g.getUniformLocation(pr, n); g.uniform2f(U('size'), W, H); g.uniform2f(U('px'), rig.w, rig.h); g.enable(g.BLEND); g.blendFunc(g.ONE, g.ONE_MINUS_SRC_ALPHA)
    const four = (list: number[][] | undefined) => new Float32Array([0, 1].flatMap(i => list?.[i] ?? [0, 0, 0, 0])); g.uniform4fv(U('eye'), four(rig.eyes?.map(e => [...e.at, ...e.r]))); g.uniform4fv(U('water'), four(rig.water)); const uShut = U('shut'), uT = U('time')
    const st = rig.bones.map(() => ({ a: 0, va: 0, x: 0, vx: 0, y: 0, vy: 0 })), look = { x: 0, y: 0, tx: 0, ty: 0 }
    const aim = (e: PointerEvent) => { const r = c.getBoundingClientRect(); look.tx = Math.max(-1, Math.min(1, (e.clientX - r.left - r.width / 2) / 260)); look.ty = Math.max(-1, Math.min(1, (e.clientY - r.top - r.height / 2) / 380)) }; addEventListener('pointermove', aim, { passive: true }); addEventListener('pointerdown', aim, { passive: true })
    let raf = 0, last = performance.now(), t = Math.random() * 6, blink = 2; const calm = reduced()
    const frame = (now: number) => {
      raf = requestAnimationFrame(frame); const dt = Math.min(.04, (now - last) / 1000); last = now; if (c.offsetParent === null) return; t += dt
      const m = mood.current; if (m.joyHit) { m.joy = 1; m.joyHit = 0 } if (m.castHit) { m.cast = 1; m.castHit = 0 } m.joy = Math.max(0, m.joy - dt * .85); m.cast = Math.max(0, m.cast - dt * 1.3)
      look.x += (look.tx - look.x) * dt * 4; look.y += (look.ty - look.y) * dt * 4; blink -= dt; if (blink < -.24) blink = 1.8 + Math.random() * 3.4
      const joyE = m.joy > 0 ? Math.sin(Math.PI * Math.min(1, (1 - m.joy) * 1.6)) * (m.joy > .37 ? 1 : 0) + m.joy * .4 : 0
      const pose: Pose = { t: calm ? 0 : t, joy: calm ? 0 : Math.max(0, joyE), worry: m.worry, lookX: look.x, lookY: look.y, cast: Math.sin(Math.PI * m.cast) }
      pos.set(base); let parent = 0
      rig.bones.forEach((b, bi) => {
        const q = b.move(pose), s = st[bi], sf = b.stiff ?? 80, dp = b.damp ?? 9, ta = (q.a ?? 0) + (b.follow ? b.follow * parent * .06 : 0)
        s.va += ((ta - s.a) * sf - s.va * dp) * dt; s.a += s.va * dt; s.vx += (((q.x ?? 0) - s.x) * sf - s.vx * dp) * dt; s.x += s.vx * dt; s.vy += (((q.y ?? 0) - s.y) * sf - s.vy * dp) * dt; s.y += s.vy * dt; if (!b.follow) parent = s.va
        const co = Math.cos(s.a) - 1, si = Math.sin(s.a), sx = q.sx ?? 0, sy = q.sy ?? 0, w = wt[bi], [px, py] = b.pivot
        for (let i = 0; i < nv; i++) { const k0 = w[i]; if (k0 < .002) continue; const X = pos[i * 2] - px, Y = pos[i * 2 + 1] - py; pos[i * 2] += k0 * (X * co - Y * si + X * sx + s.x); pos[i * 2 + 1] += k0 * (X * si + Y * co + Y * sy + s.y) }
      })
      for (let i = 0; i < nv * 2; i++) pos[i] += rig.pad
      g.viewport(0, 0, c.width, c.height); g.clearColor(0, 0, 0, 0); g.clear(g.COLOR_BUFFER_BIT); g.bindBuffer(g.ARRAY_BUFFER, pb); g.bufferSubData(g.ARRAY_BUFFER, 0, pos); g.uniform1f(uShut, calm ? 0 : blink < 0 ? Math.sin(Math.PI * Math.min(1, -blink / .24)) : 0); g.uniform1f(uT, calm ? 0 : t); g.drawElements(g.TRIANGLES, idx.length, g.UNSIGNED_SHORT, 0)
    }
    raf = requestAnimationFrame(frame)
    return () => { cancelAnimationFrame(raf); removeEventListener('pointermove', aim); removeEventListener('pointerdown', aim); g.getExtension('WEBGL_lose_context')?.loseContext() }
  }, [name, width])
  if (still) return <img src={pic0(rig.art)} alt="" className={'pointer-events-none ' + className} style={{ width, ...style }} />
  return <canvas key={name + width} ref={ref} aria-hidden className={'pointer-events-none ' + className} style={{ width: W * k, height: H * k, margin: -rig.pad * k, ...style }} />
}

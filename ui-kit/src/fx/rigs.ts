/**
 * Skeletons for the painted characters, in pixels of each picture. Every bone pulls the mesh points
 * around it with a soft falloff, so head, hat, tail and arms bend as one continuous surface.
 */
export interface Pose { t: number; joy: number; worry: number; lookX: number; lookY: number; cast: number }
export interface Bone { pivot: [number, number]; at: [number, number]; r: [number, number]; hard?: number; stiff?: number; damp?: number; follow?: number; move: (p: Pose) => { a?: number; x?: number; y?: number; sx?: number; sy?: number } }
export interface Rig { art: string; w: number; h: number; pad: number; bones: Bone[]; eyes?: { at: [number, number]; r: [number, number] }[]; water?: [number, number, number, number][]; glint?: boolean }
const S = Math.sin
export const rigs: Record<string, Rig> = {
  wizard: { art: 'foxwiz', w: 942, h: 811, pad: 70, eyes: [{ at: [410, 309], r: [56, 48] }, { at: [560, 274], r: [36, 45] }], bones: [
    { pivot: [470, 800], at: [470, 610], r: [330, 300], stiff: 60, move: p => ({ sy: .016 * S(p.t * 2.1) + .05 * p.joy, sx: -.010 * S(p.t * 2.1) - .03 * p.joy, y: -26 * p.joy }) },
    { pivot: [440, 520], at: [395, 270], r: [400, 340], hard: .62, stiff: 46, damp: 7, move: p => ({ a: .034 * S(p.t * 1.25) + .055 * p.lookX + .05 * S(p.t * 11) * p.joy, y: 5 * S(p.t * 2.1 + .5) + 7 * p.lookY - 12 * p.joy, x: 9 * p.lookX }) },
    { pivot: [265, 175], at: [150, 110], r: [170, 150], hard: .25, stiff: 24, damp: 2.6, follow: -1.9, move: p => ({ a: .07 * S(p.t * 1.7 + 1) }) },
    { pivot: [240, 215], at: [205, 180], r: [78, 78], hard: .3, stiff: 160, damp: 9, follow: -.7, move: p => ({ a: S(p.t * .9) > .93 ? .26 * S(p.t * 30) : 0 }) },
    { pivot: [635, 545], at: [800, 400], r: [215, 250], hard: .5, stiff: 40, damp: 5, move: p => ({ a: .075 * S(p.t * 1.9 + .4) - .22 * p.cast + .13 * S(p.t * 13) * p.joy, y: -4 * S(p.t * 1.9) }) },
    { pivot: [742, 480], at: [848, 325], r: [170, 170], hard: .55, stiff: 30, damp: 3, follow: -.9, move: p => ({ a: .06 * S(p.t * 2.6) }) },
    { pivot: [225, 690], at: [70, 640], r: [235, 230], hard: .35, stiff: 26, damp: 3.4, move: p => ({ a: .10 * S(p.t * 1.6) + .20 * S(p.t * 9) * p.joy, y: 6 * S(p.t * 1.6 + 1) }) },
  ] },
  goggles: { art: 'foxwin', w: 1100, h: 747, pad: 90, bones: [
    { pivot: [600, 800], at: [560, 600], r: [620, 520], hard: .7, stiff: 90, damp: 6, move: p => ({ sy: .035 * S(p.t * 6.4), sx: -.022 * S(p.t * 6.4), y: -11 * Math.abs(S(p.t * 3.2)) - 40 * p.joy }) },
    { pivot: [560, 640], at: [545, 310], r: [540, 400], hard: .6, stiff: 50, damp: 6, move: p => ({ a: .055 * S(p.t * 3.2) + .03 * p.lookX, y: 6 * S(p.t * 6.4 + .6) }) },
    { pivot: [740, 385], at: [738, 445], r: [125, 80], hard: .3, move: p => ({ sy: .10 * S(p.t * 9.5) + .05, y: 5 * S(p.t * 9.5) }) },
    { pivot: [865, 625], at: [1010, 480], r: [205, 210], hard: .4, stiff: 90, damp: 7, move: p => ({ a: .20 * S(p.t * 6.4), y: -12 * S(p.t * 6.4), x: 4 * S(p.t * 6.4) }) },
    { pivot: [640, 730], at: [610, 640], r: [125, 125], hard: .3, stiff: 70, damp: 6, move: p => ({ a: -.13 * S(p.t * 6.4 + .8), y: -9 * S(p.t * 6.4 + .8) }) },
    { pivot: [420, 720], at: [190, 650], r: [290, 190], hard: .3, stiff: 40, damp: 4, move: p => ({ a: .15 * S(p.t * 4.6), y: 8 * S(p.t * 4.6) }) },
    { pivot: [330, 455], at: [205, 425], r: [150, 130], hard: .3, stiff: 60, damp: 3, follow: -1.4, move: () => ({}) },
    { pivot: [340, 260], at: [230, 230], r: [150, 120], hard: .3, stiff: 70, damp: 3, follow: -1.2, move: () => ({}) },
    { pivot: [495, 110], at: [480, 45], r: [90, 90], hard: .3, stiff: 80, damp: 3, follow: -1.6, move: () => ({}) },
  ] },
  portrait: { art: 'hud', w: 1672, h: 509, pad: 0, eyes: [{ at: [222, 219], r: [31, 33] }, { at: [334, 190], r: [27, 34] }], bones: [
    { pivot: [240, 430], at: [240, 270], r: [196, 200], hard: .1, stiff: 60, move: p => ({ sy: .02 * S(p.t * 2.2) }) },
    { pivot: [235, 390], at: [235, 215], r: [206, 200], hard: .25, stiff: 70, damp: 7, move: p => ({ a: .045 * S(p.t * 1.3) + .05 * p.lookX + .10 * S(p.t * 13) * p.joy - .06 * p.worry, y: 3 * S(p.t * 2.2) + 7 * p.lookY - 9 * p.joy + 7 * p.worry, x: 9 * p.lookX }) },
    { pivot: [110, 170], at: [70, 110], r: [76, 76], hard: .2, stiff: 120, damp: 5, follow: -1.2, move: p => ({ a: S(p.t * .8 + 2) > .9 ? .24 * S(p.t * 28) : 0 }) },
  ] },
  dragon: { art: 'dragon', w: 620, h: 576, pad: 50, bones: [
    { pivot: [310, 560], at: [310, 380], r: [380, 380], hard: .5, move: p => ({ sy: .02 * S(p.t * 2.2), sx: -.012 * S(p.t * 2.2) }) },
    { pivot: [310, 330], at: [310, 180], r: [230, 210], hard: .4, stiff: 50, move: p => ({ a: .05 * S(p.t * 1.4), y: 4 * S(p.t * 2.2) }) },
    { pivot: [170, 270], at: [60, 250], r: [170, 240], hard: .3, move: p => ({ sx: .16 * S(p.t * 7) }) }, { pivot: [450, 270], at: [560, 250], r: [170, 240], hard: .3, move: p => ({ sx: .16 * S(p.t * 7) }) },
  ] },
  castle: { art: 'homebg', w: 1200, h: 1616, pad: 0, water: [[1035, 715, 1128, 925], [958, 1022, 1052, 1200]], bones: [
    { pivot: [-40, 420], at: [40, 250], r: [260, 330], hard: .2, move: p => ({ a: .018 * S(p.t * .9), y: 5 * S(p.t * 1.3) }) },
    { pivot: [1260, 260], at: [1130, 110], r: [260, 280], hard: .2, move: p => ({ a: .018 * S(p.t * .8 + 1), y: 5 * S(p.t * 1.1) }) },
    { pivot: [1230, 1420], at: [1120, 1260], r: [190, 220], hard: .2, move: p => ({ a: .02 * S(p.t * 1.2 + 2) }) },
  ] },
}

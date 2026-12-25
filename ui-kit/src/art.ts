/** Every picture the kit uses, loaded once and shared by the DOM, canvas and WebGL layers. */
const names = `b_gear b_hammer b_hand b_prism b_rocket blooml bloomr c_coin c_gem c_heart calendar close cloud1 cloud2 cloud3 crystal crystals dragon
ev_blossom ev_crystal ev_treasure f_celestial f_crystal f_emerald foxwin foxwiz g_crate g_drop g_flower g_heart g_ice g_leaf g_moon g_star homebg hud
i_artifact i_bloom i_butterfly i_chest i_crown i_crystals i_elixir i_gift l_celestial l_crystal l_emerald lantern logo mallet n_atlas n_coll n_current n_done n_events n_lock n_shop
nextbar p_bot p_coll_top p_ev_top p_mid p_shop_bot p_shop_mid p_shop_top plaque playplate prism quests ribbon rockets s_chest s_coins s_royal s_tray star t_coins t_heart turn winbg`.split(/\s+/)
export const url = (n: string) => `./art/${n}.webp`
export const img: Record<string, HTMLImageElement> = {}
export function loadArt(progress: (p: number) => void) {
  let done = 0
  return Promise.all(names.map(n => new Promise<void>(ok => {
    const i = new Image(); img[n] = i
    const end = () => { progress(++done / names.length); ok() }
    i.onload = () => i.decode ? i.decode().then(end, end) : end(); i.onerror = end; i.src = url(n)
  })))
}

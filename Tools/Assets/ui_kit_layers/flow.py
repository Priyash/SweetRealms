import asyncio
from playwright.async_api import async_playwright
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
        pg=await b.new_page(viewport=dict(width=390,height=844),device_scale_factor=1); errs=[]; pg.on('pageerror',lambda e:errs.append(str(e)[:300]))
        n=0; shots=[]
        async def snap(t=.4):
            nonlocal n; await pg.wait_for_timeout(int(t*1000)); await pg.screenshot(path=f'/tmp/art/g{n:02d}.jpg',type='jpeg',quality=88); n+=1
        ck=lambda s:pg.locator(s).first.click(force=True)
        T=lambda s:pg.get_by_role('button',name=s).first.click(force=True)
        where=lambda:pg.evaluate('location.hash')
        await pg.goto('http://localhost:8123/#home'); await pg.wait_for_selector('#stage'); await pg.wait_for_timeout(1500)
        await T('Shop'); await pg.wait_for_timeout(1800); print('shop',await where()); await T('Get Starter Bundle'); await snap(.6); await pg.wait_for_timeout(2000); print(await pg.locator('#coins').inner_text(), await pg.locator('#gems').inner_text())
        await pg.get_by_role('tab',name='Gems').click(force=True); await snap(.9); await pg.get_by_role('tab',name='Lives').click(force=True); await snap(.9); await T('Close'); await pg.wait_for_timeout(1500); print(await where())
        await T('Collection'); await pg.wait_for_timeout(2000); await pg.get_by_text('Elixirs').click(force=True); await snap(2); await pg.get_by_text('Reveal one').click(force=True); await snap(.7); await T('Close'); await pg.wait_for_timeout(1500)
        await T('Events'); await pg.wait_for_timeout(2000); await pg.get_by_text('Blossom Festival').click(force=True); await snap(2); await pg.get_by_text('Claim 30 gems').click(force=True); await snap(.8); await T('Close'); await pg.wait_for_timeout(1500)
        await T('Atlas'); await pg.wait_for_timeout(2000); await T('Level 28, completed'); await snap(1); await T('Close'); await T('Play level 31'); await pg.wait_for_timeout(700); await pg.get_by_role('button',name='Play',exact=True).last.click(force=True); await pg.wait_for_timeout(3500); print(await where())
        # drag a legal move with the pointer
        o=await pg.evaluate('()=>{const M=window.__match,o=M.options().find(a=>!M.at(a[0],a[1]).p.sp&&!M.at(a[2],a[3]).p.sp);return [M.px(o[0]),M.py(o[1]),M.px(o[2]),M.py(o[3]),M.moves]}'); await pg.mouse.move(o[0],o[1]); await pg.mouse.down(); await pg.mouse.move(o[2],o[3],steps=4); await pg.mouse.up(); await pg.wait_for_function('!window.__match.busy',timeout=30000); print('moves',o[4],await pg.evaluate('window.__match.moves'))
        await pg.get_by_role('button',name='Hammer, 3 left').click(force=True); await snap(.5); await pg.mouse.click(39,o and await pg.evaluate('window.__match.py(6)')); await snap(.35); await pg.wait_for_function('!window.__match.busy',timeout=30000); print('crate',await pg.evaluate('!!window.__match.g[6][0].b'),await pg.locator('[aria-label^="Hammer"]').get_attribute('aria-label'))
        await pg.evaluate('()=>{const M=window.__match;M.moves=1;const o=M.options()[0];M.swap([o[0],o[1]],[o[2],o[3]])}'); await pg.wait_for_function("location.hash==='#lose'",timeout=60000); await snap(3); sc=await pg.evaluate('window.__match.score'); await pg.get_by_text('Play On').click(force=True); await pg.wait_for_function("location.hash==='#play'"); await snap(2); print('resume',sc,await pg.evaluate('[window.__match.score,window.__match.moves,window.__match.over,window.__match.busy]'))
        o=await pg.evaluate('()=>{const M=window.__match,o=M.options()[0];return M.swap([o[0],o[1]],[o[2],o[3]])}'); print('swap after resume',o)
        await T('Pause'); await snap(1.2); await pg.get_by_text('Start again').click(force=True); await pg.wait_for_timeout(2500); print('restart',await pg.evaluate('[window.__match.moves,window.__match.score]'))
        await pg.evaluate("location.hash='#win'"); await pg.wait_for_timeout(5000); await pg.get_by_text('Next Level').click(force=True); await pg.wait_for_timeout(2500); print(await where(), await pg.locator('[aria-label*=current]').first.get_attribute('aria-label'),errs)
        await b.close(); print(n)
asyncio.run(main())

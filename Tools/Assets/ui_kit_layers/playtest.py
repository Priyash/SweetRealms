import asyncio,sys
from playwright.async_api import async_playwright
JS='''async (games)=>{const w=ms=>new Promise(r=>setTimeout(r,ms));const out=[];
 const M=window.__match;let turns=0,bad=[];
 const ok=()=>{const ids=new Set();M.g.forEach((row,r)=>row.forEach((c,x)=>{if(!c)return;if(c.p&&c.b)bad.push('both '+x+','+r);if(c.p){if(ids.has(c.p.id))bad.push('dup');ids.add(c.p.id);if(Math.abs(c.p.x-x)>.01||Math.abs(c.p.y-r)>.01)bad.push('misplaced '+c.p.x+','+c.p.y+' at '+x+','+r);if(c.p.dead||c.p.hold)bad.push('ghost '+c.p.dead+c.p.hold)}else if(!c.b){let starved=false;for(let k=r;k>=0;k--){const q=M.g[k][x];if(!q)break;if(q.b){starved=true;break}}if(!starved)bad.push('empty '+x+','+r)}}));if(M.find().length)bad.push('unmatched')};
 while(!M.over&&turns<60){while(M.busy&&!M.over)await w(20);if(M.over)break;ok();const o=M.options();if(!o.length){bad.push('no options');break}const s=o.find(a=>M.g[a[1]][a[0]].p.sp&&M.g[a[3]][a[2]].p.sp)||o.find(a=>M.g[a[1]][a[0]].p.sp==='prism'||M.g[a[3]][a[2]].p.sp==='prism')||o[Math.random()*o.length|0];if(M.charge>=1)await M.cast();await M.swap([s[0],s[1]],[s[2],s[3]]);turns++}
 const t0=Date.now();while(!location.hash.match(/win|lose/)&&Date.now()-t0<30000)await w(100);
 return {turns,score:M.score,left:M.goals.map(g=>g.left),bad:[...new Set(bad)].slice(0,8),end:location.hash}}'''
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
        for i in range(int(sys.argv[1])):
            pg=await b.new_page(viewport=dict(width=390,height=844)); pg.on('pageerror',lambda e:print('ERR',str(e)[:300])); await pg.goto('http://localhost:8123/#play'); await pg.wait_for_function('window.__match'); await pg.wait_for_timeout(1500)
            print(await pg.evaluate(JS,1),flush=True); await pg.wait_for_timeout(500); await pg.close()
        await b.close()
asyncio.run(main())

const allowed=new Set(["Blue Gems","Paid Gems","Pity","TAIYAKI","ONIGIRI","DANGO","RAMEN","MEAT ON BONE","DELUXE SUSHI","FIRE CURRY","CELESTIAL SHAVED ICE","DRAGON BUN","COSMIC PARFAIT"])
Deno.serve(async req=>{
 const fail=(n:number)=>new Response(null,{status:n})
 const key=req.headers.get('x-apl-key')||''
 if(!/^[0-9a-f]{64}$/.test(key))return fail(403)
 const hash=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(key))),b=>b.toString(16).padStart(2,'0')).join('')
 let rpc='',args={}
 if(req.method==='GET'&&hash===Deno.env.get('APL_READ_HASH'))rpc='apl_snapshot_v1'
 else if(req.method==='POST'&&hash===Deno.env.get('APL_WRITE_HASH')){
 if(Number(req.headers.get("content-length"))>2048)return fail(413)
 const body=await req.json().catch(()=>null)
 if(typeof body?.name!=='string'||!/^\w{1,20}$/.test(body.name)||!body.items||typeof body.items!=='object')return fail(400)
 const items=Object.entries(body.items)
 if(items.some(([k,v])=>!allowed.has(k)||typeof v!=='number'||!Number.isSafeInteger(v)||v<0))return fail(400)
 rpc='apl_update_v1';args={p_name:body.name,p_items:Object.fromEntries(items)}
 }else return fail(403)
 const service=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
 const res=await fetch(Deno.env.get('SUPABASE_URL')+'/rest/v1/rpc/'+rpc,{method:'POST',headers:{apikey:service,Authorization:'Bearer '+service,'Content-Type':'application/json'},body:JSON.stringify(args)})
 if(!res.ok)return fail(502)
 return Response.json(await res.json(),{headers:{'Cache-Control':'no-store'}})
})
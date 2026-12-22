// Independent signed preference, scoped to the authenticated dashboard user.
async function accountOrder(req,env){
 const {mac}=await tradeKey(req,env)
 const scope=(await mac('sidebar|'+req.headers.get('oai-authenticated-user-id'))).slice(0,20)
 const key='__tq__'+scope
 async function read(value){
  if(value==null)return {scope,rev:0,names:[]}
  const raw=value.gear.slice(64)
  if(value.gear.slice(0,64)!==await mac(key+'|'+raw))throw Error()
  return {scope,...JSON.parse(raw)}
 }
 return {key,read,mac,scope}
}
async function orderPost(req,env,url,auth,reply){
 const json=(x,status=200)=>reply(JSON.stringify(x),'application/json',status)
 if(req.headers.get('origin')!==new URL(req.url).origin||req.headers.get('x-apl-order')!=='1')return json({},403)
 try{
  const raw=await req.text()
  if(raw.length>25000)return json({},413)
  const {names,rev}=JSON.parse(raw)
  if(!Number.isSafeInteger(rev)||!Array.isArray(names)||names.length>500||new Set(names).size!==names.length||names.some(n=>typeof n!=='string'||!/^[a-z0-9_]{1,20}$/.test(n)))return json({},400)
  const {key,read,mac}=await accountOrder(req,env)
  const endpoint=url+'/apl/accounts/'+key+'.json?auth='
  const reader=await auth(false)
  async function load(){
   const res=await fetch(endpoint+reader,{headers:{'X-Firebase-ETag':'true'}})
   if(!res.ok||!res.headers.get('etag'))throw Error()
   return {current:await read(await res.json()),etag:res.headers.get('etag')}
  }
  const {current,etag}=await load()
  if(current.rev!==rev)return json(current,409)
  const data={names,rev:rev+1}
  const payload=JSON.stringify(data),gear=await mac(key+'|'+payload)+payload
  const result=await fetch(endpoint+await auth(true),{method:'PUT',headers:{'Content-Type':'application/json','if-match':etag},body:JSON.stringify({gear,seen:{'.sv':'timestamp'}})})
  if(result.status===412)return json((await load()).current,409)
  if(!result.ok)throw Error()
  return json(data)
 }catch{return json({},503)}
}

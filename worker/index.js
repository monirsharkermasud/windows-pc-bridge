const json=(d,s=200)=>new Response(JSON.stringify(d),{status:s,headers:{"content-type":"application/json"}});
const hex=b=>[...new Uint8Array(b)].map(x=>x.toString(16).padStart(2,"0")).join("");
const hash=async s=>hex(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(s)));
const token=()=>hex(crypto.getRandomValues(new Uint8Array(32)));\nconst pairHtml = `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Pair Windows PC Bridge</title><style>body{font:16px system-ui;max-width:620px;margin:48px auto;padding:0 20px;color:#18202a}input,button{font:inherit;padding:12px;border-radius:8px}input{width:100%;box-sizing:border-box;border:1px solid #aaa;margin:12px 0}button{background:#1457d9;color:white;border:0;cursor:pointer}pre{white-space:pre-wrap;overflow-wrap:anywhere;background:#f2f4f7;padding:14px;border-radius:8px}small{color:#555}</style></head><body><h1>Pair your Windows PC</h1><p>Enter the pairing code shown by Windows PC Bridge. Your code is single-use and expires after 15 minutes.</p><input id="code" maxlength="12" autocomplete="one-time-code" placeholder="8-character pairing code"><button id="pair">Pair this PC</button><p id="status" role="status"></p><section id="result" hidden><h2>Connection token</h2><p>Copy this token into your Codex plugin's API key / bearer token credential field. Keep it private.</p><pre id="token"></pre><button id="copy">Copy token</button><h3>MCP endpoint</h3><pre id="url"></pre></section><script>const btn=document.getElementById('pair');btn.onclick=async()=>{const code=document.getElementById('code').value.trim().toUpperCase();document.getElementById('status').textContent='Pairing…';btn.disabled=true;try{const r=await fetch('/v1/pair',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({pairing_code:code})});const d=await r.json();if(!r.ok)throw Error(d.error||'Pairing failed');document.getElementById('token').textContent=d.client_token;document.getElementById('url').textContent=d.mcp_url;document.getElementById('result').hidden=false;document.getElementById('status').textContent='Paired successfully. Save the token now; it will not be shown again.'}catch(e){document.getElementById('status').textContent=e.message}finally{btn.disabled=false}};document.getElementById('copy').onclick=()=>navigator.clipboard.writeText(document.getElementById('token').textContent)</script></body></html>`;

const eq=(a,b)=>typeof a==="string"&&typeof b==="string"&&a.length===b.length&&[...a].every((c,i)=>c===b[i]);
export default {async fetch(req,env){
 const u=new URL(req.url);
 if(u.pathname==="/health")return json({ok:true,service:"windows-pc-bridge-relay",version:1});
 if(req.method==="POST"&&u.pathname==="/v1/register"){
  const b=await req.json();if(!/^[A-Z0-9]{6,12}$/.test(b.pairing_code||"")||typeof b.agent_secret!=="string"||b.agent_secret.length<32)return json({error:"invalid registration"},400);
  const id=env.RELAY.idFromName(await hash(b.agent_secret));const r=await env.RELAY.get(id).fetch("https://relay/register",{method:"POST",body:JSON.stringify(b)});if(!r.ok)return r;
  await env.PAIRINGS.put("p:"+b.pairing_code,id.toString(),{expirationTtl:900});return json({ok:true,expires_in:900});
 }
 if(req.method==="POST"&&u.pathname==="/v1/pair"){
  const b=await req.json(),code=String(b.pairing_code||"").toUpperCase(),idText=await env.PAIRINGS.get("p:"+code);if(!idText)return json({error:"pairing code invalid or expired"},401);
  await env.PAIRINGS.delete("p:"+code);const stub=env.RELAY.get(env.RELAY.idFromString(idText)),r=await stub.fetch("https://relay/pair",{method:"POST"});if(!r.ok)return r;
  const out=await r.json();await env.PAIRINGS.put("c:"+await hash(out.client_token),idText);return json({client_token:out.client_token,mcp_url:new URL("/mcp",req.url).toString()});
 }
 if(u.pathname==="/agent/connect"){const h=req.headers.get("authorization")||"",secret=h.startsWith("Bearer ")?h.slice(7):"";if(secret.length<32)return json({error:"unauthorized"},401);return env.RELAY.get(env.RELAY.idFromName(await hash(secret))).fetch(req);}
 if(req.method==="POST"&&u.pathname==="/mcp"){
  const h=req.headers.get("authorization")||"",t=h.startsWith("Bearer ")?h.slice(7):"",id=await env.PAIRINGS.get("c:"+await hash(t));if(!id)return json({error:"unauthorized"},401);return env.RELAY.get(env.RELAY.idFromString(id)).fetch(req);
 }
 return json({error:"not found"},404);
}};
export class RelaySession{
 constructor(ctx){this.ctx=ctx;this.agent=null;this.pending=new Map();this.seq=1;}
 async fetch(req){
  const u=new URL(req.url);
  if(u.pathname==="/register"&&req.method==="POST"){const b=await req.json();await this.ctx.storage.put("agent_hash",await hash(b.agent_secret));await this.ctx.storage.put("pairing_code",b.pairing_code);return json({ok:true});}
  if(u.pathname==="/pair"&&req.method==="POST"){if(!await this.ctx.storage.get("pairing_code"))return json({error:"pairing unavailable"},409);await this.ctx.storage.delete("pairing_code");const client_token=token();await this.ctx.storage.put("client_hash",await hash(client_token));return json({client_token});}
  if(u.pathname==="/agent/connect"){const h=req.headers.get("authorization")||"",s=h.startsWith("Bearer ")?h.slice(7):"",saved=await this.ctx.storage.get("agent_hash");if(!saved||!eq(saved,await hash(s)))return json({error:"unauthorized"},401);if(req.headers.get("Upgrade")!=="websocket")return json({error:"websocket required"},426);const pair=new WebSocketPair(),client=pair[0],ws=pair[1];ws.accept();this.agent=ws;ws.addEventListener("message",e=>{let m;try{m=JSON.parse(e.data)}catch{return}const p=this.pending.get(m.id);if(p){this.pending.delete(m.id);p.resolve(m)}});ws.addEventListener("close",()=>{if(this.agent===ws)this.agent=null});return new Response(null,{status:101,webSocket:client});}
  if(u.pathname==="/mcp"&&req.method==="POST")return this.mcp(req);
  return json({error:"not found"},404);
 }
 async call(name,args){if(!this.agent)throw Error("Windows PC agent offline");const id=this.seq++;return new Promise((resolve,reject)=>{const timer=setTimeout(()=>{this.pending.delete(id);reject(Error("PC agent timeout"))},25000);this.pending.set(id,{resolve:m=>{clearTimeout(timer);resolve(m)}});this.agent.send(JSON.stringify({id,tool:name,arguments:args||{}}));});}
 async mcp(req){
  const h=req.headers.get("authorization")||"",t=h.startsWith("Bearer ")?h.slice(7):"",saved=await this.ctx.storage.get("client_hash");if(!saved||!eq(saved,await hash(t)))return json({error:"unauthorized"},401);
  let m;try{m=await req.json()}catch{return json({error:"invalid json"},400)};const out=(result,error)=>json({jsonrpc:"2.0",id:m.id??null,...(error?{error:{code:-32000,message:error}}:{result})});
  if(m.method==="initialize")return out({protocolVersion:"2025-03-26",capabilities:{tools:{}},serverInfo:{name:"windows-pc-bridge",version:"1.0.0"}});
  if(m.method==="notifications/initialized")return new Response(null,{status:202});if(m.method==="ping")return out({});
  const tools=[["pc_status","Get Windows PC status",{}],["take_screenshot","Capture desktop",{}],["click_screen","Click screen coordinates",{x:{type:"integer"},y:{type:"integer"},button:{type:"string"},clicks:{type:"integer"}}],["scroll_screen","Scroll desktop",{amount:{type:"integer"},x:{type:"integer"},y:{type:"integer"}}],["type_text","Type text",{text:{type:"string",maxLength:2000}}],["press_key","Press allowlisted keys",{keys:{type:"array",items:{type:"string"}}}],["open_application","Open an allowlisted app",{name:{type:"string",enum:["notepad","calculator","paint","explorer","edge","chrome"]}}],["list_workspace_files","List workspace files",{}],["read_workspace_file","Read a workspace text file",{path:{type:"string"}}],["write_workspace_file","Create a workspace text file",{path:{type:"string"},content:{type:"string",maxLength:100000}}]];
  if(m.method==="tools/list")return out({tools:tools.map(([name,description,properties])=>({name,description,inputSchema:{type:"object",properties}}))});
  if(m.method==="tools/call"){try{const r=await this.call(m.params?.name,m.params?.arguments);return r.error?out(null,String(r.error)):out({content:r.content||[{type:"text",text:String(r.result??"OK")}],isError:false})}catch(e){return out(null,e.message)}}
  return out(null,"Method not supported");
 }
}
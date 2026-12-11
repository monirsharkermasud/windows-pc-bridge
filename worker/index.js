const json=(data,status=200,headers={})=>new Response(JSON.stringify(data),{status,headers:{"content-type":"application/json",...headers}});
const hex=b=>[...new Uint8Array(b)].map(x=>x.toString(16).padStart(2,"0")).join("");
const hash=async s=>hex(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(s)));
const randomToken=()=>[...crypto.getRandomValues(new Uint8Array(32))].map(x=>x.toString(16).padStart(2,"0")).join("");
const b64url=bytes=>btoa(String.fromCharCode(...new Uint8Array(bytes))).replace(/\+/g,"-").replace(/\//g,"_").replace(/=+$/,"");
const cors={"access-control-allow-origin":"*","access-control-allow-methods":"GET,POST,OPTIONS","access-control-allow-headers":"authorization,content-type"};
const html=s=>String(s).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const page=(body,status=200)=>new Response(body,{status,headers:{"content-type":"text/html; charset=utf-8","cache-control":"no-store"}});
export default {async fetch(req,env){
 const u=new URL(req.url),origin=u.origin;
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers:cors});
 if(u.pathname==="/health")return json({ok:true,service:"windows-pc-bridge-relay",version:2});
 if(u.pathname==="/.well-known/oauth-protected-resource")return json({resource:origin+"/mcp",authorization_servers:[origin],scopes_supported:["pc:control"],resource_documentation:"https://github.com/monirsharkermasud/windows-pc-bridge"});
 if(u.pathname==="/.well-known/oauth-authorization-server")return json({issuer:origin,authorization_endpoint:origin+"/oauth/authorize",token_endpoint:origin+"/oauth/token",registration_endpoint:origin+"/oauth/register",response_types_supported:["code"],grant_types_supported:["authorization_code"],code_challenge_methods_supported:["S256"],token_endpoint_auth_methods_supported:["none"],scopes_supported:["pc:control"]});
 if(req.method==="POST"&&u.pathname==="/v1/register"){
  const b=await req.json();if(!/^[A-Z0-9]{6,12}$/.test(b.pairing_code||"")||typeof b.agent_secret!=="string"||b.agent_secret.length<32)return json({error:"invalid registration"},400,cors);
  const id=env.RELAY.idFromName(await hash(b.agent_secret)),r=await env.RELAY.get(id).fetch("https://relay/register",{method:"POST",body:JSON.stringify(b)});if(!r.ok)return r;
  await env.PAIRINGS.put("p:"+b.pairing_code,id.toString(),{expirationTtl:900});return json({ok:true,expires_in:900},200,cors);
 }
 if(req.method==="POST"&&u.pathname==="/oauth/register"){
  const b=await req.json(),uris=b.redirect_uris;
  if(!Array.isArray(uris)||!uris.length||uris.some(x=>{try{const z=new URL(x);return !(z.protocol==="https:"||(z.protocol==="http:"&&["localhost","127.0.0.1","[::1]"].includes(z.hostname)));}catch{return true;}}))return json({error:"invalid_redirect_uri"},400,cors);
  const client_id=randomToken(),name=String(b.client_name||"Codex").slice(0,100);
  await env.PAIRINGS.put("client:"+client_id,JSON.stringify({redirect_uris:uris,client_name:name}),{expirationTtl:31536000});
  return json({client_id,client_id_issued_at:Math.floor(Date.now()/1000),token_endpoint_auth_method:"none",grant_types:["authorization_code"],response_types:["code"],redirect_uris:uris,client_name:name},201,cors);
 }
 if(req.method==="GET"&&u.pathname==="/oauth/authorize"){
  const p=u.searchParams,raw=await env.PAIRINGS.get("client:"+p.get("client_id")),redirect=p.get("redirect_uri"),challenge=p.get("code_challenge"),resource=p.get("resource")||"";
  if(resource&&resource!==origin+"/mcp")return page("Invalid OAuth resource");
  if(p.get("response_type")!=="code"||p.get("code_challenge_method")!=="S256"||!challenge||!raw)return page("Invalid OAuth request");
  if(!JSON.parse(raw).redirect_uris.includes(redirect))return page("Invalid redirect URI");
  const keys=["client_id","redirect_uri","state","code_challenge","code_challenge_method","resource","scope"];
  const fields=keys.map(k=>'<input type="hidden" name="'+k+'" value="'+html(p.get(k)||"")+'">').join("");
  const body='<!doctype html><meta name="viewport" content="width=device-width"><title>Connect Windows PC Bridge</title><style>body{font:16px system-ui;max-width:440px;margin:12vh auto;padding:24px;color:#17202a}input,button{box-sizing:border-box;width:100%;padding:13px;margin:8px 0;font:inherit}button{background:#165dff;color:white;border:0;border-radius:8px}small{color:#555}</style><h2>Connect your Windows PC</h2><p>Enter the one-time pairing code shown by Windows PC Bridge. This links Codex to that PC only.</p><form method="post" action="/oauth/authorize">'+fields+'<label>Pairing code</label><input name="pairing_code" required minlength="6" maxlength="12" autocomplete="one-time-code" autocapitalize="characters" pattern="[A-Za-z0-9]+"><button type="submit">Authorize this PC</button></form><small>Only enter a code from your own PC. Codes expire after 15 minutes.</small>';
  return page(body);
 }
 if(req.method==="POST"&&u.pathname==="/oauth/authorize"){
  const f=await req.formData(),clientId=String(f.get("client_id")||""),redirect=String(f.get("redirect_uri")||""),state=String(f.get("state")||""),challenge=String(f.get("code_challenge")||""),resource=String(f.get("resource")||""),scope=String(f.get("scope")||"pc:control"),code=String(f.get("pairing_code")||"").toUpperCase();
  if(resource&&resource!==origin+"/mcp")return page("Invalid OAuth resource");
  const client=await env.PAIRINGS.get("client:"+clientId);if(!client)return page("Unknown OAuth client");
  if(!JSON.parse(client).redirect_uris.includes(redirect))return page("Invalid redirect URI");
  const ip=req.headers.get("CF-Connecting-IP")||"unknown";
  const limiter=await env.RELAY.get(env.RELAY.idFromName("pairing-rate:"+await hash(ip))).fetch("https://relay/rate-limit",{method:"POST"});
  if(!limiter.ok)return page("Too many pairing attempts. Wait 15 minutes and try again.",429);
  const device=await env.PAIRINGS.get("p:"+code);if(!device)return page("Pairing code is invalid or expired. Return to Codex and try again.",400);
  await env.PAIRINGS.delete("p:"+code);
  const authCode=randomToken();await env.PAIRINGS.put("auth:"+authCode,JSON.stringify({device,client_id:clientId,redirect_uri:redirect,challenge,resource,scope}),{expirationTtl:300});
  const target=new URL(redirect);target.searchParams.set("code",authCode);if(state)target.searchParams.set("state",state);return Response.redirect(target.toString(),302);
 }
 if(req.method==="POST"&&u.pathname==="/oauth/token"){
  const f=await req.formData(),grant=String(f.get("grant_type")||""),code=String(f.get("code")||""),clientId=String(f.get("client_id")||""),redirect=String(f.get("redirect_uri")||""),verifier=String(f.get("code_verifier")||""),resource=String(f.get("resource")||"");
  if(grant!=="authorization_code")return json({error:"unsupported_grant_type"},400,cors);
  const raw=await env.PAIRINGS.get("auth:"+code);if(!raw)return json({error:"invalid_grant"},400,cors);
  const a=JSON.parse(raw),digest=b64url(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(verifier)));
  if(a.client_id!==clientId||a.redirect_uri!==redirect||a.challenge!==digest||a.resource!==resource)return json({error:"invalid_grant"},400,cors);
  await env.PAIRINGS.delete("auth:"+code);
  const access=randomToken();await env.PAIRINGS.put("c:"+await hash(access),a.device,{expirationTtl:2592000});
  return json({access_token:access,token_type:"Bearer",expires_in:2592000,scope:a.scope||"pc:control"},200,cors);
 }
 if(u.pathname==="/agent/connect"){
  const h=req.headers.get("authorization")||"",secret=h.startsWith("Bearer ")?h.slice(7):"";if(secret.length<32)return json({error:"unauthorized"},401);
  return env.RELAY.get(env.RELAY.idFromName(await hash(secret))).fetch(req);
 }
 if(req.method==="POST"&&u.pathname==="/mcp"){
  const h=req.headers.get("authorization")||"",access=h.startsWith("Bearer ")?h.slice(7):"",id=await env.PAIRINGS.get("c:"+await hash(access));
  if(!id)return json({error:"unauthorized"},401,{"www-authenticate":'Bearer resource_metadata="'+origin+'/.well-known/oauth-protected-resource"'});
  return env.RELAY.get(env.RELAY.idFromString(id)).fetch(req);
 }
 return json({error:"not found"},404);
}};
export class RelaySession{
 constructor(ctx){this.ctx=ctx;this.agent=null;this.pending=new Map();this.seq=1;}
 async fetch(req){
  const u=new URL(req.url);
  if(u.pathname==="/rate-limit"&&req.method==="POST"){
   const result=await this.ctx.storage.transaction(async txn=>{
    const now=Date.now(),current=await txn.get("rate");
    const state=!current||now-current.start>=900000?{start:now,count:0}:current;
    if(state.count>=5)return {limited:true,start:state.start};
    state.count+=1;await txn.put("rate",state);return {limited:false,start:state.start};
   });
   if(result.limited)return json({error:"too many attempts"},429);
   await this.ctx.storage.setAlarm(result.start+900000);return json({ok:true});
  }
  if(u.pathname==="/register"&&req.method==="POST"){const b=await req.json();await this.ctx.storage.put("agent_hash",await hash(b.agent_secret));await this.ctx.storage.put("pairing_code",b.pairing_code);return json({ok:true});}
  if(u.pathname==="/agent/connect"){
   const h=req.headers.get("authorization")||"",secret=h.startsWith("Bearer ")?h.slice(7):"",saved=await this.ctx.storage.get("agent_hash");
   if(!saved||saved!==await hash(secret))return json({error:"unauthorized"},401);
   if(req.headers.get("Upgrade")!=="websocket")return json({error:"websocket required"},426);
   const pair=new WebSocketPair(),client=pair[0],ws=pair[1];ws.accept();this.agent=ws;
   ws.addEventListener("message",e=>{let m;try{m=JSON.parse(e.data)}catch{return}const p=this.pending.get(m.id);if(p){this.pending.delete(m.id);p.resolve(m);}});
   ws.addEventListener("close",()=>{if(this.agent===ws)this.agent=null;});return new Response(null,{status:101,webSocket:client});
  }
  if(u.pathname==="/mcp"&&req.method==="POST")return this.mcp(req);
  return json({error:"not found"},404);
 }
 async alarm(){await this.ctx.storage.delete("rate");}
 async call(name,args){
  if(!this.agent)throw Error("Windows PC agent offline");const id=this.seq++;
  return new Promise((resolve,reject)=>{const timer=setTimeout(()=>{this.pending.delete(id);reject(Error("PC agent timeout"));},25000);this.pending.set(id,{resolve:m=>{clearTimeout(timer);resolve(m);}});this.agent.send(JSON.stringify({id,tool:name,arguments:args||{}}));});
 }
 async mcp(req){
  let m;try{m=await req.json();}catch{return json({error:"invalid json"},400);}
  const out=(result,error)=>json({jsonrpc:"2.0",id:m.id??null,...(error?{error:{code:-32000,message:error}}:{result})});
  if(m.method==="initialize")return out({protocolVersion:"2025-03-26",capabilities:{tools:{}},serverInfo:{name:"windows-pc-bridge",version:"1.0.0"}});
  if(m.method==="notifications/initialized")return new Response(null,{status:202});if(m.method==="ping")return out({});
  const tools=[["pc_status","Get Windows PC status",{}],["take_screenshot","Capture desktop",{}],["click_screen","Click screen coordinates",{x:{type:"integer"},y:{type:"integer"},button:{type:"string"},clicks:{type:"integer"}}],["scroll_screen","Scroll desktop",{amount:{type:"integer"},x:{type:"integer"},y:{type:"integer"}}],["type_text","Type text",{text:{type:"string",maxLength:2000}}],["press_key","Press allowlisted keys",{keys:{type:"array",items:{type:"string"}}}],["open_application","Open an allowlisted app",{name:{type:"string",enum:["notepad","calculator","paint","explorer","edge","chrome"]}}],["list_workspace_files","List workspace files",{}],["read_workspace_file","Read a workspace text file",{path:{type:"string"}}],["write_workspace_file","Create a workspace text file",{path:{type:"string"},content:{type:"string",maxLength:100000}}]];
  if(m.method==="tools/list")return out({tools:tools.map(([name,description,properties])=>({name,description,inputSchema:{type:"object",properties,required:({click_screen:["x","y"],scroll_screen:["amount"],type_text:["text"],press_key:["keys"],open_application:["name"],read_workspace_file:["path"],write_workspace_file:["path","content"]})[name]||[]}}))});
  if(m.method==="tools/call"){try{const r=await this.call(m.params?.name,m.params?.arguments);return r.error?out(null,String(r.error)):out({content:r.content||[{type:"text",text:"OK"}],isError:false});}catch(e){return out(null,e.message);}}
  return out(null,"Method not supported");
 }
}

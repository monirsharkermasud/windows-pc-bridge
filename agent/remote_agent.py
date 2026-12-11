from __future__ import annotations
import json, logging, threading, time, urllib.request
from typing import Any, Callable
import websocket
log=logging.getLogger("windows-pc-bridge.remote")
RELAY="https://windows-pc-bridge-relay.windowspcbridge.workers.dev"
def _register(code, secret):
    data=json.dumps({"pairing_code":code,"agent_secret":secret}).encode()
    req=urllib.request.Request(RELAY+"/v1/register",data=data,headers={"Content-Type":"application/json","User-Agent":"Windows-PC-Bridge/1.0"},method="POST")
    with urllib.request.urlopen(req,timeout=20) as r:
        if not json.loads(r.read().decode()).get("ok"): raise RuntimeError("Relay registration failed")
def _content(value):
    if hasattr(value,"mimeType") and hasattr(value,"data"):
        return [{"type":"image","data":value.data,"mimeType":value.mimeType}]
    return [{"type":"text","text":value if isinstance(value,str) else json.dumps(value,ensure_ascii=False,default=str)}]
def run_remote_agent(config:dict, tools:dict[str,Callable[...,Any]]):
    code=str(config.get("pairing_code","")); secret=str(config.get("agent_secret",""))
    if not code or len(secret)<32: log.error("Remote relay credentials missing"); return
    try: _register(code,secret); log.info("Registered with remote relay")
    except Exception: log.exception("Relay registration failed"); return
    url=RELAY.replace("https://","wss://")+"/agent/connect"
    def on_message(ws,message):
        request={}
        try:
            request=json.loads(message); name=request.get("tool")
            if name not in tools: raise ValueError("Unknown tool")
            value=tools[name](**(request.get("arguments") or {}))
            response={"id":request.get("id"),"content":_content(value)}
        except Exception as e: response={"id":request.get("id"),"error":str(e)}
        try: ws.send(json.dumps(response,ensure_ascii=False,default=str))
        except Exception: log.exception("Relay response failed")
    delay=2
    while True:
        try:
            app=websocket.WebSocketApp(url,header=[f"Authorization: Bearer {secret}"],on_message=on_message)
            app.run_forever(ping_interval=25,ping_timeout=10)
            delay=2
        except Exception: log.exception("Relay connection failed")
        time.sleep(delay); delay=min(delay*2,60)
def start_remote_agent(config,tools):
    threading.Thread(target=run_remote_agent,args=(config,tools),name="pc-bridge-relay",daemon=True).start()

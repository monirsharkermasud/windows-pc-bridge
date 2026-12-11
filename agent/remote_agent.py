from __future__ import annotations

import json
import random
import string
import threading
import time
import urllib.request

import websocket


def run_remote_agent(config: dict, tools: dict) -> None:
    base = str(config["relay_url"]).rstrip("/")
    pairing_code = str(config["pairing_code"])
    agent_secret = str(config["agent_secret"])
    register_url = base + "/v1/register"
    ws_url = base.replace("https://", "wss://").replace("http://", "ws://") + "/agent/connect"

    body = json.dumps({"pairing_code": pairing_code, "agent_secret": agent_secret}).encode()
    req = urllib.request.Request(
        register_url, data=body, method="POST",
        headers={"Content-Type": "application/json",
                 "User-Agent": "Mozilla/5.0 WindowsPCBridge/1.0"}
    )
    with urllib.request.urlopen(req, timeout=20) as response:
        if response.status != 200:
            raise RuntimeError("Relay registration failed")

    delay = 2
    while True:
        ws = None
        try:
            ws = websocket.create_connection(
                ws_url, header=[f"Authorization: Bearer {agent_secret}"],
                timeout=30, origin=base
            )
            delay = 2
            while True:
                raw = ws.recv()
                if not raw:
                    break
                try:
                    message = json.loads(raw)
                    call_id = message.get("id")
                    name = message.get("tool")
                    args = message.get("arguments") or {}
                    if name not in tools:
                        raise ValueError("Unknown tool")
                    value = tools[name](**args)
                    if hasattr(value, "data") and hasattr(value, "mimeType"):
                        content = [{"type": "image", "data": value.data,
                                    "mimeType": value.mimeType}]
                    elif isinstance(value, (dict, list)):
                        content = [{"type": "text", "text": json.dumps(value, ensure_ascii=False)}]
                    else:
                        content = [{"type": "text", "text": str(value)}]
                    reply = {"id": call_id, "content": content}
                except Exception as exc:
                    reply = {"id": message.get("id") if "message" in locals() else None,
                             "error": str(exc)[:500]}
                ws.send(json.dumps(reply, ensure_ascii=False))
        except Exception:
            time.sleep(delay)
            delay = min(delay * 2, 60)
        finally:
            if ws is not None:
                try:
                    ws.close()
                except Exception:
                    pass


def start_remote_agent(config: dict, tools: dict) -> threading.Thread | None:
    if not all(config.get(k) for k in ("relay_url", "pairing_code", "agent_secret")):
        return None
    thread = threading.Thread(target=run_remote_agent, args=(config, tools),
                              name="windows-pc-remote-relay", daemon=True)
    thread.start()
    return thread

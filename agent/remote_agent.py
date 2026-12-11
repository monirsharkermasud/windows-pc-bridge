from __future__ import annotations

import json
import logging
import threading
import time
import urllib.request

import websocket

log = logging.getLogger("windows-pc-bridge.remote")


def _register(base: str, pairing_code: str, agent_secret: str) -> None:
    body = json.dumps({"pairing_code": pairing_code, "agent_secret": agent_secret}).encode()
    request = urllib.request.Request(
        base.rstrip("/") + "/v1/register",
        data=body,
        method="POST",
        headers={"Content-Type": "application/json", "User-Agent": "WindowsPCBridge/1.0"},
    )
    with urllib.request.urlopen(request, timeout=20) as response:
        if response.status != 200:
            raise RuntimeError("Relay registration failed")


def run_remote_agent(config: dict, tools: dict) -> None:
    base = str(config["relay_url"]).rstrip("/")
    pairing_code = str(config["pairing_code"])
    agent_secret = str(config["agent_secret"])
    ws_url = base.replace("https://", "wss://").replace("http://", "ws://") + "/agent/connect"

    delay = 2
    while True:
        try:
            _register(base, pairing_code, agent_secret)
            break
        except Exception:
            log.exception("Could not register with the Windows PC Bridge relay.")
            time.sleep(delay)
            delay = min(delay * 2, 60)

    delay = 2
    while True:
        ws = None
        try:
            ws = websocket.create_connection(
                ws_url,
                header=[f"Authorization: Bearer {agent_secret}"],
                timeout=None,
                ping_interval=20,
                ping_timeout=10,
                origin=base,
            )
            log.info("Connected to the Windows PC Bridge relay.")
            delay = 2
            while True:
                raw = ws.recv()
                if not raw:
                    break
                call_id = None
                try:
                    message = json.loads(raw)
                    call_id = message.get("id")
                    name = message.get("tool")
                    if name not in tools:
                        raise ValueError("Unknown tool")
                    value = tools[name](**(message.get("arguments") or {}))
                    if hasattr(value, "data") and hasattr(value, "mimeType"):
                        content = [{"type": "image", "data": value.data, "mimeType": value.mimeType}]
                    elif isinstance(value, (dict, list)):
                        content = [{"type": "text", "text": json.dumps(value, ensure_ascii=False)}]
                    else:
                        content = [{"type": "text", "text": str(value)}]
                    reply = {"id": call_id, "content": content}
                except Exception as exc:
                    reply = {"id": call_id, "error": str(exc)[:500]}
                ws.send(json.dumps(reply, ensure_ascii=False))
        except Exception:
            log.exception("Windows PC Bridge relay connection interrupted.")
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
    thread = threading.Thread(
        target=run_remote_agent,
        args=(config, tools),
        name="windows-pc-remote-relay",
        daemon=True,
    )
    thread.start()
    return thread

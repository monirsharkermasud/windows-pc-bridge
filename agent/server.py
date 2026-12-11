from __future__ import annotations

import base64
import hmac
import io
import json
import os
import subprocess
import secrets
from pathlib import Path
from typing import Any

import pyautogui
import uvicorn
from mcp.server.fastmcp import FastMCP
from mcp.types import ImageContent
from safety import (resolve_workspace_path, validate_screen_point, validate_click, validate_scroll_amount, validate_text, validate_keys)

ROOT = Path(__file__).resolve().parents[1]
CONFIG_PATH = Path(os.environ.get("WPC_BRIDGE_CONFIG", ROOT / "config.json"))
config = json.loads(CONFIG_PATH.read_text(encoding="utf-8-sig"))
TOKEN = str(config["token"])
PORT = int(config.get("port", 8765))
WORKSPACE = Path(config.get("workspace", str(Path.home() / "PC-Control-Workspace"))).expanduser().resolve()
WORKSPACE.mkdir(parents=True, exist_ok=True)

pyautogui.FAILSAFE = True
pyautogui.PAUSE = 0.12

mcp = FastMCP("Windows PC Bridge", instructions=(
    "Control only the paired user's Windows desktop. Ask before consequential actions. "
    "Never attempt credential theft, security bypass, stealth, or actions outside the user's request."
))

ALLOWED_APPS = {
    "notepad": ["notepad.exe"],
    "calculator": ["calc.exe"],
    "paint": ["mspaint.exe"],
    "explorer": ["explorer.exe"],
    "edge": ["cmd.exe", "/c", "start", "", "msedge"],
    "chrome": ["cmd.exe", "/c", "start", "", "chrome"],
}
ALLOWED_KEYS = {
    "enter", "tab", "esc", "escape", "space", "backspace", "delete",
    "up", "down", "left", "right", "home", "end", "pageup", "pagedown",
    "ctrl", "shift", "alt", "win", "f1", "f2", "f3", "f4", "f5", "f6",
    "f7", "f8", "f9", "f10", "f11", "f12",
    *[chr(c) for c in range(ord("a"), ord("z") + 1)],
    *[str(i) for i in range(10)],
}

def safe_workspace_path(relative_path: str) -> Path:
    return resolve_workspace_path(WORKSPACE, relative_path)

class BearerAuth:
    def __init__(self, app: Any, token: str):
        self.app, self.token = app, token.encode("utf-8")

    async def __call__(self, scope, receive, send):
        if scope["type"] == "http":
            headers = dict(scope.get("headers", []))
            supplied = headers.get(b"authorization", b"").decode("utf-8", "ignore")
            prefix = "Bearer "
            candidate = supplied[len(prefix):].encode("utf-8") if supplied.startswith(prefix) else b""
            if not hmac.compare_digest(candidate, self.token):
                body = b'{"error":"Unauthorized"}'
                await send({"type": "http.response.start", "status": 401,
                            "headers": [(b"content-type", b"application/json"),
                                        (b"content-length", str(len(body)).encode())]})
                await send({"type": "http.response.body", "body": body})
                return
        await self.app(scope, receive, send)

@mcp.tool()
def pc_status() -> dict:
    """Return basic agent and display status."""
    width, height = pyautogui.size()
    return {"status": "online", "platform": "Windows", "screen_width": width,
            "screen_height": height, "workspace": str(WORKSPACE)}

@mcp.tool()
def take_screenshot() -> ImageContent:
    """Capture the current desktop and return it as an image."""
    image = pyautogui.screenshot()
    buffer = io.BytesIO()
    image.save(buffer, format="PNG")
    return ImageContent(data=base64.b64encode(buffer.getvalue()).decode("ascii"), mimeType="image/png")

@mcp.tool()
def click_screen(x: int, y: int, button: str = "left", clicks: int = 1) -> str:
    """Click a visible screen coordinate. Coordinates must be within the current display."""
    width, height = pyautogui.size()
    validate_screen_point(x, y, width, height)
    validate_click(button, clicks)
    pyautogui.click(x=x, y=y, button=button, clicks=clicks)
    return f"Clicked {button} at ({x}, {y})."

@mcp.tool()
def scroll_screen(amount: int, x: int | None = None, y: int | None = None) -> str:
    """Scroll vertically at the pointer or at the specified screen coordinate."""
    validate_scroll_amount(amount)
    if (x is None) != (y is None):
        raise ValueError("Provide both x and y, or neither.")
    if x is not None:
        width, height = pyautogui.size()
        if not (0 <= x < width and 0 <= y < height):
            raise ValueError("Scroll coordinates are outside the display.")
        pyautogui.moveTo(x, y)
    pyautogui.scroll(amount)
    return f"Scrolled {amount} steps."

@mcp.tool()
def type_text(text: str) -> str:
    """Type text into the currently focused field. Maximum 2,000 characters per call."""
    validate_text(text, 2000)
    pyautogui.write(text, interval=0.005)
    return f"Typed {len(text)} characters."

@mcp.tool()
def press_key(keys: list[str]) -> str:
    """Press a key or hotkey, such as ['ctrl','s'] or ['enter']; keys are allowlisted."""
    normalized = validate_keys(keys, ALLOWED_KEYS)
    if len(normalized) == 1:
        pyautogui.press(normalized[0])
    else:
        pyautogui.hotkey(*normalized)
    return "Pressed " + "+".join(normalized) + "."

@mcp.tool()
def open_application(name: str) -> str:
    """Open an allowlisted application: notepad, calculator, paint, explorer, edge, or chrome."""
    key = name.strip().lower()
    if key not in ALLOWED_APPS:
        raise ValueError("Application is not allowlisted.")
    subprocess.Popen(ALLOWED_APPS[key], shell=False)
    return f"Requested launch of {key}."

@mcp.tool()
def list_workspace_files() -> list[dict]:
    """List files under the dedicated PC-Control-Workspace folder (one level deep)."""
    results = []
    for p in sorted(WORKSPACE.iterdir()):
        if p.is_file():
            results.append({"name": p.name, "size_bytes": p.stat().st_size})
    return results

@mcp.tool()
def read_workspace_file(path: str) -> str:
    """Read a UTF-8 text file from PC-Control-Workspace; maximum 200 KB."""
    target = safe_workspace_path(path)
    if not target.is_file():
        raise FileNotFoundError("File does not exist.")
    if target.stat().st_size > 200_000:
        raise ValueError("File exceeds the 200 KB read limit.")
    return target.read_text(encoding="utf-8")

@mcp.tool()
def write_workspace_file(path: str, content: str) -> str:
    """Create a new UTF-8 text file inside PC-Control-Workspace; will not overwrite."""
    target = safe_workspace_path(path)
    if target.exists():
        raise FileExistsError("Refusing to overwrite an existing file.")
    if len(content.encode("utf-8")) > 100_000:
        raise ValueError("Content exceeds the 100 KB write limit.")
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(content, encoding="utf-8")
    return f"Created {target.name} in the workspace."

if __name__ == "__main__":
    if config.get("relay_url") and config.get("agent_secret") and config.get("pairing_code"):
        # Rotate the one-time pairing code on every agent start.
        alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        config["pairing_code"] = "".join(secrets.choice(alphabet) for _ in range(12))
        CONFIG_PATH.write_text(json.dumps(config, indent=2), encoding="utf-8")
        from remote_agent import start_remote_agent
        start_remote_agent(config, {
            "pc_status": pc_status,
            "take_screenshot": take_screenshot,
            "click_screen": click_screen,
            "scroll_screen": scroll_screen,
            "type_text": type_text,
            "press_key": press_key,
            "open_application": open_application,
            "list_workspace_files": list_workspace_files,
            "read_workspace_file": read_workspace_file,
            "write_workspace_file": write_workspace_file,
        })
    app = BearerAuth(mcp.streamable_http_app(), TOKEN)
    uvicorn.run(app, host="127.0.0.1", port=PORT, log_level="warning")

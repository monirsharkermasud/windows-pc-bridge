---
name: windows-pc-control
description: Use when the user asks to inspect or control their own paired Windows PC through the Windows PC Bridge MCP tools.
---

# Windows PC Bridge

Use the connected Windows PC Bridge MCP tools only for the user's own paired computer. Start with `pc_status` and use `take_screenshot` when visual context is needed. Explain consequential actions and obtain confirmation before destructive or externally visible actions. Use only the provided tools; do not attempt shell execution, privilege escalation, credential access, or filesystem access outside the dedicated workspace.

## First-time connection

1. On the Windows PC, extract the official repository ZIP and double-click `START-WINDOWS.bat`.
2. Keep the agent running. Read the one-time pairing code shown in its console.
3. Import/connect the plugin in a Codex client that supports remote MCP OAuth.
4. Codex opens the relay authorization page. Enter the one-time pairing code from your PC and approve the connection.
5. Return to Codex and test with `pc_status`. The OAuth token is stored by the client; never share it.

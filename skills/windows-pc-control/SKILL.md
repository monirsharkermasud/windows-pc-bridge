---
name: windows-pc-control
description: Use when the user asks to inspect or control their own paired Windows PC through Windows PC Bridge.
---

# Windows PC Bridge

Use this MCP server only for the Windows computer the user explicitly paired.

## Safety
- Treat the paired desktop as the user's private device. Never attempt stealth, credential extraction, security bypass, or actions outside the user's request.
- Ask before consequential actions such as sending messages, submitting forms, deleting or overwriting user data, or making purchases.
- Use screenshots and status checks to understand the current state before interacting.
- Only use the exposed allowlisted applications and the dedicated PC-Control-Workspace file tools.
- Do not claim an action succeeded unless the tool result confirms it.

## Available workflow
- Use `pc_status` to confirm the agent is online and inspect display dimensions.
- Use `take_screenshot` to inspect the visible desktop.
- Use `click_screen`, `scroll_screen`, `type_text`, and `press_key` for requested UI interaction.
- Use `open_application` only with the allowlisted app names.
- Use workspace file tools only for files in the dedicated workspace.
- If the agent is offline, tell the user to start Windows PC Bridge on that PC; do not suggest disabling security controls.

## First-time connection
1. Download and extract the official repository ZIP, then double-click `START-WINDOWS.bat`.
2. Keep the console window open and note the one-time pairing code it displays.
3. Install or enable the Windows PC Bridge plugin in Codex.
4. When Codex opens the OAuth authorization page, enter the pairing code from the Windows console.
5. Confirm that authorization succeeds, then call `pc_status` to verify the paired PC is online.
6. Pairing codes expire after 15 minutes and can be used once. Restart Windows PC Bridge to generate a fresh code if needed.

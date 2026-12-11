# MSM CODEMODE — Windows PC Bridge

**Publisher / brand:** MSM CODEMODE

A Windows 11 desktop-control agent that lets a Codex-compatible MCP client connect to the user's own PC. Every installation has its own agent secret, one-time pairing code, and isolated relay session.

## Features
- Desktop status and screenshots
- Mouse clicks, scrolling, keyboard shortcuts, and text entry
- Launching a small allowlist of common applications
- Reading and creating text files only inside a dedicated workspace
- OAuth 2.1 authorization-code flow with PKCE for client pairing
- Outbound authenticated WebSocket connection; no inbound PC port or domain required

No arbitrary shell/PowerShell execution, unrestricted filesystem access, remote account management, privilege escalation, or shutdown/reboot controls are exposed.

## Requirements
- Windows 11
- Python 3.11+
- Internet access during setup and while using the relay
- WinGet (App Installer) only if Python needs to be installed automatically

Cloudflare Tunnel, a custom domain, and a ChatGPT Desktop app are not required for the hosted relay.

## One-click Windows setup
1. Download the [latest relay branch ZIP](https://github.com/monirsharkermasud/windows-pc-bridge/archive/refs/heads/feature/remote-relay.zip).
2. Extract the ZIP to a normal folder.
3. Double-click `START-WINDOWS.bat`.
4. Wait for setup to finish. The console displays a one-time pairing code.
5. Keep the Windows PC Bridge agent running while using Codex.

The launcher installs Python when needed and installs the project dependencies. Windows may ask for approval when Python is installed. It does not require you to type PowerShell commands.

## Codex plugin connection
The portable plugin package is in the repository root:
- `plugin.json` — plugin metadata
- `mcp.json` — remote MCP endpoint and OAuth 2.1 PKCE configuration
- `skills/windows-pc-control/SKILL.md` — safe-use workflow

When the plugin is installed in a Codex-compatible plugin client, choose Connect/Authorize. The browser opens the Windows PC Bridge authorization page. Enter the one-time pairing code displayed by the Windows setup window. Then verify the connection with `pc_status`.

Twelve-character pairing codes expire after 15 minutes, can be used once, and have per-IP attempt limiting. Restart Windows PC Bridge to generate a fresh code. OAuth access tokens expire after 30 days; reconnect to pair again when required.

## Local tests
GitHub Actions runs Windows CI on Python 3.11 and 3.12 for pushes and pull requests. Locally:
```powershell
python -m pip install -r requirements-dev.txt -r requirements.txt
python -m pytest -q
```

## Security
- Each Windows installation uses its own random agent secret and dedicated relay session.
- The agent connects outbound over TLS WebSocket; the relay cannot initiate an arbitrary inbound connection to the PC.
- The local configuration file contains secrets and is restricted to the current Windows account. Never share `config.json`.
- Anyone holding a paired OAuth access token can control that paired PC within the implemented tool limits. Keep Codex account access and tokens private.
- Use only on a PC you own or are explicitly authorized to administer. Ask before consequential actions.

## Project and release status
This is an experimental public-source preview, not yet an approved public Codex marketplace listing. OAuth pairing and relay routing are implemented, but comprehensive Streamable HTTP interoperability, token refresh/revocation, cross-user isolation/load tests, and end-to-end verification on a freshly installed Windows PC remain before production release. The current Worker source adds a five-attempts-per-IP/15-minute pairing limit; this hardening change is not yet deployed to the hosted relay. Public directory publication also requires verified publisher details, privacy/terms/support pages, icon, demo, and review approval.

See [Remote relay documentation](docs/REMOTE-RELAY.md) and [Security model](docs/SECURITY.md).

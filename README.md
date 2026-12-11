# Windows PC Bridge

A self-hosted Windows 11 desktop-control bridge for Codex-compatible MCP clients. Every person runs their own agent on their own PC, with a separate random bearer token. There is no shared PC and no central operator server.

## Features
- Desktop status and screenshots
- Mouse clicks, scrolling, keyboard shortcuts and text entry
- Launching an allowlist of common applications
- Reading and creating text files only inside a dedicated workspace
- Per-installation bearer authentication
- Quick Tunnel for testing, or a named Cloudflare Tunnel for a stable hostname

No arbitrary shell/PowerShell execution, unrestricted filesystem access, remote account management, or shutdown/reboot controls are exposed.

## Requirements
- Windows 11
- Python 3.11+
- Cloudflare \`cloudflared\` CLI on PATH
- MCP client supporting Streamable HTTP and custom bearer headers

## One-click Windows quick setup (no domain required)
1. Download the ZIP from the GitHub repository and extract it.
2. Double-click `START-WINDOWS.bat`.
3. The launcher checks for WinGet, installs Python 3.12 and Cloudflare `cloudflared` if missing, then runs the project installer and starts a Quick Tunnel.
4. Open `connection-info.txt` in the extracted project folder and copy the MCP endpoint and bearer header into your MCP client.

The launcher may request Windows installer approval. If WinGet is unavailable, install **App Installer** from Microsoft Store and retry. Quick Tunnel URLs are temporary and may change after restart. Never share `connection-info.txt` or `config.json`.

## Install and start manually
1. Install Python: https://www.python.org/downloads/windows/
2. Install cloudflared: https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/downloads/
3. Download this repository and extract it to a local folder.
4. Open PowerShell in that folder:
   \`\`\`powershell
   Set-ExecutionPolicy -Scope Process Bypass
   .\scripts\install.ps1
   .\scripts\start.ps1
   \`\`\`
5. The first run creates a random token in \`config.json\`, restricts that file to your Windows account, and writes private connection details to \`connection-info.txt\`.
6. Configure your MCP client with the endpoint and Authorization header shown in that file.

## Stable connection (recommended)
A Cloudflare Named Tunnel gives this PC a stable hostname, for example \`https://pc.example.com/mcp\`. You need a domain already managed in your own Cloudflare account.

Run:
\`\`\`powershell
.\scripts\setup-named-tunnel.ps1
.\scripts\start.ps1
\`\`\`
The setup script opens Cloudflare login, creates a named tunnel, routes your hostname, writes a local tunnel configuration, and changes this installation to named-tunnel mode. Keep the Cloudflare credentials under your Windows profile private. Your hostname remains stable while your domain, DNS route, tunnel and account remain active.

To return to temporary Quick Tunnel mode, edit \`config.json\` and set \`tunnel_mode\` to \`quick\`. Quick Tunnel hostnames change and are intended for testing.

## Automatic startup
Run \`.\scripts\install-startup.ps1\` to start the agent and configured tunnel at your Windows sign-in. Remove it with \`.\scripts\uninstall-startup.ps1\`. With Quick Tunnel, the generated hostname may change after restart; inspect \`connection-info.txt\` after startup. A named tunnel keeps its configured hostname.

## Client configuration
- Transport: MCP Streamable HTTP
- URL: the MCP endpoint in \`connection-info.txt\` (ends with \`/mcp\`)
- Header: \`Authorization: Bearer <your-token>\`

The client must support custom headers. Never share \`config.json\` or \`connection-info.txt\`.

## Automated tests
GitHub Actions runs Windows CI on Python 3.11 and 3.12 for every push and pull request. Locally:
\`\`\`powershell
python -m pip install -r requirements-dev.txt -r requirements.txt
python -m pytest -q
\`\`\`

## Security
The local server binds to 127.0.0.1. The bearer token is generated locally and the installer restricts its config file to the current Windows account. Anyone with both the tunnel URL and token can operate the desktop within the implemented tool limits. Only connect trusted clients; do not use on a shared/public PC. See [Security model](docs/SECURITY.md).

## Remote relay and Codex plugin

The repository now includes a remote relay and a portable Codex plugin package (`plugin.json`, `mcp.json`, and `skills/windows-pc-control/`). Each Windows installation generates its own agent secret and one-time pairing code; the relay maps each client token to exactly one agent session.

1. Download and extract the latest ZIP from the `feature/remote-relay` branch.
2. Double-click `START-WINDOWS.bat`. Keep the window open; it prints a one-time pairing code.
3. Add/import the plugin package in a Codex plugin client with remote MCP OAuth support.
4. When Codex opens the authorization page, enter the one-time pairing code shown on your PC. OAuth securely issues a client token to that Codex session.
5. Test with `pc_status`.

Pairing codes expire after 15 minutes and are single-use. Client tokens are secrets: anyone holding a token can control the paired PC within the tool limits. Do not publish or share them. The relay endpoint is hosted centrally, but each user runs and owns their own Windows agent. The relay is not an approved public marketplace listing.

The relay includes OAuth authorization-code + PKCE, dynamic client registration, per-client token mapping, and the MCP initialize, tools/list, and tools/call request path over Streamable HTTP POST. Full MCP transport conformance, refresh/revocation, rate limiting, cross-session load testing, and end-to-end validation on a freshly updated Windows PC remain release blockers. Treat this as an experimental preview, not a production security boundary.

## Public distribution status
This is a public source repository with CI and setup scripts, not a centrally hosted SaaS or an approved marketplace listing. Users must configure their own Windows PC, Cloudflare account/domain for a stable hostname, and MCP client. A marketplace listing still requires publisher metadata, compatibility validation, privacy/security review and approval.

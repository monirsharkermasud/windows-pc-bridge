# Windows PC Bridge

A self-hosted Windows 11 desktop-control bridge for Codex-compatible MCP clients. Each person runs their own agent on their own PC, with a separate random bearer token. There is no central operator or shared PC.

## Features
- Desktop status and screenshots
- Mouse clicks, scrolling, keyboard shortcuts and text entry
- Launching an allowlist of common applications
- Reading and creating text files only inside a dedicated workspace

No arbitrary shell/PowerShell execution, unrestricted filesystem access, remote account management, or shutdown/reboot controls are exposed. PyAutoGUI fail-safe is enabled.

## Requirements
- Windows 11
- Python 3.11+
- Cloudflare \`cloudflared\` CLI on PATH
- MCP client supporting Streamable HTTP and custom bearer headers

## Install
1. Install Python: https://www.python.org/downloads/windows/
2. Install cloudflared: https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/downloads/
3. Extract this repository to a local folder.
4. Open PowerShell in that folder:
   \`\`\`powershell
   Set-ExecutionPolicy -Scope Process Bypass
   .\scripts\install.ps1
   .\scripts\start.ps1
   \`\`\`
5. The script prints an HTTPS Quick Tunnel URL and creates private \`connection-info.txt\` with the endpoint and bearer token.
6. Configure the remote MCP client for Streamable HTTP at \`https://<random>.trycloudflare.com/mcp\` with header \`Authorization: Bearer <token>\`.
7. Optional sign-in startup: \`.\scripts\install-startup.ps1\`; remove with \`.\scripts\uninstall-startup.ps1\`.

## Security
The server binds to 127.0.0.1 and authenticates every HTTP request with a per-installation token. Anyone holding both the tunnel URL and token can operate the desktop within the implemented limits. Treat the token as a password. Only connect trusted clients and do not use on a shared/public PC. Quick Tunnel hostnames are temporary and can change after restart. This is a community starter and has not had an independent security audit.

## Tools
\`pc_status\`, \`take_screenshot\`, \`click_screen\`, \`scroll_screen\`, \`type_text\`, \`press_key\`, \`open_application\`, \`list_workspace_files\`, \`read_workspace_file\`, \`write_workspace_file\`.

## Distribution status
This is a public source repository, not a centrally hosted SaaS or approved marketplace listing. Marketplace publication requires additional testing, publisher metadata, documented endpoint configuration, privacy/security review, and approval.

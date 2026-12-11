# Remote relay and Codex plugin

The relay is hosted at `https://windows-pc-bridge-relay.windowspcbridge.workers.dev`.

## Connection flow
- Each Windows installation generates a random local agent secret and an twelve-character one-time pairing code.
- The agent makes an outbound authenticated WebSocket connection. No inbound Windows port is opened for the relay.
- Codex uses OAuth 2.1 authorization code with PKCE and dynamic client registration.
- The user enters their local pairing code on the OAuth authorization page. The code is consumed once and maps that Codex OAuth token to exactly one Durable Object session.
- The relay forwards MCP requests only to that paired agent.

## Windows setup
1. Download and extract the repository ZIP.
2. Double-click `START-WINDOWS.bat`.
3. Keep the console window open; it displays the one-time pairing code.
4. Install the plugin package in a Codex-compatible plugin client and complete its OAuth prompt using that code.
5. Verify with `pc_status`.

## Security limits and release status
The Windows agent exposes desktop status, screenshots, mouse/keyboard interaction, a small allowlist of applications, and a dedicated workspace file API. It does not expose arbitrary shell execution, unrestricted filesystem access, privilege escalation, or shutdown/reboot controls.

The relay implements initial OAuth 2.1 PKCE pairing, DCR, 30-day bearer-token expiry, and per-device routing. The current Worker source includes a five-attempts-per-IP/15-minute pairing limit, but that hardening change is pending deployment. Token refresh/revocation, comprehensive Streamable HTTP/SSE interoperability, load/isolation testing, and fresh Windows end-to-end testing also remain outstanding. Treat this as an experimental preview, not a production security boundary. Do not publish client tokens, agent secrets, or `config.json`.

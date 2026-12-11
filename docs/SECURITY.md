# Security model and limitations

- One installation equals one user-controlled desktop; no central server stores devices or credentials.
- The local server binds to loopback only.
- A cryptographically random bearer token is generated during installation.
- Requests without the exact bearer token are rejected before reaching MCP.
- No arbitrary command execution, PowerShell tool, browser-cookie access, password-store access, or unrestricted file API is provided.
- Workspace file operations are constrained to the user's PC-Control-Workspace; writes create new files only.
- Keyboard and pointer tools can interact with any currently visible app. Pair only with a trusted client.
- PyAutoGUI's upper-left fail-safe is enabled.
- The agent does not bypass Windows UAC or lock-screen protections.
- Both tunnel URL and token are required.
- Quick Tunnel hostnames are ephemeral and may change after restart.
- This community starter is not audited security software. Review and test before broad deployment.

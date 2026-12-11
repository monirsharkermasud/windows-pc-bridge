# Security model and limitations

- One installation equals one user-controlled desktop; there is no central server storing devices or credentials.
- The local agent binds to loopback only (127.0.0.1).
- A cryptographically random bearer token is generated during installation.
- The installer restricts \`config.json\` to the current Windows account using an explicit Windows ACL.
- Requests without the exact bearer token are rejected before reaching MCP.
- No arbitrary command execution, PowerShell tool, browser-cookie access, password-store access, or unrestricted file API is provided.
- Workspace file operations resolve paths (including symlinks) and reject paths outside the dedicated PC-Control-Workspace; writes create new files only.
- Pointer and keyboard tools can interact with any currently visible app. Pair only with a trusted client.
- PyAutoGUI's upper-left fail-safe is enabled.
- The agent does not bypass Windows UAC or lock-screen protections.
- Both the tunnel URL and bearer token are required. Keep the token and Cloudflare tunnel credentials private.
- Quick Tunnel hostnames are ephemeral. A Named Tunnel provides a stable hostname when configured with a domain in the user's Cloudflare account.
- The public tunnel is an ingress path to the user's own local agent; it does not grant the repository owner access to the PC.
- This community starter is not audited security software. Review and test before broad deployment.

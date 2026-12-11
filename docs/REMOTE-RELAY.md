# Remote relay (experimental)

This branch adds a Cloudflare Worker and Durable Object relay for browser-accessible remote MCP.

- Windows installs register an agent secret and short-lived one-time pairing code.
- Pairing exchanges that code for a per-client bearer token.
- Agent connectivity is outbound WebSocket; no inbound Windows port is exposed.
- MCP requests are forwarded to the paired agent.

Status: experimental relay server only. The Windows WebSocket client, installer provisioning, MCP interoperability tests, abuse controls, and production hardening are not yet complete. Never commit agent or client secrets.
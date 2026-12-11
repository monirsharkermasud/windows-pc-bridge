# Remote MCP client configuration

Use a client that supports MCP Streamable HTTP and custom HTTP headers.

- Transport: Streamable HTTP
- URL: the MCP endpoint shown in your local \`connection-info.txt\` (ends with \`/mcp\`)
- Header name: \`Authorization\`
- Header value: \`Bearer <your-token>\`

For a stable URL, use your own Cloudflare Named Tunnel and domain by running \`scripts/setup-named-tunnel.ps1\`. Quick Tunnel URLs are temporary and can change after restart.

Never share your token, \`config.json\`, or \`connection-info.txt\` in public issues, screenshots, shared config, or source control. A client without custom-header support cannot securely connect to this starter as-is.

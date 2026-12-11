# Privacy Policy — Windows PC Bridge

Last updated: 11 December 2026

Windows PC Bridge is an experimental open-source project that lets a user connect Codex to a Windows computer they own. This policy describes the current implementation in this repository. The project maintainer should review it before using it as a public marketplace policy.

## Information processed

- **Pairing and authentication:** the relay receives a one-time pairing code and a random device secret from the Windows agent. It stores the pairing code temporarily, stores a hash of the device secret in the device's Durable Object, and stores OAuth client metadata and hashes of issued access tokens in Cloudflare KV.
- **Desktop data:** when Codex calls a tool, the relay forwards the requested action to the paired PC. Tool responses can include screenshots, visible screen contents, text entered by the user, application status, and files the user explicitly reads from the dedicated workspace.
- **Local configuration:** the Windows PC stores its agent secret, local MCP token, pairing code, and settings in `config.json`, with Windows file permissions restricted to the current user. Workspace files remain on that PC unless the user asks Codex to read them.
- **Service metadata:** Cloudflare processes network requests and may process operational/security metadata under its own terms and retention policies.

## How information is used and shared

Desktop information is transmitted to the Codex client through the relay so that Codex can perform the action requested by the user. The relay is not designed to persist screenshots, typed text, or workspace file contents in KV or Durable Object storage. The relay stores authentication and routing metadata needed to connect each Codex client to its paired PC.

Information is processed by the service providers required to operate the user's Codex client and the Cloudflare-hosted relay. Their own privacy terms also apply. Do not use the bridge with sensitive information unless you are comfortable sending that information to the connected AI client and service providers.

## Retention and security

- Twelve-character pairing codes expire after 15 minutes, are single-use, and are subject to an attempt limit.
- OAuth access tokens expire after 30 days.
- OAuth client registration metadata expires after one year.
- Authentication secrets are stored locally or as hashes where supported; never publish `config.json`, agent secrets, or access tokens.
- The project uses TLS for the relay connection and limits the Windows agent to allowlisted applications and a dedicated workspace API.

The project is experimental. No security measure can guarantee absolute protection. Users should keep Windows, Codex, and their network environment secure.

## User choices

Users can stop the Windows agent at any time. Removing the plugin authorization from Codex removes the client-side credential, but the current preview has no server-side token-revocation dashboard; issued access tokens remain valid until their 30-day expiry. Delete the local installation/configuration when you no longer use the agent.

## Contact

For questions or security reports, use the repository's [GitHub Issues](https://github.com/monirsharkermasud/windows-pc-bridge/issues). Do not include pairing codes, tokens, screenshots, or other private information in public issues.

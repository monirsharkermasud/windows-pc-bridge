# MSM CODEMODE public plugin submission checklist

## Prepared in the repository
- [x] Portable Agent Plugins package with one remote MCP server.
- [x] OAuth 2.1 authorization-code flow with PKCE and Dynamic Client Registration configuration.
- [x] MSM CODEMODE listing metadata, privacy/terms/support URLs, and four icon assets.
- [x] Five positive and three negative reviewer test cases drafted.
- [x] GitHub Actions package artifact built successfully.
- [x] Windows CI covers Python 3.11/3.12; Worker JavaScript and PowerShell syntax checks are being added.

## Required before public submission
- [ ] Deploy the latest Worker source, including per-IP pairing-attempt limits.
- [ ] Verify the hosted OAuth endpoints and complete a live MCP tool scan.
- [ ] Pair a freshly installed Windows 11 agent and verify every tool end-to-end.
- [ ] Execute the five positive and three negative reviewer cases against a dedicated test PC.
- [ ] Record and host an accessible demo walkthrough.
- [ ] Complete individual or business verification in the OpenAI Developer organization and select the verified MSM CODEMODE publisher identity.
- [ ] Complete the portal's domain-verification challenge on the MCP hostname.
- [ ] Upload the package, resolve automated findings, and submit it for review.

The repository package is a release candidate, not an approved or published directory listing. The current hosted relay has not yet been verified end-to-end with a fresh Windows installation.

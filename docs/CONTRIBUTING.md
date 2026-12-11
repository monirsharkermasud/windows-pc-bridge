# Contributing

Open issues for reproducible bugs and feature requests. Never include access tokens, tunnel URLs, private screenshots, Cloudflare credentials, or personal files.

Pull requests should:
- Keep the service bound to loopback.
- Preserve per-installation bearer authentication.
- Avoid arbitrary shell execution and unrestricted file access.
- Add tests for path validation, authentication, and argument bounds.
- Update security documentation for new capabilities.
- Pass the Windows GitHub Actions CI workflow.

Arrange an independent security review before distributing binaries or using this with real accounts.

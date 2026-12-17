## 0.1.0

- Initial release of `x_connect`.
- X (Twitter) OAuth 2.0 Authorization Code Flow with PKCE (`S256`) via popup and redirect (`https://x.com/i/oauth2/authorize`).
- Stateless architecture with safe URL cleanup (preserving app query params and `#hash`), error reporting, and `XConnectButton`.

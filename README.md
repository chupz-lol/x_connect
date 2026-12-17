Integrate X (Twitter) OAuth 2.0 PKCE authentication into your Flutter Web app.

## Features

- Official X OAuth 2.0 Authorization Code Flow with PKCE (`S256`) via `https://x.com/i/oauth2/authorize`
- Popup login (no page reload) and full-page redirect flow
- Privacy-first defaults (`users.read`, `tweet.read` — no email or phone scopes)
- Zero external JS dependencies and stateless by design (no bundled storage)
- Customizable `XConnectButton` with bundled X SVG logos

## Getting started

1. Open the [X Developer Portal](https://developer.x.com/), enable **OAuth 2.0** in User authentication settings, register your **Callback URI / Redirect URL**, and copy your **Client ID** (and **Client Secret** if using a confidential backend client).
2. Add the dependency to `pubspec.yaml`:

```yaml
dependencies:
  x_connect: ^0.1.0
```

3. Import the package:

```dart
import 'package:x_connect/x_connect.dart';
```

> **Deployment note (COOP):** Popup login reads the same-origin redirect callback from the popup window. If your server sends a `Cross-Origin-Opener-Policy` header, use `same-origin-allow-popups` (or use `connectWithRedirect` for full-page redirects).

## Usage

Initialize `XConnectManager`:

```dart
final manager = XConnectManager();

await manager.initialize(
  clientId: 'YOUR_X_OAUTH2_CLIENT_ID',
  redirectUri: 'https://my-app.com/callback',
  scopes: const [XScope.usersRead, XScope.tweetRead],
);
```

### Popup Login

```dart
final result = await manager.adapter.connect();

if (result != null &&
    result.authorizationCode != null &&
    result.codeVerifier != null) {
  // Exchange authorizationCode + codeVerifier on your backend at:
  // POST https://api.x.com/2/oauth2/token
  await myServer.exchangeCodeAndFetchUser(
    authorizationCode: result.authorizationCode!,
    codeVerifier: result.codeVerifier!,
  );
}
```

### Full-Page Redirect Flow (Mobile / COOP Fallback)

```dart
// Before redirecting, persist pkce.codeVerifier and pkce.state in your storage.
final pkce = manager.adapter.connectWithRedirect();

// After returning from x.com:
final callback = manager.adapter.handleRedirectCallback(
  Uri.base,
  expectedState: savedState,
  codeVerifier: savedCodeVerifier,
);
```

`handleRedirectCallback` removes only OAuth query parameters (preserving your app's query params and `#hash`) and returns `XAuthResult` with `authorizationCode`, or `hasError == true` on rejection.

### Connect Button

```dart
XConnectButton(
  username: username,
  isLoading: isLoading,
  onConnect: _connect,
  onDisconnect: _disconnect,
)
```

Available logo variants: `XLogoColor.black`, `XLogoColor.white`.

See the [`example/`](example/) directory for a complete client + backend token exchange example.

## Contributing

Issues and pull requests are welcome.

## License

MIT License.

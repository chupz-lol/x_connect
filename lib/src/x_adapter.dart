import 'package:x_connect/src/web_connect/x_web_stub.dart'
    if (dart.library.js_interop) 'package:x_connect/src/web_connect/x_web.dart';
import 'package:x_connect/src/x_models.dart';

/// Unified interface for X (Twitter) OAuth 2.0 PKCE login in Flutter Web.
abstract class XAdapter {
  /// Initializes the adapter.
  Future<void> init();

  /// Opens the X OAuth 2.0 PKCE popup and returns an [XAuthResult], or `null`
  /// if the user closed the popup.
  Future<XAuthResult?> connect({
    XPkcePair? pkce,
    List<XScope>? scopes,
    Duration timeout = const Duration(minutes: 5),
  });

  /// Starts a full-page OAuth 2.0 Authorization Code + PKCE (`S256`) redirect.
  ///
  /// Returns the generated [XPkcePair] so your app can persist `codeVerifier`
  /// and `state` before navigation.
  XPkcePair connectWithRedirect({XPkcePair? pkce, List<XScope>? scopes});

  /// Parses the incoming browser [uri] after returning from a PKCE redirect.
  XAuthResult? handleRedirectCallback(
    Uri uri, {
    String? expectedState,
    String? codeVerifier,
  });

  /// Clears cached in-memory state.
  Future<void> disconnect();

  /// Last received OAuth 2.0 authorization `code`, if any.
  String? get authorizationCode;
}

/// Web implementation of [XAdapter].
class XAdapterWeb implements XAdapter {
  final XWeb _service = XWeb();

  /// X App OAuth 2.0 Client ID from the X Developer Portal.
  final String clientId;

  /// Callback Redirect URI registered in the X Developer Portal.
  final String redirectUri;

  /// Default OAuth 2.0 scopes requested during login.
  final List<XScope> defaultScopes;

  String? _cachedAuthorizationCode;

  /// Creates an [XAdapterWeb].
  XAdapterWeb({
    required this.clientId,
    required this.redirectUri,
    this.defaultScopes = const [XScope.usersRead, XScope.tweetRead],
  });

  @override
  String? get authorizationCode => _cachedAuthorizationCode;

  @override
  Future<void> init() async {}

  @override
  Future<XAuthResult?> connect({
    XPkcePair? pkce,
    List<XScope>? scopes,
    Duration timeout = const Duration(minutes: 5),
  }) async {
    final result = await _service.loginWithPopup(
      clientId: clientId,
      redirectUri: redirectUri,
      scopes: scopes ?? defaultScopes,
      pkce: pkce,
      timeout: timeout,
    );

    if (result != null && result.authorizationCode != null) {
      _cachedAuthorizationCode = result.authorizationCode;
    }

    return result;
  }

  @override
  XPkcePair connectWithRedirect({XPkcePair? pkce, List<XScope>? scopes}) {
    final effectivePkce = pkce ?? XPkcePair.generate();
    final authorizeUri = _service.buildPkceAuthorizeUri(
      clientId: clientId,
      redirectUri: redirectUri,
      pkce: effectivePkce,
      scopes: scopes ?? defaultScopes,
    );
    _service.redirectToAuthorize(authorizeUri);
    return effectivePkce;
  }

  @override
  XAuthResult? handleRedirectCallback(
    Uri uri, {
    String? expectedState,
    String? codeVerifier,
  }) {
    final result = _service.handleRedirectCallback(
      uri,
      expectedState: expectedState,
      codeVerifier: codeVerifier,
    );
    if (result != null && result.authorizationCode != null) {
      _cachedAuthorizationCode = result.authorizationCode;
    }
    return result;
  }

  @override
  Future<void> disconnect() async {
    _cachedAuthorizationCode = null;
  }
}

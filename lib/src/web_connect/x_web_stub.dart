import 'package:x_connect/src/x_models.dart';
import 'package:x_connect/src/x_oauth_utils.dart';

/// Non-web stub for `XWeb` (Dart VM tests and backends).
class XWeb {
  /// Official X OAuth 2.0 authorization endpoint.
  static const String oauthAuthorizeEndpoint = xOauthAuthorizeEndpoint;

  /// Builds an OAuth 2.0 Authorization Code + PKCE (`S256`) URI.
  Uri buildPkceAuthorizeUri({
    required String clientId,
    required String redirectUri,
    required XPkcePair pkce,
    List<XScope> scopes = const [XScope.usersRead, XScope.tweetRead],
  }) {
    return buildXPkceAuthorizeUri(
      clientId: clientId,
      redirectUri: redirectUri,
      pkce: pkce,
      scopes: scopes,
    );
  }

  /// Throws [UnsupportedError] outside a web browser.
  Future<XAuthResult?> loginWithPopup({
    required String clientId,
    required String redirectUri,
    List<XScope> scopes = const [XScope.usersRead, XScope.tweetRead],
    XPkcePair? pkce,
    int width = 600,
    int height = 700,
    Duration timeout = const Duration(minutes: 5),
  }) async {
    throw UnsupportedError('X popup login is only supported on Web.');
  }

  /// Throws [UnsupportedError] outside a web browser.
  void redirectToAuthorize(Uri authorizeUri) {
    throw UnsupportedError('Browser navigation is only supported on Web.');
  }

  /// Parses an incoming PKCE redirect [uri].
  XAuthResult? handleRedirectCallback(
    Uri uri, {
    String? expectedState,
    String? codeVerifier,
  }) {
    return parseXRedirectCallback(
      uri,
      expectedState: expectedState,
      codeVerifier: codeVerifier,
    );
  }
}

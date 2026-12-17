import 'package:x_connect/src/x_models.dart';

/// Official X OAuth 2.0 authorization endpoint.
const String xOauthAuthorizeEndpoint = 'https://x.com/i/oauth2/authorize';

/// Builds an OAuth 2.0 Authorization Code + PKCE (`S256`) URI for X.
Uri buildXPkceAuthorizeUri({
  required String clientId,
  required String redirectUri,
  required XPkcePair pkce,
  List<XScope> scopes = const [XScope.usersRead, XScope.tweetRead],
}) {
  final parsedRedirect = Uri.parse(redirectUri);
  if (parsedRedirect.scheme != 'https' &&
      parsedRedirect.host != 'localhost' &&
      parsedRedirect.host != '127.0.0.1') {
    throw ArgumentError.value(
      redirectUri,
      'redirectUri',
      'redirectUri must use HTTPS outside localhost.',
    );
  }

  final scopeSet = <String>{
    XScope.usersRead.value,
    ...scopes.map((s) => s.value),
  };

  return Uri.parse(xOauthAuthorizeEndpoint).replace(
    queryParameters: {
      'response_type': 'code',
      'client_id': clientId,
      'redirect_uri': redirectUri,
      'scope': scopeSet.join(' '),
      'state': pkce.state,
      'code_challenge': pkce.codeChallenge,
      'code_challenge_method': 'S256',
    },
  );
}

/// Parses an incoming X OAuth 2.0 redirect [uri] (supports query and hash routes).
///
/// Calls [onClearUrl] when OAuth callback parameters were found.
/// Throws [StateError] if [expectedState] does not match the returned `state`.
XAuthResult? parseXRedirectCallback(
  Uri uri, {
  String? expectedState,
  String? codeVerifier,
  void Function()? onClearUrl,
}) {
  final params = _extractCallbackParams(uri);

  if (params.containsKey('error')) {
    onClearUrl?.call();
    return XAuthResult(
      error: params['error'],
      errorDescription: params['error_description'],
      state: params['state'],
    );
  }

  final code = params['code'];
  final returnedState = params['state'];
  if (code == null || code.isEmpty) {
    return null;
  }

  if (expectedState != null && returnedState != expectedState) {
    onClearUrl?.call();
    throw StateError('X OAuth 2.0 state mismatch.');
  }

  onClearUrl?.call();
  return XAuthResult(
    authorizationCode: code,
    state: returnedState,
    codeVerifier: codeVerifier,
  );
}

Map<String, String> _extractCallbackParams(Uri uri) {
  if (uri.queryParameters.containsKey('code') ||
      uri.queryParameters.containsKey('error')) {
    return uri.queryParameters;
  }

  final hashQueryIndex = uri.fragment.indexOf('?');
  if (hashQueryIndex != -1) {
    return Uri.splitQueryString(uri.fragment.substring(hashQueryIndex + 1));
  }

  return uri.queryParameters;
}

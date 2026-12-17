import 'dart:async';
import 'dart:math';

import 'package:web/web.dart' as web;
import 'package:x_connect/src/x_models.dart';
import 'package:x_connect/src/x_oauth_utils.dart';

const _oauthCallbackParams = <String>{
  'code',
  'state',
  'error',
  'error_description',
};

/// Browser service for X OAuth 2.0 PKCE popup and redirect flows.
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

  /// Opens a centered popup to X's OAuth 2.0 PKCE page without reloading the app.
  ///
  /// When X redirects the popup back to [redirectUri] (same origin), extracts
  /// the `code` or `error`, closes the popup, and returns an [XAuthResult],
  /// or `null` if the user closed the popup.
  Future<XAuthResult?> loginWithPopup({
    required String clientId,
    required String redirectUri,
    List<XScope> scopes = const [XScope.usersRead, XScope.tweetRead],
    XPkcePair? pkce,
    int width = 600,
    int height = 700,
    Duration timeout = const Duration(minutes: 5),
  }) async {
    final effectivePkce = pkce ?? XPkcePair.generate();
    final authorizeUri = buildPkceAuthorizeUri(
      clientId: clientId,
      redirectUri: redirectUri,
      pkce: effectivePkce,
      scopes: scopes,
    );
    final expectedOrigin = Uri.parse(redirectUri).origin;

    final left = max(0, ((web.window.screen.width - width) / 2).round());
    final top = max(0, ((web.window.screen.height - height) / 2).round());

    final features =
        'width=$width,height=$height,left=$left,top=$top,resizable=yes,scrollbars=yes,status=yes';

    final popup = web.window.open(
      authorizeUri.toString(),
      'x_oauth2_popup',
      features,
    );

    if (popup == null) {
      throw StateError(
        'Failed to open X login popup. Check if the browser blocked popups.',
      );
    }

    final completer = Completer<XAuthResult?>();

    final pollTimer = Timer.periodic(const Duration(milliseconds: 250), (
      timer,
    ) {
      if (completer.isCompleted) {
        timer.cancel();
        return;
      }

      if (popup.closed) {
        timer.cancel();
        completer.complete(null);
        return;
      }

      try {
        final currentHref = popup.location.href;
        if (currentHref.isEmpty || currentHref == 'about:blank') return;

        final callbackUri = Uri.parse(currentHref);
        if (callbackUri.origin != expectedOrigin) return;

        final parsed = parseXRedirectCallback(
          callbackUri,
          expectedState: effectivePkce.state,
          codeVerifier: effectivePkce.codeVerifier,
        );
        if (parsed != null) {
          timer.cancel();
          popup.close();
          completer.complete(parsed);
        }
      } on StateError catch (e) {
        timer.cancel();
        popup.close();
        completer.completeError(e);
      } catch (_) {
        // Cross-origin DOMException while popup is still on x.com.
      }
    });

    return completer.future.timeout(
      timeout,
      onTimeout: () {
        pollTimer.cancel();
        if (!popup.closed) {
          popup.close();
        }
        throw TimeoutException('X login popup timed out.', timeout);
      },
    );
  }

  /// Navigates the current browser tab to [authorizeUri].
  void redirectToAuthorize(Uri authorizeUri) {
    web.window.location.href = authorizeUri.toString();
  }

  /// Parses an incoming PKCE redirect [uri] and removes OAuth params from the URL.
  XAuthResult? handleRedirectCallback(
    Uri uri, {
    String? expectedState,
    String? codeVerifier,
  }) {
    return parseXRedirectCallback(
      uri,
      expectedState: expectedState,
      codeVerifier: codeVerifier,
      onClearUrl: _clearOAuthUrlParams,
    );
  }

  void _clearOAuthUrlParams() {
    try {
      final current = Uri.parse(web.window.location.href);

      final filteredQuery = Map<String, String>.from(current.queryParameters)
        ..removeWhere((key, _) => _oauthCallbackParams.contains(key));

      var fragment = current.fragment;
      final hashQueryIndex = fragment.indexOf('?');
      if (hashQueryIndex != -1) {
        final hashPath = fragment.substring(0, hashQueryIndex);
        final hashQuery = Uri.splitQueryString(
          fragment.substring(hashQueryIndex + 1),
        )..removeWhere((key, _) => _oauthCallbackParams.contains(key));
        fragment = hashQuery.isEmpty
            ? hashPath
            : '$hashPath?${Uri(queryParameters: hashQuery).query}';
      }

      final cleaned = Uri(
        path: current.path.isEmpty ? '/' : current.path,
        queryParameters: filteredQuery.isEmpty ? null : filteredQuery,
        fragment: fragment.isEmpty ? null : fragment,
      );

      web.window.history.replaceState(null, '', cleaned.toString());
    } catch (_) {}
  }
}

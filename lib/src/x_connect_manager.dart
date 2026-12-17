import 'package:x_connect/src/x_adapter.dart';
import 'package:x_connect/src/x_models.dart';

/// Manages X (Twitter) OAuth 2.0 PKCE initialization and adapter lifecycle.
class XConnectManager {
  XAdapter? _adapter;

  /// Active [XAdapter] instance.
  ///
  /// Throws a [StateError] if accessed before [initialize].
  XAdapter get adapter {
    final current = _adapter;
    if (current == null) {
      throw StateError('XConnectManager is not initialized.');
    }
    return current;
  }

  /// Whether [initialize] has completed.
  bool get isInitialized => _adapter != null;

  /// Initializes the X OAuth 2.0 PKCE adapter.
  ///
  /// * [clientId] - X App OAuth 2.0 Client ID from the X Developer Portal.
  /// * [redirectUri] - Registered callback URI in your X App settings.
  /// * [scopes] - Requested OAuth 2.0 scopes (defaults to `users.read`, `tweet.read`).
  Future<void> initialize({
    required String clientId,
    required String redirectUri,
    List<XScope> scopes = const [XScope.usersRead, XScope.tweetRead],
  }) async {
    _adapter = XAdapterWeb(
      clientId: clientId,
      redirectUri: redirectUri,
      defaultScopes: scopes,
    );

    await _adapter!.init();
  }
}

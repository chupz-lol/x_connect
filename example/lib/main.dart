import 'package:material_ui/material_ui.dart';
import 'package:x_connect/x_connect.dart';

import 'server.dart';

const String _xClientId = 'YOUR_X_OAUTH2_CLIENT_ID';
const String _redirectUri = 'http://localhost:8080/callback';

final _manager = XConnectManager();
final _server = Server(clientId: _xClientId, redirectUri: _redirectUri);

void main() {
  runApp(
    const MaterialApp(debugShowCheckedModeBanner: false, home: XAuthScreen()),
  );
}

class XAuthScreen extends StatefulWidget {
  const XAuthScreen({super.key});

  @override
  State<XAuthScreen> createState() => _XAuthScreenState();
}

class _XAuthScreenState extends State<XAuthScreen> {
  XUserProfile? _profile;
  bool _loading = false;
  String _status = 'Ready';

  @override
  void initState() {
    super.initState();
    _initX();
  }

  Future<void> _initX() async {
    await _manager.initialize(
      clientId: _xClientId,
      redirectUri: _redirectUri,
      scopes: const [XScope.usersRead, XScope.tweetRead],
    );

    // Handle redirect callback (pass saved expectedState & codeVerifier in real apps).
    try {
      final callbackResult = _manager.adapter.handleRedirectCallback(Uri.base);
      if (callbackResult == null || !mounted) return;

      if (callbackResult.hasError) {
        setState(
          () => _status =
              'OAuth error (${callbackResult.error}): '
              '${callbackResult.errorDescription ?? ''}',
        );
      } else if (callbackResult.authorizationCode != null) {
        setState(
          () => _status =
              'Authorization code received (exchange with saved codeVerifier on server).',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _status = 'Redirect error: $e');
    }
  }

  Future<void> _connect() async {
    setState(() {
      _loading = true;
      _status = 'Opening X Login...';
    });

    try {
      final result = await _manager.adapter.connect();
      if (!mounted) return;

      if (result == null) {
        setState(() => _status = 'Login cancelled.');
      } else if (result.hasError) {
        setState(
          () => _status =
              'OAuth error (${result.error}): ${result.errorDescription ?? ''}',
        );
      } else if (result.authorizationCode != null &&
          result.codeVerifier != null) {
        await _verifyOnServer(
          authorizationCode: result.authorizationCode!,
          codeVerifier: result.codeVerifier!,
        );
      }
    } catch (e) {
      if (mounted) setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyOnServer({
    required String authorizationCode,
    required String codeVerifier,
  }) async {
    final verified = await _server.exchangeCodeAndFetchUser(
      authorizationCode: authorizationCode,
      codeVerifier: codeVerifier,
    );
    if (!mounted) return;

    if (verified != null) {
      setState(() {
        _profile = verified;
        _status = 'Verified! User: @${verified.username} (ID: ${verified.id})';
      });
    } else {
      setState(
        () => _status =
            'Code received (exchange code + verifier on your backend server).',
      );
    }
  }

  Future<void> _disconnect() async {
    await _manager.adapter.disconnect();
    if (mounted) {
      setState(() {
        _profile = null;
        _loading = false;
        _status = 'Ready';
      });
    }
  }

  String? get _buttonLabel =>
      _profile != null ? '@${_profile!.username}' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_profile != null) ...[
                if (_profile!.profileImageUrl != null &&
                    _profile!.profileImageUrl!.isNotEmpty)
                  CircleAvatar(
                    radius: 36,
                    backgroundImage: NetworkImage(_profile!.profileImageUrl!),
                  ),
                const SizedBox(height: 12),
                Text(
                  'ID: ${_profile!.id}',
                  style: const TextStyle(fontSize: 14, color: Colors.black54),
                ),
                Text(
                  '@${_profile!.username}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Text(
                _status,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 16),

              // 1. Default (X black, rounded, white logo)
              XConnectButton(
                username: _buttonLabel,
                isLoading: _loading,
                onConnect: _connect,
                onDisconnect: _disconnect,
              ),

              const SizedBox(height: 20),

              // 2. Custom (light, bordered, black logo)
              XConnectButton(
                username: _buttonLabel,
                isLoading: _loading,
                onConnect: _connect,
                onDisconnect: _disconnect,
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                logoColor: XLogoColor.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                  side: const BorderSide(color: Colors.black87),
                ),
              ),

              const SizedBox(height: 20),

              // 3. Custom (dark slate, pill-shaped, white logo)
              XConnectButton(
                username: _buttonLabel,
                isLoading: _loading,
                onConnect: _connect,
                onDisconnect: _disconnect,
                backgroundColor: const Color(0xFF15202B),
                foregroundColor: Colors.white,
                logoColor: XLogoColor.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:x_connect/src/x_oauth_utils.dart';
import 'package:x_connect/x_connect.dart';

void main() {
  group('XPkcePair', () {
    test('generates valid S256 PKCE pair and state', () {
      final pkce = XPkcePair.generate();

      expect(pkce.codeVerifier, isNotEmpty);
      expect(pkce.codeChallenge, isNotEmpty);
      expect(pkce.state, isNotEmpty);
      expect(pkce.codeVerifier.contains('='), isFalse);
      expect(pkce.codeChallenge.contains('='), isFalse);
      expect(
        XPkcePair.computeS256Challenge(pkce.codeVerifier),
        equals(pkce.codeChallenge),
      );
    });
  });

  group('XUserProfile', () {
    test('parses nested X API v2 /2/users/me response and flat maps', () {
      final nested = XUserProfile.fromJson({
        'data': {
          'id': '2244994945',
          'name': 'X Developers',
          'username': 'XDevelopers',
          'profile_image_url': 'https://pbs.twimg.com/profile_images/x.jpg',
        },
      });

      expect(nested.id, '2244994945');
      expect(nested.username, 'XDevelopers');
      expect(nested.name, 'X Developers');
      expect(
        nested.profileImageUrl,
        'https://pbs.twimg.com/profile_images/x.jpg',
      );

      final roundtrip = XUserProfile.fromJson(nested.toJson());
      expect(roundtrip.id, nested.id);
      expect(roundtrip.username, nested.username);
    });
  });

  group('X OAuth 2.0 PKCE & Redirect Utils', () {
    test('builds compliant x.com OAuth 2.0 authorize URI', () {
      final pkce = XPkcePair.generate();
      final uri = buildXPkceAuthorizeUri(
        clientId: 'x_client_123',
        redirectUri: 'https://my-app.com/callback',
        pkce: pkce,
        scopes: const [XScope.usersRead, XScope.tweetRead],
      );

      expect(uri.scheme, 'https');
      expect(uri.host, 'x.com');
      expect(uri.path, '/i/oauth2/authorize');
      expect(uri.queryParameters['response_type'], 'code');
      expect(uri.queryParameters['client_id'], 'x_client_123');
      expect(uri.queryParameters['redirect_uri'], 'https://my-app.com/callback');
      expect(uri.queryParameters['scope'], 'users.read tweet.read');
      expect(uri.queryParameters['state'], pkce.state);
      expect(uri.queryParameters['code_challenge'], pkce.codeChallenge);
      expect(uri.queryParameters['code_challenge_method'], 'S256');
    });

    test('rejects non-HTTPS redirectUri outside localhost', () {
      final pkce = XPkcePair.generate();
      expect(
        () => buildXPkceAuthorizeUri(
          clientId: 'x_client_123',
          redirectUri: 'http://example.com/callback',
          pkce: pkce,
        ),
        throwsArgumentError,
      );
    });

    test('parses code, errors, hash routes, and rejects state mismatch', () {
      var clearedCount = 0;

      final ok = parseXRedirectCallback(
        Uri.parse('https://my-app.com/callback?code=code_1&state=s1'),
        expectedState: 's1',
        codeVerifier: 'verifier_1',
        onClearUrl: () => clearedCount++,
      );
      expect(ok?.authorizationCode, 'code_1');
      expect(ok?.state, 's1');
      expect(ok?.codeVerifier, 'verifier_1');
      expect(ok?.hasError, isFalse);
      expect(clearedCount, 1);

      final err = parseXRedirectCallback(
        Uri.parse(
          'https://my-app.com/#/callback?error=access_denied&error_description=User+denied',
        ),
        onClearUrl: () => clearedCount++,
      );
      expect(err?.hasError, isTrue);
      expect(err?.error, 'access_denied');
      expect(err?.errorDescription, 'User denied');
      expect(clearedCount, 2);

      expect(
        () => parseXRedirectCallback(
          Uri.parse('https://my-app.com/callback?code=code_1&state=wrong'),
          expectedState: 'expected',
        ),
        throwsStateError,
      );

      expect(
        parseXRedirectCallback(Uri.parse('https://my-app.com/')),
        isNull,
      );
    });
  });

  group('XConnectButton', () {
    testWidgets('displays label, connected username, and loading states', (
      tester,
    ) async {
      var connectTapped = false;
      var disconnectTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: XConnectButton(
              onConnect: () => connectTapped = true,
              onDisconnect: () => disconnectTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Sign in with X'), findsOneWidget);
      await tester.tap(find.byType(ElevatedButton));
      expect(connectTapped, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: XConnectButton(
              username: '@XDevelopers',
              onConnect: () {},
              onDisconnect: () => disconnectTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('@XDevelopers'), findsOneWidget);
      await tester.tap(find.byType(ElevatedButton));
      expect(disconnectTapped, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: XConnectButton(
              isLoading: true,
              backgroundColor: Colors.white,
              onConnect: () {},
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}

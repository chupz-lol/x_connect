// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:x_connect/x_connect.dart';

/// Reference backend client for X OAuth 2.0 PKCE token exchange & `/2/users/me`.
///
/// Run this on your real server (not in the browser, where X API endpoints are
/// subject to CORS and client secrets cannot be stored safely).
class Server {
  static const String _tokenEndpoint = 'https://api.x.com/2/oauth2/token';
  static const String _usersMeEndpoint =
      'https://api.x.com/2/users/me?user.fields=profile_image_url';

  final String clientId;
  final String? clientSecret;
  final String redirectUri;

  Server({
    required this.clientId,
    required this.redirectUri,
    this.clientSecret,
  });

  /// Exchanges `authorizationCode` + `codeVerifier` for an access token and
  /// fetches the authenticated user's profile from `/2/users/me`.
  Future<XUserProfile?> exchangeCodeAndFetchUser({
    required String authorizationCode,
    required String codeVerifier,
  }) async {
    try {
      final headers = <String, String>{
        'Content-Type': 'application/x-www-form-urlencoded',
      };
      final body = <String, String>{
        'grant_type': 'authorization_code',
        'code': authorizationCode,
        'redirect_uri': redirectUri,
        'code_verifier': codeVerifier,
      };

      // Confidential clients use HTTP Basic Auth; public clients pass client_id.
      if (clientSecret != null && clientSecret!.isNotEmpty) {
        final creds = base64Encode(utf8.encode('$clientId:$clientSecret'));
        headers['Authorization'] = 'Basic $creds';
      } else {
        body['client_id'] = clientId;
      }

      final tokenResponse = await http.post(
        Uri.parse(_tokenEndpoint),
        headers: headers,
        body: body,
      );

      if (tokenResponse.statusCode != 200) {
        print('Token exchange failed: ${tokenResponse.body}');
        return null;
      }

      final tokenData = jsonDecode(tokenResponse.body) as Map<String, dynamic>;
      final accessToken = tokenData['access_token'] as String?;
      if (accessToken == null || accessToken.isEmpty) return null;

      final userResponse = await http.get(
        Uri.parse(_usersMeEndpoint),
        headers: {'Authorization': 'Bearer $accessToken'},
      );

      if (userResponse.statusCode != 200) {
        print('Failed to fetch /2/users/me: ${userResponse.body}');
        return null;
      }

      final userJson = jsonDecode(userResponse.body) as Map<String, dynamic>;
      return XUserProfile.fromJson(userJson);
    } catch (e) {
      print('Server exchange error: $e');
      return null;
    }
  }
}

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// OAuth 2.0 scopes supported by the X (Twitter) API v2.
enum XScope {
  /// Read user profile info (`/2/users/me`: `id`, `name`, `username`).
  usersRead('users.read'),

  /// Read posts (commonly required alongside `users.read` for `/2/users/me`).
  tweetRead('tweet.read'),

  /// Issue a `refresh_token` for long-lived sessions (`offline.access`).
  offlineAccess('offline.access'),

  /// Create and delete posts on behalf of the user.
  tweetWrite('tweet.write'),

  /// Read followers and following lists.
  followsRead('follows.read'),

  /// Follow and unfollow accounts on behalf of the user.
  followsWrite('follows.write');

  /// Raw OAuth 2.0 scope string.
  final String value;

  const XScope(this.value);
}

/// Public X (Twitter) user profile returned by `https://api.x.com/2/users/me`.
class XUserProfile {
  /// Unique numeric X user identifier.
  final String id;

  /// X handle without the `@` prefix.
  final String username;

  /// Display name on X.
  final String name;

  /// Optional profile image URL (`profile_image_url`).
  final String? profileImageUrl;

  /// Creates an [XUserProfile].
  const XUserProfile({
    required this.id,
    required this.username,
    required this.name,
    this.profileImageUrl,
  });

  /// Parses an [XUserProfile] from `{ "data": { ... } }` or a flat JSON map.
  factory XUserProfile.fromJson(Map<String, dynamic> json) {
    final map = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    return XUserProfile(
      id: (map['id'] ?? '').toString(),
      username: (map['username'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      profileImageUrl: map['profile_image_url'] as String?,
    );
  }

  /// Converts the profile to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'name': name,
      if (profileImageUrl != null) 'profile_image_url': profileImageUrl,
    };
  }
}

/// Result returned by an X OAuth 2.0 PKCE authentication attempt.
class XAuthResult {
  /// Single-use authorization `code` to exchange on your backend server.
  final String? authorizationCode;

  /// Returned `state` parameter for CSRF verification.
  final String? state;

  /// Plaintext PKCE `code_verifier` paired with this request.
  final String? codeVerifier;

  /// OAuth 2.0 error code (e.g. `access_denied`), if authorization failed.
  final String? error;

  /// Optional human-readable error description returned by X.
  final String? errorDescription;

  /// Whether this result represents an OAuth error.
  bool get hasError => error != null && error!.isNotEmpty;

  /// Creates an [XAuthResult].
  const XAuthResult({
    this.authorizationCode,
    this.state,
    this.codeVerifier,
    this.error,
    this.errorDescription,
  });
}

/// Cryptographic PKCE (`S256`) and `state` generator (RFC 7636).
class XPkcePair {
  /// Random `code_verifier`.
  final String codeVerifier;

  /// Base64URL-encoded SHA-256 hash of [codeVerifier].
  final String codeChallenge;

  /// Random `state` parameter for CSRF protection.
  final String state;

  /// Creates an [XPkcePair].
  const XPkcePair({
    required this.codeVerifier,
    required this.codeChallenge,
    required this.state,
  });

  /// Generates a fresh cryptographically secure [XPkcePair].
  factory XPkcePair.generate() {
    final verifier = generateRandomUrlSafeString(32);
    return XPkcePair(
      codeVerifier: verifier,
      codeChallenge: computeS256Challenge(verifier),
      state: generateRandomUrlSafeString(24),
    );
  }

  /// Generates a cryptographically secure URL-safe Base64 string without padding.
  static String generateRandomUrlSafeString([int byteLength = 32]) {
    final random = Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  /// Computes the `S256` PKCE `code_challenge` from [codeVerifier].
  static String computeS256Challenge(String codeVerifier) {
    final digest = sha256.convert(utf8.encode(codeVerifier));
    return base64UrlEncode(digest.bytes).replaceAll('=', '');
  }
}

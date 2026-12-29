import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class Pkce {
  Pkce._(this.verifier)
      : challenge = _encode(sha256.convert(ascii.encode(verifier)).bytes);

  factory Pkce.generate([Random? random]) {
    final source = random ?? Random.secure();
    return Pkce._(_encode(List.generate(32, (_) => source.nextInt(256))));
  }

  factory Pkce.fromVerifier(String verifier) => Pkce._(verifier);

  final String verifier;
  final String challenge;

  static String _encode(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');
}

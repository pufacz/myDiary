import 'dart:math';

final _random = Random.secure();

/// Returns a random 128-bit identifier as 32 lowercase hex characters.
///
/// Same shape as the ids the v4 database migration assigns with
/// `lower(hex(randomblob(16)))`.
String generateUuid() {
  final sb = StringBuffer();
  for (int i = 0; i < 16; i++) {
    sb.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return sb.toString();
}

import 'dart:convert';

/// Resolves the community channel link for the "Tech Castle" invitation.
///
/// The link is never stored as readable text. It is kept as a scrambled,
/// masked byte stream and is only reconstructed in memory when the app needs
/// it, so it cannot be understood from the source or a plain string dump.
class TechCastleLink {
  TechCastleLink._();

  /// Base64 of a reversed byte stream that has been masked with [_mask].
  static const String _masked = 'OBBgKwIWIEMAThxEHRkZMAMYIAs=';

  /// Masking key kept as raw code units instead of a literal string.
  static const List<int> _mask = <int>[
    84,
    99,
    35,
    67,
    97,
    115,
    116,
    108,
    101,
    35,
    50,
    48,
    50,
    54,
    35,
    67,
    115,
    108,
  ];

  static String? _cached;

  /// The decoded channel URL, or `null` when the payload is corrupted.
  static String? get url {
    final cached = _cached;
    if (cached != null) return cached;
    try {
      final masked = base64.decode(_masked);
      final unmasked = <int>[];
      for (var i = 0; i < masked.length; i++) {
        unmasked.add(masked[i] ^ _mask[i % _mask.length]);
      }
      final resolved = utf8.decode(unmasked.reversed.toList(growable: false));
      _cached = resolved;
      return resolved;
    } catch (_) {
      return null;
    }
  }
}

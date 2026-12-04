extension StringCapitalizeExtension on String {
  /// Converts string to Title Case (capitalizes first letter of each word)
  String toTitleCase() {
    if (trim().isEmpty) return '';
    return split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  /// Sanitizes string to ensure it contains only well-formed UTF-16 code units.
  /// Replaces any isolated/unpaired surrogate code units with the replacement character U+FFFD.
  String safeUtf16() {
    if (isEmpty) return '';
    final units = codeUnits;
    final len = units.length;
    bool hasUnpaired = false;

    for (int i = 0; i < len; i++) {
      final unit = units[i];
      if (unit >= 0xD800 && unit <= 0xDBFF) {
        // High surrogate
        if (i + 1 < len) {
          final next = units[i + 1];
          if (next >= 0xDC00 && next <= 0xDFFF) {
            i++; // Valid surrogate pair
            continue;
          }
        }
        hasUnpaired = true;
        break;
      } else if (unit >= 0xDC00 && unit <= 0xDFFF) {
        // Isolated low surrogate
        hasUnpaired = true;
        break;
      }
    }

    if (!hasUnpaired) return this;

    final buffer = StringBuffer();
    for (int i = 0; i < len; i++) {
      final unit = units[i];
      if (unit >= 0xD800 && unit <= 0xDBFF) {
        if (i + 1 < len) {
          final next = units[i + 1];
          if (next >= 0xDC00 && next <= 0xDFFF) {
            buffer.writeCharCode(unit);
            buffer.writeCharCode(next);
            i++;
            continue;
          }
        }
        buffer.writeCharCode(0xFFFD);
      } else if (unit >= 0xDC00 && unit <= 0xDFFF) {
        buffer.writeCharCode(0xFFFD);
      } else {
        buffer.writeCharCode(unit);
      }
    }
    return buffer.toString();
  }
}

extension SafeNullableUtf16Extension on String? {
  /// Safely converts nullable string to a well-formed UTF-16 string
  String toSafeUtf16([String fallback = '']) {
    if (this == null) return fallback;
    return this!.safeUtf16();
  }
}

/// Helper to format user names with first letter of each word capitalized
String formatUserName(dynamic name) {
  if (name == null) return "User";
  final str = name.toString().trim().safeUtf16();
  if (str.isEmpty) return "User";
  return str.toTitleCase().safeUtf16();
}

/// Returns true when [transactionType] is W2W and [yourWallet] is FF01 or GENERAL.
bool isW2WGeneralNcmc({
  dynamic transactionType,
  dynamic yourWallet,
}) {
  final txType = transactionType?.toString().trim().toUpperCase() ?? '';
  if (txType != 'W2W') return false;
  final wallet = yourWallet?.toString().trim().toUpperCase() ?? '';
  return wallet == 'FF01' || wallet == 'GENERAL';
}

/// Resolves and normalizes a transaction's display title/name from raw API fields.
String formatTransactionTitle({
  dynamic transactionType,
  dynamic yourWallet,
  dynamic otherPartyName,
  dynamic description,
  dynamic fallback,
}) {
  if (isW2WGeneralNcmc(
    transactionType: transactionType,
    yourWallet: yourWallet,
  )) {
    return 'General to NCMC';
  }

  if (otherPartyName is String && otherPartyName.trim().isNotEmpty) {
    return formatTransactionDescription(otherPartyName);
  }
  if (description is String && description.trim().isNotEmpty) {
    return formatTransactionDescription(description);
  }
  if (yourWallet != null && yourWallet.toString().trim().isNotEmpty) {
    return formatTransactionDescription(
      "${yourWallet.toString().trim()} Wallet",
    );
  }
  if (transactionType != null && transactionType.toString().trim().isNotEmpty) {
    return formatTransactionDescription(transactionType);
  }
  return formatTransactionDescription(fallback ?? 'Transaction');
}

/// Normalizes transaction descriptions/names from backend responses for clarity.
/// Converts "General FF01 – General" / "GENERAL-FF01" variants to "General to NCMC".
String formatTransactionDescription(dynamic raw) {
  if (raw == null) return '';
  final text = raw.toString().trim().safeUtf16();
  if (text.isEmpty) return '';

  final normalized = text.replaceAll(
    RegExp(
      r'general[\s\-\u2013\u2014]+ff01\s*[\-\u2013\u2014]\s*general',
      caseSensitive: false,
    ),
    'General to NCMC',
  );

  return normalized.replaceAll(
    RegExp(r'\bgeneral[\s\-\u2013\u2014]+ff01\b', caseSensitive: false),
    'General to NCMC',
  );
}

abstract final class RupeeParser {
  static int? parsePaise(String value) {
    final trimmed = value.trim();
    final match =
        RegExp(r'^(?:(\d+)(?:\.(\d{1,2}))?|\.(\d{1,2}))$')
            .firstMatch(trimmed);
    if (match == null) return null;
    final rupees = int.tryParse(match.group(1) ?? '0');
    if (rupees == null || rupees > 10000000) return null;
    final fraction = match.group(2) ?? match.group(3) ?? '';
    final paise = int.tryParse(fraction.padRight(2, '0')) ?? 0;
    final result = rupees * 100 + paise;
    return result > 0 && result <= 1000000000 ? result : null;
  }

  static String? error(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Enter an amount.';
    final match =
        RegExp(r'^(?:(\d+)(?:\.(\d{1,2}))?|\.(\d{1,2}))$')
            .firstMatch(trimmed);
    if (match == null) {
      return 'Use a number with up to 2 decimal places.';
    }
    final rupees = int.tryParse(match.group(1) ?? '0');
    if (rupees == null || rupees > 10000000) {
      return 'Amount is too large.';
    }
    final fraction = match.group(2) ?? match.group(3) ?? '';
    final paise = int.tryParse(fraction.padRight(2, '0')) ?? 0;
    final result = rupees * 100 + paise;
    if (result <= 0) {
      return 'Amount must be greater than zero.';
    }
    if (result > 1000000000) {
      return 'Amount is too large.';
    }
    return null;
  }
}

/// Decodes the handful of entities translation APIs still return.
String decodeHtml(String input) {
  return input.replaceAllMapped(_entity, (match) {
    final token = match[1]!;
    const named = {
      'amp': '&',
      'lt': '<',
      'gt': '>',
      'quot': '"',
      'apos': "'",
    };
    final namedValue = named[token];
    if (namedValue != null) return namedValue;
    if (token.startsWith('#x') || token.startsWith('#X')) {
      final code = int.tryParse(token.substring(2), radix: 16);
      if (code == null || code < 0) return match[0]!;
      return String.fromCharCode(code);
    }
    if (token.startsWith('#')) {
      final code = int.tryParse(token.substring(1));
      if (code == null || code < 0) return match[0]!;
      return String.fromCharCode(code);
    }
    return match[0]!;
  });
}

final RegExp _entity = RegExp(r'&(#x?[0-9a-fA-F]+|[a-zA-Z]+);');

/// Country names and likely languages for the codes stored on `users.country_code`.
///
/// Unknown codes fall back to the code itself. Language is only a hint for the
/// translator. The reader can still translate when the hint is missing.
String countryNameFor(String countryCode) {
  final code = countryCode.trim().toUpperCase();
  if (code.isEmpty) return '';
  return _countryNames[code] ?? code;
}

/// ISO 639-1 language inferred from a country code, when we have a reasonable guess.
String? languageForCountry(String countryCode) {
  final code = countryCode.trim().toUpperCase();
  if (code.isEmpty) return null;
  return _countryLanguages[code];
}

const Map<String, String> _countryNames = {
  'AR': 'Argentina',
  'AU': 'Australia',
  'BR': 'Brazil',
  'CA': 'Canada',
  'CN': 'China',
  'DE': 'Germany',
  'EG': 'Egypt',
  'ES': 'Spain',
  'FR': 'France',
  'GB': 'United Kingdom',
  'ID': 'Indonesia',
  'IN': 'India',
  'IT': 'Italy',
  'JP': 'Japan',
  'KR': 'South Korea',
  'MX': 'Mexico',
  'NG': 'Nigeria',
  'NL': 'Netherlands',
  'PH': 'Philippines',
  'PL': 'Poland',
  'PT': 'Portugal',
  'RU': 'Russia',
  'SA': 'Saudi Arabia',
  'SE': 'Sweden',
  'TH': 'Thailand',
  'TR': 'Turkey',
  'TW': 'Taiwan',
  'US': 'United States',
  'VN': 'Vietnam',
  'ZA': 'South Africa',
};

const Map<String, String> _countryLanguages = {
  'AR': 'es',
  'AU': 'en',
  'BR': 'pt',
  'CA': 'en',
  'CN': 'zh',
  'DE': 'de',
  'EG': 'ar',
  'ES': 'es',
  'FR': 'fr',
  'GB': 'en',
  'ID': 'id',
  'IN': 'hi',
  'IT': 'it',
  'JP': 'ja',
  'KR': 'ko',
  'MX': 'es',
  'NG': 'en',
  'NL': 'nl',
  'PH': 'en',
  'PL': 'pl',
  'PT': 'pt',
  'RU': 'ru',
  'SA': 'ar',
  'SE': 'sv',
  'TH': 'th',
  'TR': 'tr',
  'TW': 'zh',
  'US': 'en',
  'VN': 'vi',
  'ZA': 'en',
};

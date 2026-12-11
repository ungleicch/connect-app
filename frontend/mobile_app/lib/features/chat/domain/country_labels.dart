/// Country names and likely languages for the codes stored on `users.country_code`.
///
/// Unknown codes fall back to the code itself. Language is only a hint for the
/// translator. The reader can still translate when the hint is missing.
String countryNameFor(String countryCode) {
  final code = countryCode.trim().toUpperCase();
  if (code.isEmpty) return '';
  return _countryNames[code] ?? code;
}

/// Codes with a known name, sorted by country name. Used by the onboarding picker.
List<String> knownCountryCodes() {
  final codes = _countryNames.keys.toList();
  codes.sort((a, b) => _countryNames[a]!.compareTo(_countryNames[b]!));
  return codes;
}

/// ISO 639-1 language inferred from a country code, when we have a reasonable guess.
String? languageForCountry(String countryCode) {
  final code = countryCode.trim().toUpperCase();
  if (code.isEmpty) return null;
  return _countryLanguages[code];
}

const Map<String, String> _countryNames = {
  'AE': 'United Arab Emirates',
  'AR': 'Argentina',
  'AT': 'Austria',
  'AU': 'Australia',
  'BD': 'Bangladesh',
  'BE': 'Belgium',
  'BO': 'Bolivia',
  'BR': 'Brazil',
  'CA': 'Canada',
  'CH': 'Switzerland',
  'CL': 'Chile',
  'CN': 'China',
  'CO': 'Colombia',
  'CR': 'Costa Rica',
  'CU': 'Cuba',
  'CZ': 'Czech Republic',
  'DE': 'Germany',
  'DK': 'Denmark',
  'DO': 'Dominican Republic',
  'DZ': 'Algeria',
  'EC': 'Ecuador',
  'EG': 'Egypt',
  'ES': 'Spain',
  'ET': 'Ethiopia',
  'FI': 'Finland',
  'FR': 'France',
  'GB': 'United Kingdom',
  'GH': 'Ghana',
  'GR': 'Greece',
  'GT': 'Guatemala',
  'HK': 'Hong Kong',
  'HN': 'Honduras',
  'HU': 'Hungary',
  'ID': 'Indonesia',
  'IE': 'Ireland',
  'IL': 'Israel',
  'IN': 'India',
  'IQ': 'Iraq',
  'IR': 'Iran',
  'IS': 'Iceland',
  'IT': 'Italy',
  'JM': 'Jamaica',
  'JO': 'Jordan',
  'JP': 'Japan',
  'KE': 'Kenya',
  'KR': 'South Korea',
  'KZ': 'Kazakhstan',
  'LB': 'Lebanon',
  'LK': 'Sri Lanka',
  'MA': 'Morocco',
  'MX': 'Mexico',
  'MY': 'Malaysia',
  'NE': 'Niger',
  'NG': 'Nigeria',
  'NI': 'Nicaragua',
  'NL': 'Netherlands',
  'NO': 'Norway',
  'NP': 'Nepal',
  'NZ': 'New Zealand',
  'PA': 'Panama',
  'PE': 'Peru',
  'PH': 'Philippines',
  'PK': 'Pakistan',
  'PL': 'Poland',
  'PR': 'Puerto Rico',
  'PT': 'Portugal',
  'PY': 'Paraguay',
  'RO': 'Romania',
  'RS': 'Serbia',
  'RU': 'Russia',
  'SA': 'Saudi Arabia',
  'SE': 'Sweden',
  'SG': 'Singapore',
  'SK': 'Slovakia',
  'SV': 'El Salvador',
  'TH': 'Thailand',
  'TN': 'Tunisia',
  'TR': 'Turkey',
  'TW': 'Taiwan',
  'TZ': 'Tanzania',
  'UA': 'Ukraine',
  'UG': 'Uganda',
  'US': 'United States',
  'UY': 'Uruguay',
  'VE': 'Venezuela',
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

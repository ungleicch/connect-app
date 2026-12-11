import 'dart:convert';

import 'package:http/http.dart' as http;

/// What we learned about the user's connection (491A-36, UC19).
class GeoIpResult {
  const GeoIpResult({required this.countryCode, this.isProxy});

  /// Two-letter code such as `US`, or null when the country is unknown.
  final String? countryCode;

  /// True when the IP looks like a VPN or proxy, false when it looks normal,
  /// and null when the check could not run.
  final bool? isProxy;

  bool get vpnDetected => isProxy == true;
}

/// Finds the user's country from their public IP and checks for a VPN.
abstract class GeoIpService {
  Future<GeoIpResult> lookup();
}

/// Free services, no API keys:
/// - country.is gives the public IP and its country.
/// - proxycheck.io says whether that IP is a VPN or proxy (100 checks a day
///   without a key, which is plenty for development and demos).
class HttpGeoIpService implements GeoIpService {
  HttpGeoIpService({
    http.Client? client,
    this.timeout = const Duration(seconds: 6),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  @override
  Future<GeoIpResult> lookup() async {
    String? ip;
    String? country;

    // 1. Public IP and country. {"ip": "1.2.3.4", "country": "US"}
    try {
      final response = await _client
          .get(Uri.parse('https://api.country.is/'))
          .timeout(timeout);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body is Map) {
          ip = body['ip']?.toString();
          country = _cleanCode(body['country']?.toString());
        }
      }
    } on Object {
      // Try the backup below.
    }

    if (country == null) {
      try {
        final response = await _client
            .get(Uri.parse('https://ipapi.co/country/'))
            .timeout(timeout);
        if (response.statusCode == 200) country = _cleanCode(response.body);
      } on Object {
        // Country stays unknown. The user picks it from the list.
      }
    }

    // 2. VPN or proxy check, only when we know the IP.
    bool? isProxy;
    if (ip != null && ip.isNotEmpty) {
      try {
        final uri = Uri.parse('https://proxycheck.io/v2/$ip?vpn=1&asn=1');
        final response = await _client.get(uri).timeout(timeout);
        if (response.statusCode == 200) {
          final body = jsonDecode(response.body);
          final entry = body is Map ? body[ip] : null;
          if (entry is Map) {
            final proxy = entry['proxy']?.toString().toLowerCase();
            if (proxy == 'yes') isProxy = true;
            if (proxy == 'no') isProxy = false;
            country ??= _cleanCode(entry['isocode']?.toString());
          }
        }
      } on Object {
        // Unknown. We do not block sign up when the check itself fails.
      }
    }

    return GeoIpResult(countryCode: country, isProxy: isProxy);
  }

  static String? _cleanCode(String? raw) {
    final code = raw?.trim().toUpperCase() ?? '';
    return RegExp(r'^[A-Z]{2}$').hasMatch(code) ? code : null;
  }
}

/// Fixed answers for tests and offline demos. Each call returns the next
/// result in [results], then repeats the last one.
class FixedGeoIpService implements GeoIpService {
  FixedGeoIpService(this.results) : assert(results.isNotEmpty);

  FixedGeoIpService.single(String? countryCode, {bool? isProxy = false})
    : results = [GeoIpResult(countryCode: countryCode, isProxy: isProxy)];

  final List<GeoIpResult> results;
  var _calls = 0;

  @override
  Future<GeoIpResult> lookup() async {
    final index = _calls < results.length ? _calls : results.length - 1;
    _calls++;
    return results[index];
  }
}

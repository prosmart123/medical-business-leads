import 'package:country_picker/country_picker.dart';

class CardDetails {
  const CardDetails({
    this.name = '',
    this.organization = '',
    this.designation = '',
    this.mobile = '',
    this.email = '',
    this.country,
  });

  final String name;
  final String organization;
  final String designation;
  final String mobile;
  final String email;
  final Country? country;

  bool get isEmpty =>
      [
        name,
        organization,
        designation,
        mobile,
        email,
      ].every((v) => v.isEmpty) &&
      country == null;

  factory CardDetails.parse(String text) {
    final lines = text
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    String labeled(String labels) {
      final pattern = RegExp(
        '^(?:$labels)\\s*[:|–-]\\s*(.+)\$',
        caseSensitive: false,
      );
      for (final line in lines) {
        final match = pattern.firstMatch(line);
        if (match != null) return match.group(1)!.trim();
      }
      return '';
    }

    final email =
        RegExp(
          r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}',
          caseSensitive: false,
        ).firstMatch(text)?.group(0) ??
        '';
    final phonePattern = RegExp(r'(?:\+|00)\d[\d ().-]{6,23}\d');
    final phoneLines = [
      ...lines.where(
        (line) => RegExp(
          r'\b(?:mobile|mob|cell|whatsapp)\b',
          caseSensitive: false,
        ).hasMatch(line),
      ),
      ...lines.where(
        (line) => !RegExp(r'\bfax\b', caseSensitive: false).hasMatch(line),
      ),
    ];
    var mobile = '';
    for (final line in phoneLines) {
      final raw = phonePattern.firstMatch(line)?.group(0);
      if (raw == null) continue;
      final number = raw
          .replaceAll(RegExp(r'[^\d+]'), '')
          .replaceFirst(RegExp(r'^00'), '+');
      if (RegExp(r'^\+[1-9]\d{6,14}$').hasMatch(number)) {
        mobile = number;
        break;
      }
    }
    final countries = CountryService().getAll();
    final explicitCountry = labeled('country');
    Country? country;
    for (final candidate in countries) {
      if (candidate.name.toLowerCase() == explicitCountry.toLowerCase() ||
          candidate.countryCode.toLowerCase() ==
              explicitCountry.toLowerCase()) {
        country = candidate;
        break;
      }
    }
    if (country == null) {
      final matches = countries
          .where(
            (candidate) => lines.any(
              (line) =>
                  line.toLowerCase() == candidate.name.toLowerCase() ||
                  line.toLowerCase().endsWith(
                    ', ${candidate.name.toLowerCase()}',
                  ),
            ),
          )
          .toList();
      if (matches.length == 1) country = matches.single;
    }
    if (country == null && mobile.isNotEmpty) {
      final matches =
          countries
              .where(
                (candidate) => mobile.startsWith('+${candidate.phoneCode}'),
              )
              .toList()
            ..sort((a, b) => b.phoneCode.length.compareTo(a.phoneCode.length));
      if (matches.isNotEmpty &&
          (matches.length == 1 ||
              matches[0].phoneCode.length > matches[1].phoneCode.length)) {
        country = matches.first;
      }
    }

    final rolePattern = RegExp(
      r'\b(?:CEO|CFO|COO|CTO|MD|director|manager|consultant|cardiologist|surgeon|doctor|physician|founder|president|engineer|executive|specialist|professor|head of|sales representative)\b',
      caseSensitive: false,
    );
    final companyPattern = RegExp(
      r'\b(?:hospital|clinic|medical center|company|limited|ltd|pvt|llc|inc|corporation|distributors|supplies|industries|technologies|group)\b',
      caseSensitive: false,
    );
    bool plain(String line) => !RegExp(
      r'[\d@:/|<>]|www\.|\b(?:email|phone|fax|address|website|tel|mobile)\b',
      caseSensitive: false,
    ).hasMatch(line);
    bool person(String line) =>
        plain(line) &&
        !companyPattern.hasMatch(line) &&
        !rolePattern.hasMatch(line) &&
        RegExp(
          r"^(?:Dr\.?\s+|Mr\.?\s+|Mrs\.?\s+|Ms\.?\s+)?[\p{L}][\p{L}.'’-]+(?:\s+[\p{L}][\p{L}.'’-]+){1,4}$",
          unicode: true,
          caseSensitive: false,
        ).hasMatch(line);
    var designation = labeled('designation|title|position|job title');
    final roleIndex = lines.indexWhere(
      (line) =>
          plain(line) &&
          rolePattern.hasMatch(line) &&
          !companyPattern.hasMatch(line),
    );
    if (designation.isEmpty && roleIndex >= 0) designation = lines[roleIndex];
    var name = labeled('visitor name|full name|name');
    if (name.isEmpty && roleIndex > 0 && person(lines[roleIndex - 1])) {
      name = lines[roleIndex - 1];
    }
    if (name.isEmpty) {
      final doctors = lines.where(
        (line) =>
            RegExp(
              r'^(?:Dr|Mr|Mrs|Ms)\.?\s',
              caseSensitive: false,
            ).hasMatch(line) &&
            person(line),
      );
      if (doctors.length == 1) name = doctors.single;
    }
    var organization = labeled(
      'organization|organisation|company|hospital|employer',
    );
    if (organization.isEmpty) {
      final companies = lines
          .where(
            (line) =>
                plain(line) &&
                companyPattern.hasMatch(line) &&
                line != name &&
                line != designation,
          )
          .toList();
      if (companies.length == 1) organization = companies.single;
    }
    if (organization.isEmpty && name.isNotEmpty) {
      final logos = lines
          .take(3)
          .where(
            (line) =>
                line != name &&
                line != designation &&
                plain(line) &&
                RegExp(r'^[A-Z][A-Z &-]{3,35}$').hasMatch(line),
          )
          .toList();
      if (logos.length == 1) organization = logos.single;
    }
    return CardDetails(
      name: name,
      organization: organization,
      designation: designation,
      mobile: mobile,
      email: email,
      country: country,
    );
  }
}

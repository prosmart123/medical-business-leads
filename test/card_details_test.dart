import 'package:flutter_test/flutter_test.dart';
import 'package:medical_business_leads/features/visitors/data/ocr/card_details.dart';

void main() {
  test(
    'Recognizes name, organization, title, email and international phone',
    () {
      final details = CardDetails.parse('''
PROSMART
Atul Anand
CEO
Mobile: +91 98765 43210
atul@example.com
''');
      expect(details.name, 'Atul Anand');
      expect(details.organization, 'PROSMART');
      expect(details.designation, 'CEO');
      expect(details.mobile, '+919876543210');
      expect(details.email, 'atul@example.com');
      expect(details.country?.countryCode, 'IN');
    },
  );

  test('Recognizes labels and does not guess ambiguous country codes', () {
    final details = CardDetails.parse('''
Name: Alex Smith
Company: Example Health
Title: Operations Manager
Mobile: +1 212 555 1234
''');
    expect(details.name, 'Alex Smith');
    expect(details.organization, 'Example Health');
    expect(details.designation, 'Operations Manager');
    expect(details.country, isNull);
  });

  test('Unrecognizable card leaves details blank', () {
    expect(CardDetails.parse('1234 !!!').isEmpty, isTrue);
  });
}

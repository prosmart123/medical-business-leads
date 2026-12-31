import 'package:flutter_test/flutter_test.dart';
import 'package:medical_business_leads/features/visitors/domain/duplicate_visitors.dart';
import 'package:medical_business_leads/features/visitors/domain/entities/visitor.dart';

Visitor visitor(
  String id, {
  String mobile = '',
  String email = '',
  String name = 'Alex Smith',
  String organization = 'Hospital',
}) => Visitor(
  id: id,
  name: name,
  organization: organization,
  designation: '',
  mobile: mobile,
  email: email,
  countryCode: 'IN',
  createdAt: DateTime.utc(2026),
  card: null,
);

void main() {
  test(
    'Matches normalized contact information and excludes the same record',
    () {
      final input = visitor(
        'a',
        mobile: '+91 98765 43210',
        email: 'A@EXAMPLE.COM',
      );
      final matches = duplicateVisitors(input, [
        input,
        visitor('b', mobile: '+919876543210', name: 'Other'),
        visitor('c', email: 'a@example.com', name: 'Other'),
        visitor('d', name: ' Alex  Smith ', organization: 'hospital'),
        visitor('e', name: 'Different'),
      ]);
      expect(matches.map((v) => v.id), ['b', 'c', 'd']);
    },
  );
}

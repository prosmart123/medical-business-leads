import '../domain/entities/visitor.dart';

List<Visitor> demoVisitors() {
  const entries = [
    (
      'Dr. Rajesh Kumar',
      'City Care Hospital',
      'Consultant Cardiologist',
      '+91 98765 43210',
      'rajesh.kumar@example.com',
      'IN',
    ),
    (
      'Dr. Anjali Sharma',
      'Life Wellness Clinic',
      'Medical Director',
      '+91 98200 12345',
      'anjali.sharma@example.com',
      'IN',
    ),
    (
      'Mr. Vikram Patel',
      'Health Plus Distributors',
      'Business Development Lead',
      '+44 7700 900123',
      'vikram.patel@example.com',
      'GB',
    ),
    (
      'Dr. Sneha Mehta',
      'Sunrise Hospital',
      'Consultant Physician',
      '+91 99887 76655',
      'sneha.mehta@example.com',
      'IN',
    ),
    (
      'Mr. Deepak Singh',
      'Medico Supplies',
      'Procurement Manager',
      '+1 202 555 0134',
      'deepak.singh@example.com',
      'US',
    ),
  ];
  final now = DateTime.now();
  const images = ['rajesh', 'anjali', 'vikram', 'sneha', 'deepak'];
  return [
    for (final (index, entry) in entries.indexed)
      Visitor(
        id: 'sample-${index + 1}',
        name: entry.$1,
        organization: entry.$2,
        designation: entry.$3,
        mobile: entry.$4,
        email: entry.$5,
        countryCode: entry.$6,
        createdAt: now.subtract(Duration(hours: index * 8 + 1)),
        card: VisitingCard.asset('assets/cards/${images[index]}.png'),
      ),
  ];
}

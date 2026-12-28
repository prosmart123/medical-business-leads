import '../../visitors/domain/entities/visitor.dart';

String visitorCsv(List<Visitor> visitors) {
  String cell(String value) {
    // Prevent formula execution when contact details are opened in a spreadsheet.
    final safe = RegExp(r'^[\s\u0000-\u001f]*[=+\-@]').hasMatch(value)
        ? "'$value"
        : value;
    return '"${safe.replaceAll('"', '""')}"';
  }

  final rows = [
    [
      'Visitor name',
      'Organization',
      'Designation',
      'Mobile',
      'Email',
      'Country code',
      'Registered at (UTC)',
      'Priority',
      'Follow-up',
    ],
    for (final visitor in visitors)
      [
        visitor.name,
        visitor.organization,
        visitor.designation,
        visitor.mobile,
        visitor.email,
        visitor.countryCode,
        visitor.createdAt.toUtc().toIso8601String(),
        visitor.priority.label,
        visitor.followUp.label,
      ],
  ];
  return rows.map((row) => row.map(cell).join(',')).join('\r\n');
}

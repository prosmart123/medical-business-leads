import 'entities/visitor.dart';

List<Visitor> duplicateVisitors(Visitor candidate, Iterable<Visitor> visitors) {
  String phone(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');
  String normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  return visitors.where((visitor) {
    if (visitor.id == candidate.id) return false;
    final mobile = phone(candidate.mobile);
    final email = normalize(candidate.email);
    return (mobile.isNotEmpty && mobile == phone(visitor.mobile)) ||
        (email.isNotEmpty && email == normalize(visitor.email)) ||
        (normalize(candidate.name) == normalize(visitor.name) &&
            normalize(candidate.organization) ==
                normalize(visitor.organization));
  }).toList();
}

import 'dart:typed_data';

import '../domain/entities/visitor.dart';
import 'demo_visitors.dart';

abstract interface class VisitorRepository {
  Future<List<Visitor>> list();
  Future<Visitor?> find(String id);
  Future<void> save(Visitor visitor, {Visitor? previous});
  Future<void> delete(Visitor visitor);
  Future<Uint8List> downloadCard(String path);
  Future<String> getExhibitionName();
  Future<void> saveExhibitionName(String name);
}

class VisitorChangedException implements Exception {
  const VisitorChangedException();
}

class DemoVisitorRepository implements VisitorRepository {
  final _visitors = demoVisitors();
  String _exhibitionName = 'WHX Dubai 2027';

  @override
  Future<String> getExhibitionName() async => _exhibitionName;

  @override
  Future<void> saveExhibitionName(String name) async {
    _exhibitionName = name;
  }

  @override
  Future<List<Visitor>> list() async => List.unmodifiable(_visitors);

  @override
  Future<Visitor?> find(String id) async =>
      _visitors.where((visitor) => visitor.id == id).firstOrNull;

  @override
  Future<void> save(Visitor visitor, {Visitor? previous}) async {
    _visitors.removeWhere((entry) => entry.id == visitor.id);
    _visitors.add(visitor);
    _visitors.sort(
      (first, second) => second.createdAt.compareTo(first.createdAt),
    );
  }

  @override
  Future<void> delete(Visitor visitor) async =>
      _visitors.removeWhere((entry) => entry.id == visitor.id);

  @override
  Future<Uint8List> downloadCard(String path) =>
      throw UnsupportedError('Demo visiting cards are local.');
}

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/visitor_repository.dart';
import '../../domain/entities/visitor.dart';

final visitorRepositoryProvider = Provider<VisitorRepository>(
  (ref) => DemoVisitorRepository(),
);

class VisitorPermissions {
  const VisitorPermissions({this.employeeId, required this.isAdmin});

  final String? employeeId;
  final bool isAdmin;

  bool canEdit(Visitor visitor) =>
      isAdmin || (employeeId != null && visitor.createdBy == employeeId);
}

final visitorPermissionsProvider = Provider<VisitorPermissions>(
  (ref) => const VisitorPermissions(isAdmin: true),
);

final visitorsProvider = FutureProvider<List<Visitor>>(
  (ref) => ref.watch(visitorRepositoryProvider).list(),
);

final exhibitionNameProvider = FutureProvider<String>(
  (ref) => ref.watch(visitorRepositoryProvider).getExhibitionName(),
);

enum LeadFilter { all, today, highPriority, followUp }

final leadFilterProvider = NotifierProvider<LeadFilterNotifier, LeadFilter>(
  LeadFilterNotifier.new,
);

class LeadFilterNotifier extends Notifier<LeadFilter> {
  @override
  LeadFilter build() => LeadFilter.all;
  void select(LeadFilter filter) => state = filter;
}

bool registeredToday(Visitor visitor, DateTime now) {
  DateTime dubaiTime(DateTime value) =>
      value.toUtc().add(const Duration(hours: 4));
  final registered = dubaiTime(visitor.createdAt);
  final today = dubaiTime(now);
  return registered.year == today.year &&
      registered.month == today.month &&
      registered.day == today.day;
}

final visitorProvider = FutureProvider.autoDispose.family<Visitor?, String>(
  (ref, id) => ref.watch(visitorRepositoryProvider).find(id),
);

final cardBytesProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, path) => ref.watch(visitorRepositoryProvider).downloadCard(path),
);

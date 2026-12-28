import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../visitors/domain/entities/visitor.dart';
import '../../../visitors/presentation/providers/visitor_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _openLeads(BuildContext context, WidgetRef ref, LeadFilter filter) {
    ref.read(leadFilterProvider.notifier).select(filter);
    context.go('/history');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exhibition = ref.watch(exhibitionNameProvider);
    final visitors = ref.watch(visitorsProvider);
    final now = DateTime.now();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            exhibition.value ?? 'Exhibition dashboard',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 5),
          const Text(
            'Welcome to your exhibition dashboard',
            style: TextStyle(color: AppTheme.muted),
          ),
          if (exhibition.hasError)
            TextButton(
              onPressed: () => ref.invalidate(exhibitionNameProvider),
              child: const Text('Retry exhibition settings'),
            ),
          const SizedBox(height: 20),
          visitors.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Surface(
              child: Column(
                children: [
                  const Text('Could not load lead totals.'),
                  TextButton(
                    onPressed: () => ref.invalidate(visitorsProvider),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
            data: (rows) => LayoutBuilder(
              builder: (context, constraints) {
                final metrics = [
                  (
                    'Total visitors',
                    rows.length,
                    Icons.groups_outlined,
                    LeadFilter.all,
                  ),
                  (
                    'Today’s visitors',
                    rows.where((v) => registeredToday(v, now)).length,
                    Icons.calendar_today_outlined,
                    LeadFilter.today,
                  ),
                  (
                    'High-priority leads',
                    rows.where((v) => v.priority == LeadPriority.high).length,
                    Icons.star_outline,
                    LeadFilter.highPriority,
                  ),
                  (
                    'Follow-ups pending',
                    rows
                        .where((v) => v.followUp == FollowUpStatus.pending)
                        .length,
                    Icons.schedule_outlined,
                    LeadFilter.followUp,
                  ),
                ];
                final columns = constraints.maxWidth >= 900 ? 4 : 2;
                final width =
                    (constraints.maxWidth - (columns - 1) * 12) / columns;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final (label, count, icon, filter) in metrics)
                      SizedBox(
                        width: width,
                        child: _Metric(
                          label: label,
                          count: count,
                          icon: icon,
                          onTap: () => _openLeads(context, ref, filter),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => context.go('/add'),
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: const Text('Add New Visitor'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _openLeads(context, ref, LeadFilter.all),
            icon: const Icon(Icons.history),
            label: const Text('Visitor History'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.count,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final int count;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Surface(
    padding: EdgeInsets.zero,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppTheme.blue, size: 24),
            const SizedBox(height: 10),
            Text('$count', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(color: AppTheme.muted)),
          ],
        ),
      ),
    ),
  );
}

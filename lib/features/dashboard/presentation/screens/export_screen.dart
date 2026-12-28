import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../visitors/presentation/providers/visitor_provider.dart';
import '../../data/download_csv.dart';
import '../../data/visitor_csv.dart';

class ExportScreen extends ConsumerWidget {
  const ExportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitors = ref.watch(visitorsProvider);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeading(
            'Export leads',
            'Download visitor contact details for follow-up.',
          ),
          const SizedBox(height: 16),
          Surface(
            child: visitors.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(visitorsProvider),
                child: const Text('Could not load leads. Try again'),
              ),
              data: (rows) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${rows.length} visitors',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'CSV includes contact details, priority and follow-up status.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Download CSV'),
                    onPressed: rows.isEmpty
                        ? null
                        : () {
                            try {
                              downloadCsv(
                                'medical-business-leads.csv',
                                visitorCsv(rows),
                              );
                            } catch (_) {
                              showNotice(
                                context,
                                'Could not download CSV.',
                                color: AppTheme.error,
                              );
                            }
                          },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

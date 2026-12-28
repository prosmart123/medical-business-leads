import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../data/visitor_repository.dart';
import '../providers/visitor_provider.dart';
import '../widgets/visitor_form.dart';

class AddVisitorScreen extends ConsumerStatefulWidget {
  const AddVisitorScreen({super.key});

  @override
  ConsumerState<AddVisitorScreen> createState() => _AddVisitorScreenState();
}

class _AddVisitorScreenState extends ConsumerState<AddVisitorScreen> {
  int _formVersion = 0;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Surface(
        padding: EdgeInsets.all(
          MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeading(
              'Add Visitor',
              'Capture visitor details and visiting card',
            ),
            const SizedBox(height: 22),
            VisitorForm(
              key: ValueKey(_formVersion),
              onSave: (visitor) async {
                try {
                  await ref.read(visitorRepositoryProvider).save(visitor);
                  if (!context.mounted) return;
                  ref.invalidate(visitorsProvider);
                  setState(() => _formVersion++);
                  showNotice(
                    context,
                    'Visitor registered successfully.',
                    color: AppTheme.success,
                  );
                } catch (_) {
                  if (context.mounted) {
                    showNotice(
                      context,
                      'Could not save the visitor. Try again.',
                      color: AppTheme.error,
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class EditVisitorScreen extends ConsumerWidget {
  const EditVisitorScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = visitorProvider(id);
    final permissions = ref.watch(visitorPermissionsProvider);
    return AppLayout(
      appBar: AppBar(title: const Text('Edit Visitor')),
      child: ref
          .watch(provider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Surface(
              child: TextButton(
                onPressed: () => ref.invalidate(provider),
                child: const Text('Could not load the visitor. Try again'),
              ),
            ),
            data: (visitor) => visitor == null
                ? const Surface(child: Text('This visitor could not be found.'))
                : !permissions.canEdit(visitor)
                ? const Surface(
                    child: Text(
                      'Only the record owner or an administrator can edit this visitor.',
                    ),
                  )
                : Surface(
                    child: VisitorForm(
                      visitor: visitor,
                      onSave: (updated) async {
                        final container = ProviderScope.containerOf(
                          context,
                          listen: false,
                        );
                        try {
                          await ref
                              .read(visitorRepositoryProvider)
                              .save(updated, previous: visitor);
                          if (!context.mounted) return;
                          showNotice(
                            context,
                            'Visitor updated.',
                            color: AppTheme.success,
                          );
                          context.pop();
                          container.invalidate(provider);
                          container.invalidate(visitorsProvider);
                        } on VisitorChangedException {
                          if (context.mounted) {
                            showNotice(
                              context,
                              'This visitor changed. Reopen the record before editing.',
                              color: AppTheme.error,
                            );
                          }
                        } catch (_) {
                          if (context.mounted) {
                            showNotice(
                              context,
                              'Could not update the visitor. Try again.',
                              color: AppTheme.error,
                            );
                          }
                        }
                      },
                    ),
                  ),
          ),
    );
  }
}

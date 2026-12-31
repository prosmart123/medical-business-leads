import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../data/visitor_repository.dart';
import '../../domain/entities/visitor.dart';
import '../providers/visitor_provider.dart';
import '../widgets/visiting_card_picker.dart';
import '../widgets/visitor_card.dart';

class VisitorDetailsScreen extends ConsumerStatefulWidget {
  const VisitorDetailsScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<VisitorDetailsScreen> createState() =>
      _VisitorDetailsScreenState();
}

class _VisitorDetailsScreenState extends ConsumerState<VisitorDetailsScreen> {
  bool _deleting = false;

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Visitor visitor,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete visitor?'),
        content: Text('Remove ${visitor.name} from History?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted || _deleting) return;
    setState(() => _deleting = true);
    try {
      await ref.read(visitorRepositoryProvider).delete(visitor);
      if (!context.mounted) return;
      ref.invalidate(visitorsProvider);
      ref.invalidate(visitorProvider(visitor.id));
      showNotice(context, 'Visitor deleted.');
      context.go('/history');
    } on VisitorChangedException {
      if (!context.mounted) return;
      ref.invalidate(visitorProvider(visitor.id));
      showNotice(
        context,
        'This visitor changed. Review it before deleting.',
        color: AppTheme.error,
      );
    } catch (_) {
      if (context.mounted) {
        showNotice(
          context,
          'Could not delete the visitor. Try again.',
          color: AppTheme.error,
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  void _preview(BuildContext context, VisitingCard? card) {
    if (card == null) return;
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: AppTheme.background,
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('Visiting Card'),
            actions: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: 'Close preview',
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          body: SafeArea(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: CardPhoto(card),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.id;
    final provider = visitorProvider(id);
    final result = ref.watch(provider);
    final visitor = result.asData?.value;
    final permissions = ref.watch(visitorPermissionsProvider);
    return AppLayout(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go('/history')),
        title: const Text('Visitor Details'),
        actions: [
          if (visitor != null && permissions.canEdit(visitor))
            IconButton(
              onPressed: _deleting
                  ? null
                  : () {
                      ref.invalidate(provider);
                      context.go('/history/$id/edit');
                    },
              tooltip: 'Edit visitor',
              icon: const Icon(Icons.edit_outlined),
            ),
          if (visitor != null && permissions.isAdmin)
            IconButton(
              onPressed: _deleting
                  ? null
                  : () => _delete(context, ref, visitor),
              tooltip: 'Delete visitor',
              icon: const Icon(Icons.delete_outline),
            ),
          const SizedBox(width: 6),
        ],
      ),
      child: result.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Surface(
          child: TextButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('Could not load the visitor. Try again'),
          ),
        ),
        data: (visitor) => visitor == null
            ? const Surface(child: Text('This visitor could not be found.'))
            : _Details(
                visitor: visitor,
                onPreview: (card) => _preview(context, card),
              ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.visitor, required this.onPreview});

  final Visitor visitor;
  final ValueChanged<VisitingCard?> onPreview;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat(
      'd MMM yyyy, h:mm a',
    ).format(visitor.createdAt.toLocal());
    final contact = Surface(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          _DetailRow(Icons.phone_outlined, 'Mobile Number', visitor.mobile),
          const Divider(height: 1, color: AppTheme.line),
          _DetailRow(Icons.mail_outline, 'Email Address', visitor.email),
          const Divider(height: 1, color: AppTheme.line),
          _DetailRow(
            Icons.language,
            'Country',
            Country.parse(visitor.countryCode).name,
          ),
          const Divider(height: 1, color: AppTheme.line),
          _DetailRow(Icons.calendar_today_outlined, 'Added On', date),
          const Divider(height: 1, color: AppTheme.line),
          _DetailRow(
            Icons.flag_outlined,
            'Lead priority',
            visitor.priority.label,
          ),
          const Divider(height: 1, color: AppTheme.line),
          _DetailRow(
            Icons.schedule_outlined,
            'Follow-up status',
            visitor.followUp.label,
          ),
        ],
      ),
    );
    final card = Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Visiting Card', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (visitor.card == null)
            const Text('No visiting card attached.')
          else
            Material(
              color: AppTheme.background,
              borderRadius: AppTheme.radius,
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  InkWell(
                    onTap: () => onPreview(visitor.card),
                    child: AspectRatio(
                      aspectRatio: 1.8,
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: CardPhoto(visitor.card!),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton.filled(
                      tooltip: 'View full-screen visiting card',
                      onPressed: () => onPreview(visitor.card),
                      icon: const Icon(Icons.fullscreen),
                    ),
                  ),
                ],
              ),
            ),
          if (visitor.backCard != null) ...[
            const SizedBox(height: 16),
            const Text('Back of visiting card'),
            InkWell(
              onTap: () => onPreview(visitor.backCard),
              child: AspectRatio(
                aspectRatio: 1.8,
                child: CardPhoto(visitor.backCard!),
              ),
            ),
            TextButton.icon(
              onPressed: () => onPreview(visitor.backCard),
              icon: const Icon(Icons.fullscreen),
              label: const Text('View back full screen'),
            ),
          ],
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Surface(
          child: Row(
            children: [
              VisitorAvatar(visitor, radius: 31),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visitor.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (visitor.designation.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(visitor.designation),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.domain_outlined,
                          color: AppTheme.blue,
                          size: 18,
                        ),
                        const SizedBox(width: 7),
                        Flexible(child: Text(visitor.organization)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (MediaQuery.sizeOf(context).width >= 800)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: contact),
              const SizedBox(width: 16),
              Expanded(child: card),
            ],
          )
        else ...[
          contact,
          const SizedBox(height: 16),
          card,
        ],
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        Icon(icon, size: 22, color: AppTheme.blue),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: AppTheme.muted, fontSize: 13),
              ),
              Text(
                value.isEmpty ? '—' : value,
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

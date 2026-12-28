import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../visitors/presentation/providers/visitor_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exhibition = ref.watch(exhibitionNameProvider);
    final permissions = ref.watch(visitorPermissionsProvider);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeading('Settings', 'Manage your exhibition workspace.'),
          const SizedBox(height: 16),
          exhibition.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Surface(
              child: TextButton(
                onPressed: () => ref.invalidate(exhibitionNameProvider),
                child: const Text('Could not load settings. Try again'),
              ),
            ),
            data: (name) => _ExhibitionForm(
              key: ValueKey(name),
              name: name,
              editable: permissions.isAdmin,
            ),
          ),
          const SizedBox(height: 12),
          const Surface(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.public),
              title: Text('Dashboard time zone'),
              subtitle: Text('Dubai (UTC+4)'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExhibitionForm extends ConsumerStatefulWidget {
  const _ExhibitionForm({
    super.key,
    required this.name,
    required this.editable,
  });
  final String name;
  final bool editable;
  @override
  ConsumerState<_ExhibitionForm> createState() => _ExhibitionFormState();
}

class _ExhibitionFormState extends ConsumerState<_ExhibitionForm> {
  late final _controller = TextEditingController(text: widget.name);
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _controller.text.trim();
    if (name.isEmpty || name.runes.length > 100) {
      showNotice(
        context,
        'Enter an exhibition name of up to 100 characters.',
        color: AppTheme.error,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(visitorRepositoryProvider).saveExhibitionName(name);
      if (!mounted) return;
      showNotice(
        context,
        'Exhibition settings saved.',
        color: AppTheme.success,
      );
      ref.invalidate(exhibitionNameProvider);
    } catch (_) {
      if (mounted) {
        showNotice(
          context,
          'Could not save settings. Try again.',
          color: AppTheme.error,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          enabled: widget.editable && !_saving,
          decoration: const InputDecoration(labelText: 'Exhibition name'),
        ),
        const SizedBox(height: 12),
        if (widget.editable)
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save settings'),
          )
        else
          const Text('Administrators can update the exhibition name.'),
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../authentication/sign_out_provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600
        ? 12.0
        : width < 1024
        ? 24.0
        : 32.0;
    // The indexed shell keeps an unfinished registration when switching tabs.
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: width < 600 ? 60 : null,
        actions: const [_SignOutButton()],
        title: const Row(
          children: [
            Icon(Icons.add_box_outlined, size: 30),
            SizedBox(width: 12),
            Flexible(child: Text('Medical Business Leads')),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1104),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                gutter,
                width < 600 ? 12 : 24,
                gutter,
                0,
              ),
              child: Column(
                children: [
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Color(0xFFE9F0F8),
                      borderRadius: AppTheme.radius,
                    ),
                    child: Row(
                      children: [
                        _tab(0, 'Add Visitor', Icons.person_add_alt_1_outlined),
                        _tab(1, 'History', Icons.history),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(child: shell),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(int index, String label, IconData icon) {
    final selected = index == shell.currentIndex;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: TextButton.icon(
          onPressed: () => shell.goBranch(index),
          icon: Icon(icon, size: 21),
          label: Text(label),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 50),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            backgroundColor: selected ? AppTheme.blue : Colors.transparent,
            foregroundColor: selected ? Colors.white : AppTheme.ink,
            shape: const RoundedRectangleBorder(borderRadius: AppTheme.radius),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}

class _SignOutButton extends ConsumerStatefulWidget {
  const _SignOutButton();

  @override
  ConsumerState<_SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends ConsumerState<_SignOutButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final signOut = ref.watch(signOutProvider);
    if (signOut == null) return const SizedBox.shrink();
    return IconButton(
      tooltip: 'Sign out',
      icon: const Icon(Icons.logout),
      onPressed: _busy
          ? null
          : () async {
              setState(() => _busy = true);
              try {
                await signOut();
              } catch (_) {
                if (context.mounted) {
                  showNotice(context, 'Could not sign out. Try again.');
                }
              } finally {
                if (mounted) setState(() => _busy = false);
              }
            },
    );
  }
}

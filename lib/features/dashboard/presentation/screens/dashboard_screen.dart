import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex <= 1 ? 0 : shell.currentIndex - 1,
        onDestinationSelected: (index) =>
            shell.goBranch(index == 0 ? 0 : index + 1),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            label: 'Leads',
          ),
          NavigationDestination(
            icon: Icon(Icons.download_outlined),
            label: 'Export',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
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
              child: shell,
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

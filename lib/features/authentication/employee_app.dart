import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_layout.dart';
import '../visitors/data/supabase_visitor_repository.dart';
import '../visitors/presentation/providers/visitor_provider.dart';

import 'sign_out_provider.dart';
import 'employee_login_screen.dart';

class EmployeeApp extends StatefulWidget {
  const EmployeeApp({super.key, required this.client});

  final SupabaseClient client;

  @override
  State<EmployeeApp> createState() => _EmployeeAppState();
}

class _EmployeeAppState extends State<EmployeeApp> {
  late final StreamSubscription<AuthState> _auth;
  String? _sessionUser;
  String? _employeeId;
  bool _isAdmin = false;
  String? _accessError;
  bool _checking = false;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _auth = widget.client.auth.onAuthStateChange.listen(
      (event) => _checkSession(event.session?.user.id),
      onError: (Object error) {
        if (widget.client.auth.currentSession == null) _checkSession(null);
      },
    );
    _checkSession(widget.client.auth.currentUser?.id);
  }

  @override
  void dispose() {
    unawaited(_auth.cancel());
    super.dispose();
  }

  Future<void> _checkSession(String? userId, {bool retry = false}) async {
    if (!mounted || (!retry && userId == _sessionUser)) return;
    final request = ++_request;
    setState(() {
      _sessionUser = userId;
      _employeeId = null;
      _isAdmin = false;
      _accessError = null;
      _checking = userId != null;
    });
    if (userId == null) {
      // Clear decoded private images when the employee session ends.
      PaintingBinding.instance.imageCache
        ..clear()
        ..clearLiveImages();
      return;
    }
    bool? authorized;
    bool isAdmin = false;
    try {
      authorized = await widget.client.rpc<bool>('is_employee');
      if (authorized) {
        isAdmin = await widget.client.rpc<bool>('is_visitor_admin');
      }
    } catch (_) {
      authorized = null;
    }
    if (!mounted || request != _request) return;
    setState(() {
      _checking = false;
      if (authorized == true) {
        _employeeId = userId;
        _isAdmin = isAdmin;
      } else {
        _accessError = authorized == false
            ? 'This account does not have employee access.'
            : 'Could not verify employee access. Please try again.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final employee = _employeeId;
    if (employee != null) {
      return ProviderScope(
        key: ValueKey(employee),
        overrides: [
          visitorRepositoryProvider.overrideWithValue(
            SupabaseVisitorRepository(widget.client, employee),
          ),
          visitorPermissionsProvider.overrideWithValue(
            VisitorPermissions(employeeId: employee, isAdmin: _isAdmin),
          ),
          signOutProvider.overrideWithValue(widget.client.auth.signOut),
        ],
        child: const MedicalBusinessLeadsApp(),
      );
    }
    return MaterialApp(
      title: 'Medical Business Leads',
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: _checking
          ? const Scaffold(
              body: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Checking employee access',
                ),
              ),
            )
          : _accessError == null
          ? EmployeeLoginScreen(client: widget.client)
          : Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Surface(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_accessError!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          children: [
                            TextButton(
                              onPressed: () =>
                                  _checkSession(_sessionUser, retry: true),
                              child: const Text('Try again'),
                            ),
                            Builder(
                              builder: (context) => TextButton(
                                onPressed: () async {
                                  try {
                                    await widget.client.auth.signOut();
                                  } catch (_) {
                                    if (context.mounted) {
                                      showNotice(
                                        context,
                                        'Could not sign out. Try again.',
                                      );
                                    }
                                  }
                                },
                                child: const Text('Sign out'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

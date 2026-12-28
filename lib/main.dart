import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'features/authentication/employee_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (SupabaseConfig.demoMode &&
      SupabaseConfig.url.isEmpty &&
      SupabaseConfig.publishableKey.isEmpty) {
    runApp(const ProviderScope(child: MedicalBusinessLeadsApp()));
    return;
  }
  if (!SupabaseConfig.isValid) {
    _showStartupMessage(
      'Configure the Supabase project URL and publishable key to continue.',
    );
    return;
  }
  try {
    final supabase = await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
    runApp(EmployeeApp(client: supabase.client));
  } catch (_) {
    _showStartupMessage(
      'Could not initialize Supabase. Check the configuration and reload.',
    );
  }
}

void _showStartupMessage(String message) => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: Scaffold(
      appBar: AppBar(title: const Text('Medical Business Leads')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    ),
  ),
);

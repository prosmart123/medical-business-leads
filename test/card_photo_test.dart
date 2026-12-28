import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medical_business_leads/features/visitors/data/visitor_repository.dart';
import 'package:medical_business_leads/features/visitors/domain/entities/visitor.dart';
import 'package:medical_business_leads/features/visitors/presentation/providers/visitor_provider.dart';
import 'package:medical_business_leads/features/visitors/presentation/widgets/visiting_card_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('Unavailable stored card provides access guidance and retry', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          visitorRepositoryProvider.overrideWithValue(_MissingCardRepository()),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: CardPhoto(VisitingCard.stored('employee/visitor/card')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'This visiting card is unavailable. Check employee access or contact your administrator.',
      ),
      findsOneWidget,
    );
    expect(find.text('Retry visiting card'), findsOneWidget);
  });
}

class _MissingCardRepository extends DemoVisitorRepository {
  @override
  Future<Uint8List> downloadCard(String path) => Future.error(
    const StorageException('Object not found', statusCode: '404'),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medical_business_leads/app.dart';
import 'package:medical_business_leads/core/router/app_router.dart';
import 'package:medical_business_leads/features/dashboard/data/visitor_csv.dart';
import 'package:medical_business_leads/features/visitors/data/demo_visitors.dart';
import 'package:medical_business_leads/features/visitors/domain/entities/visitor.dart';
import 'package:medical_business_leads/features/visitors/presentation/providers/visitor_provider.dart';
import 'package:medical_business_leads/features/visitors/presentation/widgets/country_selector.dart';

void main() {
  test('CSV escapes spreadsheet formulas and exports lead status', () {
    final sample = demoVisitors().first;
    final visitor = Visitor(
      id: sample.id,
      name: '=FORMULA()',
      organization: 'A, Inc.',
      designation: sample.designation,
      mobile: '+91 98765 43210',
      email: sample.email,
      countryCode: sample.countryCode,
      createdAt: sample.createdAt,
      card: sample.card,
      priority: LeadPriority.high,
      followUp: FollowUpStatus.pending,
    );
    final csv = visitorCsv([visitor]);
    expect(csv, contains('"\'=FORMULA()"'));
    expect(csv, contains('"A, Inc."'));
    expect(csv, contains('"High","Pending"'));
  });

  for (final ownsRecord in [true, false]) {
    testWidgets('Employee edit permission, owns record = $ownsRecord', (
      tester,
    ) async {
      final sample = demoVisitors().first;
      final visitor = Visitor(
        id: sample.id,
        name: sample.name,
        organization: sample.organization,
        designation: sample.designation,
        mobile: sample.mobile,
        email: sample.email,
        countryCode: sample.countryCode,
        createdAt: sample.createdAt,
        createdBy: 'owner',
        card: sample.card,
      );
      final container = ProviderContainer(
        overrides: [
          visitorPermissionsProvider.overrideWithValue(
            VisitorPermissions(
              employeeId: ownsRecord ? 'owner' : 'colleague',
              isAdmin: false,
            ),
          ),
          visitorProvider(visitor.id).overrideWith((ref) async => visitor),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MedicalBusinessLeadsApp(),
        ),
      );
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/history/${visitor.id}');
      await tester.pumpAndSettle();
      expect(
        find.byTooltip('Edit visitor'),
        ownsRecord ? findsOneWidget : findsNothing,
      );
      expect(find.byTooltip('Delete visitor'), findsNothing);
      container.read(appRouterProvider).go('/history/${visitor.id}/edit');
      await tester.pumpAndSettle();
      expect(
        find.text('Save Changes'),
        ownsRecord ? findsOneWidget : findsNothing,
      );
    });
  }

  Future<void> openApp(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      const ProviderScope(child: MedicalBusinessLeadsApp()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Dashboard filters and exhibition settings work', (tester) async {
    await openApp(tester, const Size(1000, 900));
    expect(find.text('WHX Dubai 2027'), findsOneWidget);
    expect(find.text('Total visitors'), findsOneWidget);
    await tester.tap(find.text('High-priority leads'));
    await tester.pumpAndSettle();
    expect(find.text('No matching visitors.'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Hydralite Exhibition');
    await tester.tap(find.text('Save settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Hydralite Exhibition'), findsOneWidget);
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(find.text('Download CSV'), findsOneWidget);
  });

  for (final width in [320.0, 600.0, 820.0, 1024.0, 1440.0]) {
    testWidgets('Three screens fit at ${width.toInt()} px', (tester) async {
      await openApp(tester, Size(width, 840));
      expect(find.text('WHX Dubai 2027'), findsOneWidget);
      await tester.ensureVisible(find.text('Add New Visitor'));
      await tester.tap(find.text('Add New Visitor'));
      await tester.pumpAndSettle();
      expect(
        find.text('Capture visitor details and visiting card'),
        findsOneWidget,
      );
      await tester.tap(find.text('Leads'));
      await tester.pumpAndSettle();
      expect(find.text('Total Leads: 5'), findsOneWidget);
      await tester.tap(find.text('Dr. Rajesh Kumar'));
      await tester.pumpAndSettle();
      expect(find.text('Visitor Details'), findsOneWidget);
      expect(find.byTooltip('View full-screen visiting card'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Country and registration date filters combine', (tester) async {
    await openApp(tester, const Size(1000, 900));
    await tester.tap(find.text('Leads'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Filter visitors'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All countries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('United Kingdom').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose registration dates'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to input'));
    await tester.pumpAndSettle();
    final inputs = find.descendant(
      of: find.byType(DateRangePickerDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(inputs.first, '01/01/2000');
    await tester.enterText(inputs.last, '01/02/2000');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.text('No matching visitors.'), findsOneWidget);
    expect(find.text('Total Leads: 5'), findsOneWidget);
    final dateChip = find.widgetWithText(InputChip, '1 Jan 2000 – 2 Jan 2000');
    tester.widget<InputChip>(dateChip).onDeleted!();
    await tester.pumpAndSettle();
    expect(find.text('Mr. Vikram Patel'), findsOneWidget);
    expect(find.text('Dr. Rajesh Kumar'), findsNothing);
  });

  testWidgets('Search, full-screen preview, edit and delete', (tester) async {
    await openApp(tester, const Size(1000, 900));
    await tester.tap(find.text('Leads'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.pumpAndSettle();
    expect(find.text('Dr. Rajesh Kumar'), findsOneWidget);
    expect(find.text('Dr. Anjali Sharma'), findsNothing);
    await tester.tap(find.text('Dr. Rajesh Kumar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('View full-screen visiting card'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byTooltip('Close preview'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit visitor'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Dr. Rajesh Kumar Jr.',
    );
    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();
    expect(find.text('Dr. Rajesh Kumar Jr.'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete visitor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Dr. Rajesh Kumar Jr.'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete visitor'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Total Leads: 4'), findsOneWidget);
    expect(find.text('No matching visitors.'), findsOneWidget);
  });

  testWidgets('Required fields and draft survive a tab change', (tester) async {
    await openApp(tester, const Size(1000, 900));
    await tester.tap(find.text('Add New Visitor'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save Visitor'));
    await tester.tap(find.text('Save Visitor'));
    await tester.pumpAndSettle();
    expect(find.text('This field is required.'), findsNWidgets(2));
    expect(find.text('Select a country.'), findsOneWidget);
    expect(find.text('Add a visiting card image.'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, 'Visitor draft');
    await tester.tap(find.text('Leads'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add New Visitor'));
    await tester.pumpAndSettle();
    expect(find.text('Visitor draft'), findsOneWidget);
  });

  testWidgets('Save and view a manually registered visitor without a card', (
    tester,
  ) async {
    await openApp(tester, const Size(1000, 900));
    await tester.tap(find.text('Add New Visitor'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Manual Visitor');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Example Hospital',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'Manager');
    await tester.enterText(find.byType(TextFormField).at(3), '+919876543210');
    await tester.enterText(
      find.byType(TextFormField).at(4),
      'visitor@example.test',
    );
    await tester.ensureVisible(find.byType(CountrySelector));
    await tester.tap(find.byType(CountrySelector));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'India');
    await tester.pumpAndSettle();
    await tester.tap(find.text('India').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save Visitor'));
    await tester.tap(find.text('Save Visitor'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Possible duplicate visitor'), findsOneWidget);
    await tester.tap(find.text('Save anyway'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leads'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manual Visitor'));
    await tester.pumpAndSettle();
    expect(find.text('No visiting card attached.'), findsOneWidget);
    expect(find.text('visitor@example.test'), findsOneWidget);
    expect(find.byTooltip('View full-screen visiting card'), findsNothing);
  });
}

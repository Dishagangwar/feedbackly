import 'package:feedbackly/app/app.dart';
import 'package:feedbackly/core/locator.dart';
import 'package:feedbackly/data/database_service.dart';
import 'package:feedbackly/services/auth_service.dart';
import 'package:feedbackly/services/biometric_service.dart';
import 'package:feedbackly/services/device_info_service.dart';
import 'package:feedbackly/services/export_service.dart';
import 'package:feedbackly/services/feedback_repository.dart';
import 'package:feedbackly/services/media_picker_service.dart';
import 'package:feedbackly/services/media_store_service.dart';
import 'package:feedbackly/services/owner_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'fakes.dart';

class MockDatabase extends Mock implements DatabaseService {}

class MockRepository extends Mock implements FeedbackRepository {}

class MockExporter extends Mock implements ExportService {}

void main() {
  late MockRepository repository;

  setUpAll(() {
    registerFallbackValue(owner);
    registerFallbackValue(entry('x').submitter);
    registerFallbackValue(entry('x').bug);
  });

  setUp(() async {
    await locator.reset();
    final database = MockDatabase();
    repository = MockRepository();
    when(() => database.upsertOwner(any())).thenAnswer((_) async {});
    when(
      () => repository.submit(
        id: any(named: 'id'),
        ownerId: any(named: 'ownerId'),
        submitter: any(named: 'submitter'),
        bug: any(named: 'bug'),
        attachments: any(named: 'attachments'),
      ),
    ).thenAnswer((_) async {});
    locator
      ..registerSingleton<DatabaseService>(database)
      ..registerSingleton<AuthService>(FakeAuth())
      ..registerSingleton<OwnerStore>(FakeOwnerStore())
      ..registerSingleton<BiometricService>(
        FakeBiometrics(const NotVerified('no')),
      )
      ..registerSingleton<MediaStoreService>(FakeMediaStore())
      ..registerSingleton<MediaPickerService>(FakePicker())
      ..registerSingleton<DeviceInfoService>(FakeDeviceInfo())
      ..registerSingleton<FeedbackRepository>(repository)
      ..registerSingleton<ExportService>(MockExporter());
  });

  testWidgets('walks all five screens and loops back to an empty form', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const FeedbacklyApp());
    await tester.pumpAndSettle();

    // 1. Login
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    // 2. User details: validation blocks an empty form.
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Name is required'), findsOneWidget);

    Future<void> enter(String label, String value) async {
      final field = find.widgetWithText(TextFormField, label);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pump();
    }

    await enter('Full name', 'Meera');
    await enter('Email', 'meera@example.com');
    await enter('Contact number', '9876543210');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // 3. Bug description
    expect(find.text('What happened?'), findsOneWidget);
    expect(find.text('Google Pixel 8a, Android 16'), findsOneWidget);
    await enter('Issue title', 'Crash on save');
    await enter('Description', 'It closes when I tap save');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // 4. Media
    await tester.tap(find.text('Submit feedback'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // 5. Thank you, then automatic redirect.
    expect(find.text('Thank you!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('About you'), findsOneWidget);
    expect(find.text('Meera'), findsNothing);
  });
}

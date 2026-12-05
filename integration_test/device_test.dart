// Runs the real encrypted database, MediaStore channel and CSV export on a
// device. Google Sign-In, the biometric prompt and the system picker are faked
// because they need a human.
//
//   flutter test integration_test -d <device>
import 'dart:convert';
import 'dart:io';

import 'package:feedbackly/app/app.dart';
import 'package:feedbackly/core/locator.dart';
import 'package:feedbackly/data/models.dart';
import 'package:feedbackly/services/auth_service.dart';
import 'package:feedbackly/services/biometric_service.dart';
import 'package:feedbackly/services/media_picker_service.dart';
import 'package:feedbackly/services/owner_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import '../test/fakes.dart';

/// A real PNG in the app cache, as the system picker would leave it.
class CacheFilePicker extends FakePicker {
  @override
  Future<List<DraftAttachment>> pick(MediaSource source) async {
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );
    final file = File('${(await getTemporaryDirectory()).path}/shot.png');
    await file.writeAsBytes(bytes);
    return [
      DraftAttachment(
        path: file.path,
        name: 'shot.png',
        mimeType: 'image/png',
        sizeBytes: bytes.length,
      ),
    ];
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const screenshots = bool.fromEnvironment('SCREENSHOTS');
  // Shows the system prompt; someone has to enter the device PIN.
  const realBiometrics = bool.fromEnvironment('REAL_BIOMETRICS');

  testWidgets('collects feedback and exports it on a real device', (
    tester,
  ) async {
    await setupLocator();
    locator.allowReassignment = true;
    locator
      ..registerSingleton<AuthService>(FakeAuth())
      ..registerSingleton<OwnerStore>(FakeOwnerStore())
      ..registerSingleton<MediaPickerService>(CacheFilePicker());
    if (!realBiometrics) {
      locator.registerSingleton<BiometricService>(
        FakeBiometrics(const Verified()),
      );
    }

    await tester.pumpWidget(const FeedbacklyApp());
    await tester.pumpAndSettle();
    if (screenshots) await binding.convertFlutterSurfaceToImage();

    Future<void> shot(String name) async {
      if (!screenshots) return;
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await binding.takeScreenshot(name);
    }

    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 600 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
    }

    Future<void> enter(String label, String value) async {
      final field = find.widgetWithText(TextFormField, label);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pump();
    }

    Future<void> press(String label) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await shot('1_login');
    await press('Continue with Google');

    await waitFor(find.text('About you'));
    await enter('Full name', 'Meera Iyer');
    await enter('Email', 'meera@example.com');
    await enter('Contact number', '+91 98765 43210');
    await shot('2_user_details');
    await press('Continue');

    await enter('Issue title', 'Upload screen freezes');
    await enter('Description', 'Picking a large video freezes the screen.');
    await shot('3_bug');
    await press('Continue');

    await tester.tap(find.text('Gallery'));
    await waitFor(find.byTooltip('Remove attachment'));
    await shot('4_media');
    await tester.tap(find.text('Submit feedback'));

    await waitFor(find.text('Thank you!'));
    await tester.pump(const Duration(seconds: 1));
    if (screenshots) await binding.takeScreenshot('5_thank_you');
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Owner options'));
    await waitFor(find.textContaining('collected'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export CSV'));
    await waitFor(
      find.textContaining('Saved to Download/Feedbackly/Exports/feedback_'),
    );
    await shot('6_export');
  });
}

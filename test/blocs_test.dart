import 'package:bloc_test/bloc_test.dart';
import 'package:feedbackly/blocs/auth/auth_bloc.dart';
import 'package:feedbackly/blocs/feedback_form/feedback_form_bloc.dart';
import 'package:feedbackly/blocs/owner/owner_bloc.dart';
import 'package:feedbackly/data/database_service.dart';
import 'package:feedbackly/data/models.dart';
import 'package:feedbackly/services/auth_service.dart';
import 'package:feedbackly/services/biometric_service.dart';
import 'package:feedbackly/services/export_service.dart';
import 'package:feedbackly/services/feedback_repository.dart';
import 'package:feedbackly/services/media_picker_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

class SpyExporter implements ExportService {
  int calls = 0;

  @override
  Future<ExportResult> exportCsv(DeviceOwner owner) async {
    calls++;
    return (count: 1, displayPath: 'Download/x.csv');
  }
}

void main() {
  late DatabaseService database;
  setUp(() => database = memoryDatabase());
  tearDown(() => database.close());

  group('AuthBloc', () {
    late FakeAuth auth;
    late FakeOwnerStore store;
    AuthBloc build() =>
        AuthBloc(auth: auth, ownerStore: store, database: database);

    setUp(() {
      auth = FakeAuth();
      store = FakeOwnerStore();
    });

    blocTest<AuthBloc, AuthState>(
      'first sign-in binds the device to that account',
      build: build,
      act: (bloc) => bloc.add(const AuthSignInRequested()),
      expect: () => [
        const Unauthenticated(busy: true),
        const Authenticated(owner),
      ],
      verify: (_) => expect(store.bound, owner),
    );

    blocTest<AuthBloc, AuthState>(
      'a different account is rejected and signed out',
      setUp: () {
        store.bound = owner;
        auth.signInAs = stranger;
      },
      build: build,
      act: (bloc) => bloc.add(const AuthSignInRequested()),
      expect: () => [
        const Unauthenticated(busy: true, boundEmail: 'a***@example.com'),
        const Unauthenticated(
          boundEmail: 'a***@example.com',
          error: 'This account is not the owner of this device.',
        ),
      ],
      verify: (_) {
        expect(auth.signOuts, 1);
        expect(store.bound, owner);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'signing out keeps the binding',
      setUp: () => store.bound = owner,
      build: build,
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      expect: () => [const Unauthenticated(boundEmail: 'a***@example.com')],
      verify: (_) => expect(store.bound, owner),
    );

    blocTest<AuthBloc, AuthState>(
      'cancelling sign-in shows no error',
      setUp: () =>
          auth.failure = const AuthFailure('cancelled', cancelled: true),
      build: build,
      act: (bloc) => bloc.add(const AuthSignInRequested()),
      expect: () => [
        const Unauthenticated(busy: true),
        const Unauthenticated(),
      ],
    );
  });

  group('OwnerBloc', () {
    late SpyExporter exporter;
    late FakeBiometrics biometrics;
    OwnerBloc build() => OwnerBloc(
      owner: owner,
      database: database,
      biometrics: biometrics,
      exporter: exporter,
    );

    setUp(() => exporter = SpyExporter());

    blocTest<OwnerBloc, OwnerState>(
      'never exports without verification',
      setUp: () => biometrics = FakeBiometrics(const NotVerified('No')),
      build: build,
      act: (bloc) => bloc.add(const ExportRequested()),
      expect: () => [
        const OwnerState(status: OwnerStatus.verifying),
        const OwnerState(status: OwnerStatus.failed, message: 'No'),
      ],
      verify: (_) => expect(exporter.calls, 0),
    );

    blocTest<OwnerBloc, OwnerState>(
      'exports after verification',
      setUp: () => biometrics = FakeBiometrics(const Verified()),
      build: build,
      act: (bloc) => bloc.add(const ExportRequested()),
      skip: 2,
      expect: () => [
        const OwnerState(
          status: OwnerStatus.exported,
          count: 1,
          message: 'Download/x.csv',
        ),
      ],
      verify: (_) => expect(exporter.calls, 1),
    );

    blocTest<OwnerBloc, OwnerState>(
      'sign-out needs verification too',
      setUp: () => biometrics = FakeBiometrics(const NotVerified('No')),
      build: build,
      act: (bloc) => bloc.add(const OwnerSignOutRequested()),
      skip: 1,
      expect: () => [
        const OwnerState(status: OwnerStatus.failed, message: 'No'),
      ],
    );
  });

  group('FeedbackFormBloc', () {
    late FakePicker picker;
    late FakeMediaStore store;
    var ids = 0;
    FeedbackFormBloc build() => FeedbackFormBloc(
      repository: FeedbackRepository(database, store),
      picker: picker,
      deviceInfo: FakeDeviceInfo(),
      newId: () => 'draft${++ids}',
    );

    setUp(() async {
      picker = FakePicker();
      store = FakeMediaStore();
      ids = 0;
      await database.upsertOwner(owner);
    });

    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 100));

    void fill(FeedbackFormBloc bloc) => bloc
      ..add(const DraftStarted())
      ..add(
        const SubmitterChanged(
          name: 'Meera',
          email: 'meera@example.com',
          contact: '9876543210',
        ),
      )
      ..add(
        const BugChanged(
          title: 'Crash on save',
          description: 'It closes when I tap save',
        ),
      );

    test('an invalid step does not advance', () async {
      final bloc = build()
        ..add(const DraftStarted())
        ..add(const StepContinueRequested(FormStep.userDetails));
      await settle();
      expect(bloc.state.continueCount, 0);
      expect(bloc.state.showErrors(FormStep.userDetails), isTrue);
      await bloc.close();
    });

    test('oversized and excess files are skipped', () async {
      final bloc = build()..add(const DraftStarted());
      await settle();
      picker.next = [
        attachment('big.png', size: FeedbackFormBloc.maxAttachmentBytes + 1),
        for (var i = 0; i < 7; i++) attachment('$i.png'),
      ];
      bloc.add(const MediaPickRequested(MediaSource.gallery));
      await settle();
      expect(bloc.state.attachments, hasLength(5));
      expect(bloc.state.notice, isNotNull);
      await bloc.close();
    });

    test('double submit stores one entry, new draft is empty', () async {
      final bloc = build();
      fill(bloc);
      await settle();
      bloc
        ..add(const FeedbackSubmitted('u1'))
        ..add(const FeedbackSubmitted('u1'));
      await settle();
      expect(bloc.state.status, SubmissionStatus.success);
      expect(await database.countFeedback(owner.uid), 1);

      bloc.add(const DraftStarted());
      await settle();
      expect(bloc.state.submitter, const Submitter());
      expect(bloc.state.draftId, 'draft2');
      await bloc.close();
    });

    test('a storage failure keeps the draft for retry', () async {
      store.failAfter = 0;
      picker.next = [attachment('1.png')];
      final bloc = build();
      fill(bloc);
      await settle();
      bloc.add(const MediaPickRequested(MediaSource.gallery));
      await settle();
      bloc.add(const FeedbackSubmitted('u1'));
      await settle();
      expect(bloc.state.status, SubmissionStatus.editing);
      expect(bloc.state.submitter.name, 'Meera');
      expect(bloc.state.attachments, hasLength(1));
      await bloc.close();
    });
  });
}

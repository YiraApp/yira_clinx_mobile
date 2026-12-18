// "Share my profile" links opened in the app: which links count, when they
// open (no sign-in needed), reading the shared record, and the Shared health record screen.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yiraclinics/config/app_route/app_routes.dart';
import 'package:yiraclinics/core/services/shared_profile_link/shared_profile_link.dart';
import 'package:yiraclinics/features/data/data_sources/share/shared_health_record_remote_data_source.dart';
import 'package:yiraclinics/features/presentation/patient/share/shared_health_record_screen.dart';
import 'package:yiraclinics/features/presentation/patient/share/shared_profile_links.dart';

/// A token like the server makes: 32 random bytes in base64url.
const _token = 'q3Vx9_Lm-2bZr8TnW4yKp0sQe7HdFj1cA6gUoN5iRtE';

class _Fake implements SharedHealthRecordRemoteDataSource {
  _Fake(this.load);
  Future<SharedHealthRecord> Function() load;
  final List<String> tokens = [];
  @override
  Future<SharedHealthRecord> fetch(String token) {
    tokens.add(token);
    return load();
  }
}

Map<String, dynamic> _bundle() => {
      'sharedAt': '2026-12-15T05:00:00.000Z',
      'expiresAt': '2026-12-22T05:00:00.000Z',
      'patient': {
        'name': 'Ravi Kumar',
        'gender': 'Male',
        'dateOfBirth': '1990-03-03',
        'bloodGroup': 'B+',
        'phone': '9876543210',
        'email': null,
        'photoUrl': null,
        'heightCm': 172,
        'weightKg': 70.5,
        'bmi': 23.8,
        'address': 'Hyderabad, Telangana',
        'emergencyContact': {'name': 'Sita', 'relation': 'Wife', 'phone': '9000000000'},
        'insurances': [
          {'provider': 'Star Health', 'number': 'SH-1', 'active': true},
        ],
      },
      'medicines': [
        {'name': 'Amlodipine', 'dosage': '5 mg', 'times': ['08:00'], 'continuous': true, 'startDate': '2026-10-01', 'active': true},
        {'name': 'Paracetamol', 'dosage': '650 mg', 'times': [], 'endDate': '2026-11-01', 'active': false},
      ],
      'doctorNotes': [
        {'date': '2026-12-01', 'note': 'Review BP in 2 weeks.', 'doctor': 'Dr. Asha Rao', 'hospital': 'City Care'},
        {'date': '2026-11-01', 'note': '', 'doctor': 'Dr. Asha Rao'},
      ],
      'suggestions': [
        {'date': '2026-12-05', 'title': 'Walk daily', 'description': '30 minutes a day.', 'fileUrl': 'https://example.com/a.pdf', 'fileName': 'Walking plan.pdf'},
      ],
      'dietPlans': [
        {
          'name': 'Low salt',
          'status': 'ACTIVE',
          'targetCalories': 1800,
          'foodsToAvoid': ['Pickles'],
          'foodsToPrefer': ['Fruit'],
          'doctor': 'Dr. Asha Rao',
          'meals': [
            {'day': 1, 'slot': 'Breakfast', 'time': '08:00', 'food': 'Oats', 'quantity': 1, 'unit': 'cup', 'calories': 150},
            {'day': 2, 'slot': 'Lunch', 'food': 'Rice and dal', 'calories': 450},
          ],
        },
      ],
      'fitness': [
        {'date': '2026-12-14', 'steps': 6400, 'sleepMinutes': 410, 'restingHeartRate': 64},
        {'date': '2026-12-13', 'steps': 0, 'sleepMinutes': null},
      ],
      'vitals': {
        'bloodPressure': {'value': '138/88', 'unit': 'mmHg', 'date': '2026-12-01'},
      },
      'appointments': [
        {'id': 1, 'date': '2026-12-01', 'status': 'Completed', 'type': 'Consultation', 'reason': 'BP check', 'doctor': 'Dr. Asha Rao', 'hospital': 'City Care'},
      ],
      'medicalRecords': [
        {
          'date': '2026-12-01',
          'type': 'Consultation',
          'chiefComplaint': 'Headache',
          'diagnosis': 'Essential hypertension',
          'treatment': 'Amlodipine',
          'vitals': {'bloodPressure': '138/88', 'heartRate': '78', 'spo2': null},
          'doctor': 'Dr. Asha Rao',
          'hospital': 'City Care',
        },
      ],
      'prescriptions': [
        {
          'date': '2026-12-01',
          'doctor': 'Dr. Asha Rao',
          'hospital': 'City Care',
          'diagnoses': ['Hypertension'],
          'medications': [
            {'name': 'Amlodipine', 'dosage': '5 mg', 'frequency': 'Once a day', 'duration': '30 days'},
          ],
          'labTests': [],
          'pdfUrl': 'https://example.com/rx.pdf',
        },
      ],
      'documents': [],
    };

DioException _httpError(int status, String message) {
  final options = RequestOptions(path: '/v1/api/auth/shared-profile/x');
  return DioException(
    requestOptions: options,
    response: Response(requestOptions: options, statusCode: status, data: {'success': false, 'message': message}),
    type: DioExceptionType.badResponse,
  );
}

void main() {
  group('which links open the app', () {
    String? token(String link) => sharedProfileToken(Uri.parse(link));

    test('a share link gives its token', () {
      expect(token('https://clinix.yira.ai/shared-profile/$_token'), _token);
      expect(token('https://clinix.yira.ai/shared-profile/$_token/'), _token);
      expect(token('https://CLINIX.yira.ai/shared-profile/$_token?utm_source=whatsapp#top'), _token);
    });

    test('other sites, http and other pages are not share links', () {
      expect(token('http://clinix.yira.ai/shared-profile/$_token'), isNull);
      expect(token('https://clinicsdev.azurewebsites.net/shared-profile/$_token'), isNull);
      expect(token('https://clinix.yira.ai.evil.com/shared-profile/$_token'), isNull);
      expect(token('https://evil.com/clinix.yira.ai/shared-profile/$_token'), isNull);
      expect(token('yira://shared-profile/$_token'), isNull);
      expect(token('https://clinix.yira.ai/shared-profile'), isNull);
      expect(token('https://clinix.yira.ai/shared-profile/$_token/extra'), isNull);
      expect(token('https://clinix.yira.ai/patient/$_token'), isNull);
      expect(token('https://clinix.yira.ai/'), isNull);
    });

    test('tokens the server would refuse are not opened', () {
      expect(token('https://clinix.yira.ai/shared-profile/short'), isNull);
      expect(token('https://clinix.yira.ai/shared-profile/${'a' * 101}'), isNull);
      expect(token('https://clinix.yira.ai/shared-profile/${'a' * 30}%2F..%2F'), isNull);
      expect(token('https://clinix.yira.ai/shared-profile/${'a' * 30}.json'), isNull);
    });
  });

  group('opening a shared link (no sign-in needed)', () {
    late List<String> opened;
    late bool canOpen;
    late SharedProfileLinks links;

    setUp(() {
      opened = [];
      canOpen = true;
      links = SharedProfileLinks(
        links: const Stream.empty(),
        canOpen: () => canOpen,
        open: (t) async => opened.add(t),
        settle: Duration.zero,
      );
    });

    tearDown(() => links.dispose());

    Future<void> tick() => Future<void>.delayed(const Duration(milliseconds: 20));
    Uri link([String t = _token]) => Uri.parse('https://clinix.yira.ai/shared-profile/$t');

    test('opens the shared record straight away', () async {
      links.receive(link());
      await tick();
      expect(opened, [_token]);
      expect(links.pending, isNull);
    });

    test('a link that starts the app waits for the splash screen, then opens', () async {
      canOpen = false; // splash screen
      links.receive(link());
      await tick();
      links.check();
      await tick();
      expect(opened, isEmpty);
      expect(links.pending, _token);

      canOpen = true; // the splash moved on to sign-in or home
      links.check();
      await tick();
      expect(opened, [_token]);
      expect(links.pending, isNull);
    });

    test('opens over sign-in, sign-up and home: signed out, patient or doctor', () {
      for (final route in <String?>[
        AppRoutes.signIn,
        AppRoutes.signup,
        AppRoutes.verifyOtp,
        AppRoutes.workSpaceScreen,
        '/patientDashboard',
        '/doctorDashboard',
        null, // a screen or dialog pushed without a name
      ]) {
        expect(SharedProfileLinks.canOpenOver(route, hasNavigator: true), isTrue, reason: '$route');
      }
    });

    test('waits on the splash screen and the blocking notices', () {
      for (final route in [
        AppRoutes.initial,
        AppRoutes.forceUpdateScreen,
        AppRoutes.softUpdateScreen,
        AppRoutes.maintenanceScreen,
        AppRoutes.serverDown,
        AppRoutes.sessionExpired,
        AppRoutes.logOutScreen,
      ]) {
        expect(SharedProfileLinks.canOpenOver(route, hasNavigator: true), isFalse, reason: route);
      }
      expect(SharedProfileLinks.canOpenOver(AppRoutes.signIn, hasNavigator: false), isFalse);
    });

    test('a newer link replaces one still waiting', () async {
      canOpen = false;
      final second = 'Z' * 43;
      links.receive(link());
      links.receive(link(second));
      canOpen = true;
      links.check();
      await tick();
      expect(opened, [second]);
    });

    test('ignores links that are not share links', () async {
      links.receive(Uri.parse('https://clinix.yira.ai/login'));
      links.receive(Uri.parse('https://example.com/shared-profile/$_token'));
      await tick();
      expect(opened, isEmpty);
      expect(links.pending, isNull);
    });

    test('the link that started the app and links while it runs both open', () async {
      final stream = StreamController<Uri>();
      addTearDown(stream.close);
      final live = SharedProfileLinks(
        links: stream.stream,
        canOpen: () => true,
        open: (t) async => opened.add(t),
        settle: Duration.zero,
      );
      addTearDown(live.dispose);
      live.start();
      stream.add(link());
      await tick();
      stream.add(link('Y' * 43));
      await tick();
      expect(opened, [_token, 'Y' * 43]);
    });
  });

  group('reading the shared record', () {
    test('patient details, records, medicines, notes, diet and fitness', () {
      final r = SharedHealthRecord.fromJson(_bundle());
      expect(r.patient.name, 'Ravi Kumar');
      expect(r.patient.initials, 'RK');
      expect(r.patient.age, greaterThanOrEqualTo(36));
      expect(r.patient.email, isNull);
      expect(r.patient.weightKg, 70.5);
      expect(r.patient.insurances, ['Star Health · SH-1']);
      expect(r.patient.emergencyName, 'Sita');
      expect(r.expiresAt, isNotNull);

      expect(r.records.single.vitals, [('BP', '138/88'), ('Pulse', '78')]);
      expect(r.history.prescriptions.single.medicineDetails.single.$1, 'Amlodipine');
      expect(r.history.visits.single.reason, 'BP check');
      expect(r.medicines.where((m) => m.active).map((m) => m.name), ['Amlodipine']);

      // Empty notes are dropped; advice and notes together, newest first.
      expect(r.notes.map((n) => n.title ?? n.text), ['Walk daily', 'Review BP in 2 weeks.']);
      expect(r.notes.first.fileUrl, 'https://example.com/a.pdf');

      expect(r.dietPlans.single.meals.map((m) => m.day), [1, 2]);
      expect(r.dietPlans.single.foodsToAvoid, ['Pickles']);

      // A synced day with no readings is left out.
      expect(r.fitness, hasLength(1));
      expect(r.fitness.single.steps, 6400);
    });

    test('a bundle with nothing in it still reads', () {
      final r = SharedHealthRecord.fromJson({'patient': {'name': ' '}});
      expect(r.patient.name, 'Patient');
      expect(r.patient.age, isNull);
      expect(r.records, isEmpty);
      expect(r.history.isEmpty, isTrue);
    });
  });

  group('Shared health record screen', () {
    Future<void> pump(WidgetTester tester, _Fake api) async {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: SharedHealthRecordScreen(token: _token, dataSource: api)));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the record, with a tab for each part that has something', (tester) async {
      final api = _Fake(() async => SharedHealthRecord.fromJson(_bundle()));
      await pump(tester, api);
      expect(api.tokens, [_token]);

      expect(find.text('Ravi Kumar'), findsWidgets);
      expect(find.text('Blood group B+'), findsOneWidget);
      expect(find.textContaining('Shared by the patient · read only · open until'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Essential hypertension'), 300, scrollable: find.byType(Scrollable).last);
      expect(find.text('Essential hypertension'), findsOneWidget);
      expect(find.text('Amlodipine · 5 mg'), findsOneWidget);
      for (final tab in ['Overview', 'Prescriptions 1', 'Records 1', 'Visits 1', 'Medicines 2', 'Doctor notes 2', 'Diet 1', 'Fitness 1']) {
        expect(find.text(tab), findsOneWidget, reason: tab);
      }
      expect(find.textContaining('Documents'), findsNothing);

      await tester.tap(find.text('Prescriptions 1'));
      await tester.pumpAndSettle();
      expect(find.text('Hypertension'), findsOneWidget);
      expect(find.text('5 mg • Once a day • 30 days'), findsOneWidget);

      await tester.ensureVisible(find.text('Diet 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diet 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Meal plan · 2 meals'));
      await tester.pumpAndSettle();
      expect(find.text('Day 2'), findsOneWidget);
      expect(find.text('Oats · 1 cup'), findsOneWidget);

      await tester.ensureVisible(find.text('Fitness 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fitness 1'));
      await tester.pumpAndSettle();
      expect(find.text('6,400 steps'), findsOneWidget);
      expect(find.text('Sleep 6 h 50 m'), findsOneWidget);
    });

    testWidgets('an expired link says so, with no retry', (tester) async {
      await pump(tester, _Fake(() async => throw _httpError(410, 'This link has expired. Ask the patient for a new one.')));
      expect(find.text("This link can't be opened"), findsOneWidget);
      expect(find.text('This link has expired. Ask the patient for a new one.'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('no connection: try again loads the record', (tester) async {
      var fail = true;
      final api = _Fake(() async {
        if (fail) {
          throw DioException(requestOptions: RequestOptions(path: '/x'), type: DioExceptionType.connectionError);
        }
        return SharedHealthRecord.fromJson(_bundle());
      });
      await pump(tester, api);
      expect(find.text('No internet connection. Check your connection and try again.'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Blood group B+'), findsOneWidget);
      expect(api.tokens, hasLength(2));
    });
  });
}

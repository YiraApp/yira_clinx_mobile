import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yiraclinics/core/services/package_link/package_link.dart';
import 'package:yiraclinics/features/presentation/patient/documents/share_into_yira.dart';
import 'package:yiraclinics/features/presentation/patient/lab_packages/package_links.dart';
import 'package:yiraclinics/features/presentation/patient/lab_packages/patient_lab_packages_screen.dart';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

const _dev = 'https://clinicsdev-a4hpd8fkg8e6cmbs.centralindia-01.azurewebsites.net';

void main() {
  group('a lab package link', () {
    test('is the website package page', () {
      expect(labPackageLink(12, webBaseUrl: 'https://clinix.yira.ai'), 'https://clinix.yira.ai/patient/packages/12');
      expect(labPackageLink('7', webBaseUrl: _dev), '$_dev/patient/packages/7');
    });

    test('opens the package in the app, from the package page or its booking page', () {
      expect(labPackageIdFromAppLink(Uri.parse('https://clinix.yira.ai/patient/packages/12')), '12');
      expect(labPackageIdFromAppLink(Uri.parse('https://clinix.yira.ai/patient/packages/12/')), '12');
      expect(labPackageIdFromAppLink(Uri.parse('https://clinix.yira.ai/patient/packages/12/book')), '12');
    });

    test('other links are not package links', () {
      expect(labPackageIdFromAppLink(Uri.parse('https://clinix.yira.ai/patient/packages')), isNull);
      expect(labPackageIdFromAppLink(Uri.parse('https://clinix.yira.ai/patient/packages/abc')), isNull);
      expect(labPackageIdFromAppLink(Uri.parse('https://clinix.yira.ai/patient/packages/12/pay')), isNull);
      expect(labPackageIdFromAppLink(Uri.parse('http://clinix.yira.ai/patient/packages/12')), isNull);
      expect(labPackageIdFromAppLink(Uri.parse('https://evil.example.com/patient/packages/12')), isNull);
      expect(labPackageIdFromAppLink(Uri.parse('https://clinix.yira.ai/book-appointment/19?doctorId=X')), isNull);
    });
  });

  group('what Share sends', () {
    test('name, price with GST and saving, and the link', () {
      final text = labPackageShareText(
        {'id': 12, 'name': 'Full Body Checkup', 'price': 1499, 'mrp': 2999, 'gstPercentage': 18},
        webBaseUrl: 'https://clinix.yira.ai',
      );
      expect(text.split('\n'), [
        'Full Body Checkup',
        '₹1,499 + 18% GST (MRP ₹2,999, 50% off)',
        'https://clinix.yira.ai/patient/packages/12',
        'Open the link to see the tests and book in the Yira Health app.',
      ]);
    });

    test('a free package without GST or saving', () {
      final text = labPackageShareText({'id': 3, 'name': 'Camp screening', 'price': 0}, webBaseUrl: 'https://clinix.yira.ai');
      expect(text.split('\n').take(2), ['Camp screening', 'Free']);
    });
  });

  group('opening a package link (needs a signed-in patient)', () {
    final link = Uri.parse('https://clinix.yira.ai/patient/packages/12');

    test('a signed-in patient gets it straight away', () async {
      final opened = <String>[];
      final links = PackageLinks(readiness: () => ShareReadiness.ready, open: (id) async => opened.add(id), tell: (_) {}, settle: Duration.zero);
      links.receive(link);
      await _settle();
      expect(opened, ['12']);
      expect(links.pending, isNull);
    });

    test('waits for sign-in, says so once, then opens', () async {
      var readiness = ShareReadiness.signIn;
      final opened = <String>[];
      final told = <String>[];
      final links = PackageLinks(readiness: () => readiness, open: (id) async => opened.add(id), tell: told.add, settle: Duration.zero);
      links.receive(link);
      await _settle();
      links.check();
      await _settle();
      expect(opened, isEmpty);
      expect(told, ['Sign in to see this lab package.']);

      readiness = ShareReadiness.ready;
      links.check();
      await _settle();
      expect(opened, ['12']);
    });

    test('in a doctor workspace it asks for the patient profile', () async {
      final told = <String>[];
      final links = PackageLinks(readiness: () => ShareReadiness.notPatient, open: (_) async {}, tell: told.add, settle: Duration.zero);
      links.receive(link);
      await _settle();
      expect(told, ['Switch to your patient profile to see this lab package.']);
      expect(links.pending, '12');
    });

    test('other links are left to the other handlers', () async {
      final opened = <String>[];
      final links = PackageLinks(readiness: () => ShareReadiness.ready, open: (id) async => opened.add(id), tell: (_) {}, settle: Duration.zero);
      links.receive(Uri.parse('https://clinix.yira.ai/shared-profile/abcdefabcdefabcdefabcdef'));
      links.receive(Uri.parse('https://clinix.yira.ai/book-appointment/19?doctorId=X'));
      await _settle();
      expect(opened, isEmpty);
      expect(links.pending, isNull);
    });

    test('the link that started the app arrives on the stream', () async {
      final controller = StreamController<Uri>();
      final opened = <String>[];
      final links = PackageLinks(links: controller.stream, readiness: () => ShareReadiness.ready, open: (id) async => opened.add(id), tell: (_) {}, settle: Duration.zero);
      links.start();
      controller.add(link);
      await _settle();
      expect(opened, ['12']);
      links.dispose();
      await controller.close();
    });
  });
}

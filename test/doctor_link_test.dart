import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yiraclinics/core/services/doctor_link/doctor_link.dart';
import 'package:yiraclinics/features/presentation/patient/doctors/doctor_links.dart';
import 'package:yiraclinics/features/presentation/patient/documents/share_into_yira.dart';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

const _id = 'C266A151-5327-4CDB-8AD7-574EED2B7459';

void main() {
  group('reading a doctor from a scanned or typed code', () {
    test('the booking link the doctor QR shows now', () {
      expect(doctorLinkFromCode('https://clinix.yira.ai/book-appointment/19?doctorId=$_id'), const DoctorLink(_id, hospitalId: 19));
      expect(doctorLinkFromCode('https://clinicsdev-a4hpd8fkg8e6cmbs.centralindia-01.azurewebsites.net/book-appointment/19?doctorId=$_id'),
          const DoctorLink(_id, hospitalId: 19));
      expect(doctorLinkFromCode('https://clinix.yira.ai/book-appointment?doctorId=$_id'), const DoctorLink(_id));
    });

    test('the older /doctor/<id> code and a bare id', () {
      expect(doctorLinkFromCode('https://yiraclinics.com/doctor/$_id'), const DoctorLink(_id));
      expect(doctorLinkFromCode('  $_id  '), const DoctorLink(_id));
    });

    test('no doctor in it', () {
      expect(doctorLinkFromCode(''), isNull);
      expect(doctorLinkFromCode('https://clinix.yira.ai/book-appointment/19'), isNull);
      expect(doctorLinkFromCode('https://example.com/some/page'), isNull);
    });
  });

  group('a doctor QR code in a photo shared into Yira', () {
    test('our doctor links count', () {
      expect(doctorLinkFromSharedQr('https://clinix.yira.ai/book-appointment/19?doctorId=$_id'), const DoctorLink(_id, hospitalId: 19));
      expect(doctorLinkFromSharedQr('https://yiraclinics.com/doctor/$_id'), const DoctorLink(_id));
    });

    test('any other QR code is not a doctor, so the photo is uploaded', () {
      expect(doctorLinkFromSharedQr('LAB-2026-000123'), isNull);
      expect(doctorLinkFromSharedQr('https://lab.example.com/report/123'), isNull);
      expect(doctorLinkFromSharedQr('https://clinix.yira.ai/book-appointment/19'), isNull);
      expect(doctorLinkFromSharedQr(''), isNull);
    });
  });

  group('a doctor link that opened the app', () {
    test('our website booking page with a doctor', () {
      expect(doctorLinkFromAppLink(Uri.parse('https://clinix.yira.ai/book-appointment/19?doctorId=$_id')), const DoctorLink(_id, hospitalId: 19));
    });

    test('other links are not doctor links', () {
      expect(doctorLinkFromAppLink(Uri.parse('https://clinix.yira.ai/book-appointment/19')), isNull);
      expect(doctorLinkFromAppLink(Uri.parse('http://clinix.yira.ai/book-appointment/19?doctorId=$_id')), isNull);
      expect(doctorLinkFromAppLink(Uri.parse('https://evil.example.com/book-appointment/19?doctorId=$_id')), isNull);
      expect(doctorLinkFromAppLink(Uri.parse('https://clinix.yira.ai/shared-profile/abcdefabcdefabcdefabcdef')), isNull);
    });
  });

  group('opening a doctor link (needs a signed-in patient)', () {
    final link = Uri.parse('https://clinix.yira.ai/book-appointment/19?doctorId=$_id');

    test('a signed-in patient gets it straight away', () async {
      {
        final opened = <DoctorLink>[];
        final links = DoctorLinks(readiness: () => ShareReadiness.ready, open: (l) async => opened.add(l), tell: (_) {}, settle: Duration.zero);
        links.receive(link);
        await _settle();
        expect(opened, [const DoctorLink(_id, hospitalId: 19)]);
        expect(links.pending, isNull);
      }
    });

    test('waits for sign-in, says so once, then opens', () async {
      {
        var readiness = ShareReadiness.signIn;
        final opened = <DoctorLink>[];
        final told = <String>[];
        final links = DoctorLinks(readiness: () => readiness, open: (l) async => opened.add(l), tell: told.add, settle: Duration.zero);
        links.receive(link);
        await _settle();
        links.check();
        await _settle();
        expect(opened, isEmpty);
        expect(told, ['Sign in to connect with this doctor.']);

        readiness = ShareReadiness.ready;
        links.check();
        await _settle();
        expect(opened, hasLength(1));
      }
    });

    test('in a doctor workspace it asks to switch to the patient profile', () async {
      {
        final opened = <DoctorLink>[];
        final told = <String>[];
        final links = DoctorLinks(readiness: () => ShareReadiness.notPatient, open: (l) async => opened.add(l), tell: told.add, settle: Duration.zero);
        links.receive(link);
        await _settle();
        expect(opened, isEmpty);
        expect(told, ['Switch to your patient profile to connect with this doctor.']);
        expect(links.pending, isNotNull);
      }
    });

    test('ignores other links, and arrives through the link stream', () async {
      {
        final stream = StreamController<Uri>();
        final opened = <DoctorLink>[];
        final links = DoctorLinks(links: stream.stream, readiness: () => ShareReadiness.ready, open: (l) async => opened.add(l), tell: (_) {}, settle: Duration.zero);
        links.start();
        stream.add(Uri.parse('https://clinix.yira.ai/shared-profile/abcdefabcdefabcdefabcdefabc'));
        stream.add(link);
        await _settle();
        expect(opened, [const DoctorLink(_id, hospitalId: 19)]);
        links.dispose();
        stream.close();
      }
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:yiraclinics/core/api/base_api_configuration.dart';
import 'package:yiraclinics/features/presentation/doctor/profile/widgets/doctor_qr_code_sheet.dart';

void main() {
  group('doctor QR link', () {
    test('opens the website that uses the same server as the app', () {
      expect(EnvironmentService.webBaseUrlFor(EnvironmentService.productionBaseUrl), 'https://clinix.yira.ai');
      expect(EnvironmentService.webBaseUrlFor('https://clinicx-api-dev.azurewebsites.net'),
          'https://clinicsdev-a4hpd8fkg8e6cmbs.centralindia-01.azurewebsites.net');
      expect(EnvironmentService.webBaseUrlFor('https://clinicx-api-qa.azurewebsites.net'), 'https://clinicxweb-qa.azurewebsites.net');
      // A local backend runs on the dev database
      expect(EnvironmentService.webBaseUrlFor('http://192.168.0.4:5000'), EnvironmentService.devWebUrl);
      expect(EnvironmentService.webBaseUrlFor('http://127.0.0.1:5000'), EnvironmentService.devWebUrl);
      expect(EnvironmentService.webBaseUrlFor('https://unknown.example.com'), 'https://clinix.yira.ai');
    });

    test('is the booking page with the hospital and the doctor chosen', () {
      expect(doctorBookingLink(12, '46FCEE31-4EC3-4EC9-85E7-EC70A0C09F7C', webBaseUrl: 'https://clinix.yira.ai'),
          'https://clinix.yira.ai/book-appointment/12?doctorId=46FCEE31-4EC3-4EC9-85E7-EC70A0C09F7C');
      expect(doctorBookingLink(null, 'Dr._A B', webBaseUrl: 'https://clinix.yira.ai'),
          'https://clinix.yira.ai/book-appointment?doctorId=Dr._A+B');
    });
  });
}

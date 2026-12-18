class URLs {
  /*Authentication*/
  static const registrationUrl = "/v1/api/auth/register";
  static const signupOtpUrl = "/v1/api/auth/signup-otp";
  static const loginUrl = "/v1/api/auth/login";
  static const sendOtpUrl = "/v1/api/auth/sendotp";
  static const updateFcmTokenUrl = "/v1/api/auth/device-token";
  static const logoutUrl = "/v1/api/auth/logout";
  static const refreshTokenUrl = "/v1/api/auth/refresh";
  static const getVersionAndTokenStatus = "/v1/api/auth/app-version/status";

  /*Work Space*/
  static const workspaceDetailsUrl = "/v1/api/auth/roles/details";
  static const updateLatestOrgDetails = "/v1/api/auth/latest-context";

  /*User Data*/
  static const getUserDataUrl = "/v1/api/auth/user-data";

  /*Forget Password*/
  static const forgetSendOtpURl = "/v1/api/auth/forgot_password";
  static const forgetVerifyOtpURl = "/v1/api/auth/verify_otp";
  static const saveResetPasswordURl = "/v1/api/auth/change_password";

  /*Dashboard*/
  static const doctorDashBoardUrl = "/v1/api/auth/dashboard";
  static const appointmentDashboardUrl = "/v1/api/auth/appointment-dashboard";
  static const bookAppointmentUrl = "/v1/api/auth/book-appointment";
  static const rescheduleAppointmentUrl = "/v1/api/auth/reschedule-appointment";
  static const updateAppointmentStatusUrl = "/v1/api/auth/update-appointment-status";
  static const doctorSlotsUrl = "/v1/api/auth/doctor-slots";
  static const doctorSlotsDeployUrl = "/v1/api/auth/doctor-slots/deploy";
  static const doctorSlotBlockUrl = "/v1/api/auth/doctor-slots/block";
  static const hospitalDoctorsUrl = "/v1/api/auth/hospital-doctors";
  static const allHospitalsUrl = "/v1/api/auth/hospitals";
  static String hospitalLabTestsUrl(String hospitalId) => "$allHospitalsUrl/$hospitalId/lab-tests";
  static const patientsListUrl = "/v1/api/auth/patients";
  static const favoritePatientsListUrl = "/v1/api/auth/favorite-patients/list";
  static const toggleFavoritePatientUrl = "/v1/api/auth/favorite-patients/toggle";
  static const dashboardPatientDetailsUrl = "/v1/api/auth/patient/details";
  static const dashboardPatientClinicalDetailsUrl = "/v1/api/auth/clinical-data";
  static const treatmentPlansUrl = "/v1/api/auth/treatment-plans";
  static const activeDefaultOrganizationUrl = "/api/default-organizations/active";
  static const patientAppointmentsUrl = "/v1/api/auth/patient-appointments";
  static const patientAccountsByPhoneUrl = "/v1/api/auth/patients/accounts-by-phone";
  static const addDependentPatientUrl = "/v1/api/auth/patients/add-dependent";

  /*Side menu*/
  static const sideMenuUrl = "/v1/api/auth/sidebar";

  /*Patient Profile*/
  static const patientOverViewUrl = "/v1/api/auth/patient/overview";
  static const patientVitalsUrl = "/v1/api/auth/patient/vitals";

  /*SNOMED CT Search*/
  static const snomedSearchUrl = "/v1/api/auth/snomed/search";

  /*Clinical Notes*/
  static const clinicalNotesUrl = "/v1/api/auth/clinical-notes";

  /*Medical Records*/
  static const medicalRecordsUrl = "/v1/api/auth/medical-records";
  /// A medical record drawn as a PDF (on its own, or as printed on the visit's prescription).
  static String medicalRecordPdfUrl(String recordId) => "$medicalRecordsUrl/$recordId/pdf";

  /*Prescriptions*/
  static const prescriptionsUrl = "/v1/api/auth/prescriptions";
  // The PDF an unsaved prescription would get (web API route; nothing is stored).
  static const String prescriptionPreviewUrl = "/api/prescriptions/preview";

  /*Provider Profile*/
  static const providerProfileUrl = "/v1/api/auth/provider/profile";
  static const providerProfileUpdateUrl = "/v1/api/auth/provider/profile/update";
  static const providerProfileUploadPhotoUrl = "/v1/api/auth/provider/profile/upload-photo";

  /*Medical Documents*/
  static const medicalDocumentsUrl = "/v1/api/auth/medical-documents";
  static String medicalDocumentShareWhatsAppUrl(String id) => "$medicalDocumentsUrl/$id/share-whatsapp";

  /*Patient Medical Record Access Consents*/
  static const patientAccessRequestUrl = "/v1/api/auth/patient-access/request";
  static const patientAccessCheckUrl = "/v1/api/auth/patient-access/check";
  static const patientConsentsListUrl = "/v1/api/auth/patient-access/patient-consents";
  static const patientConsentRespondUrl = "/v1/api/auth/patient-access/respond";
  static const patientAccessConnectByQrUrl = "/v1/api/auth/patient-access/connect-by-qr";
  static const patientAccessGrantUrl = "/v1/api/auth/patient-access/grant";
  /// Doctor asks for access by OTP: a code goes to the patient's phone, then the doctor enters it.
  static const patientAccessOtpSendUrl = "/v1/api/auth/patient-access/otp/send";
  static const patientAccessOtpVerifyUrl = "/v1/api/auth/patient-access/otp/verify";

  /*Share my profile (web links for doctors not on Yira)*/
  static const profileShareLinksUrl = "/v1/api/auth/patient/share-links";
  /// GET {base}/{token}: what a share link shows. Public, no login.
  static const sharedProfileUrl = "/v1/api/auth/shared-profile";
  /// GET {base}/{patientId}/past-records?appointmentId=&hospitalId=
  static const providerPatientsUrl = "/v1/api/auth/provider/patients";

  /*In-App Notifications*/
  static const notificationsListUrl = "/v1/api/auth/notifications";
  static const markNotificationReadUrl = "/v1/api/auth/notifications";
  static const markAllNotificationsReadUrl = "/v1/api/auth/notifications/mark-all-read";
  static const clearAllNotificationsUrl = "/v1/api/auth/notifications/clear-all";
  static const deleteNotificationUrl = "/v1/api/auth/notifications";

  /*Doctor Suggestions*/
  static const doctorSuggestionsUrl = "/v1/api/auth/doctor-suggestions";

  /*Offer Banners & Promotions*/
  static const offerBannersUrl = "/v1/api/auth/offers";
  static const popupAdUrl = "/v1/api/auth/offers/popup";

  /*Patient Fitness (Apple Health & Google Health Connect)*/
  static const patientFitnessSyncUrl = "/v1/api/auth/patient/fitness/sync";
  static const patientFitnessSummaryUrl = "/v1/api/auth/patient/fitness/summary";
  static const patientFitnessStatusUrl = "/v1/api/auth/patient/fitness/status";
  static const patientBillingUrl = "/v1/api/auth/patient/billing";
  static const patientPoliciesUrl = "/v1/api/auth/patient/policies";
  static const patientQuestionnairesUrl = "/v1/api/auth/patient/questionnaires";
  static const patientQuestionnaireSubmissionsUrl = "/v1/api/auth/patient/questionnaire-submissions";
  static String doctorPatientQuestionnairesUrl(String patientId) => "/v1/api/auth/provider/patients/$patientId/questionnaires";
  static String doctorSendableQuestionnairesUrl(String patientId) => "/v1/api/auth/provider/patients/$patientId/questionnaires/sendable";
  static String doctorSendQuestionnaireUrl(String patientId, int id) => "/v1/api/auth/provider/patients/$patientId/questionnaires/$id/send";
  // A doctor's own questionnaires at one hospital (web API routes, same sign-in).
  static String doctorQuestionnaireTemplatesUrl(String hospitalId) => "/api/hospitals/$hospitalId/questionnaire-templates";
  static String doctorQuestionnaireTemplateUrl(String hospitalId, int id) => "/api/hospitals/$hospitalId/questionnaire-templates/$id";
  static const patientFitnessDisconnectUrl = "/v1/api/auth/patient/fitness/disconnect";

  /*Online Payments & Razorpay*/
  static const createPaymentOrderUrl = "/v1/api/auth/payments/create-order";
  static const verifyPaymentUrl = "/v1/api/auth/payments/verify";
  static const getPaymentByAppointmentUrl = "/v1/api/auth/payments/by-appointment";

  /*Lab Packages (patient): list by pincode, hospitals, order + Razorpay with the hospital's keys*/
  static const labPackagesUrl = "/v1/api/auth/lab-packages";
  static const labPackageHospitalsUrl = "/v1/api/auth/lab-packages/hospitals";
  static const labPackageOrderUrl = "/v1/api/auth/lab-packages/order";
  static const labPackageVerifyUrl = "/v1/api/auth/lab-packages/verify";
  static const labPackageMyOrdersUrl = "/v1/api/auth/lab-packages/my-orders";
  static const labPackageOrdersUrl = "/v1/api/auth/lab-packages/orders"; // + /:id/report, /:id/slot
  static const labPackageSlotsUrl = "/v1/api/auth/lab-packages/slots";
  static const labPackageAddressesUrl = "/v1/api/auth/lab-packages/addresses";

  /*Account Management*/
  static const accountDeactivateUrl = "/v1/api/auth/account/deactivate";

  /*Patient Medication Reminders*/
  static const patientMedicationRemindersUrl = "/v1/api/auth/patient/medication-reminders";
  static const patientMedicationRemindersSyncUrl = "/v1/api/auth/patient/medication-reminders/sync";

  /*Patient Diet Plan*/
  static const patientDietActivePlanUrl = "/v1/api/diet/active-plan";
  static const patientDietTodayUrl = "/v1/api/diet/today";
  static const patientDietPlanDetailsUrl = "/v1/api/diet/plan";
  static const patientDietUpdateMyPlanUrl = "/v1/api/diet/my-plan";
  static const patientDietMyPlansUrl = "/v1/api/diet/my-plans";
  static const doctorDietPatientPlansUrl = "/v1/api/diet/patients"; // + /:patientId/plans
  static const doctorDietPlanUrl = "/v1/api/diet/doctor/plans"; // + /:id, /:id/status
  static const doctorDietTemplatesUrl = "/v1/api/diet/templates";
  static const doctorDietAssignUrl = "/v1/api/diet/assign";
  static const doctorDietFoodsUrl = "/v1/api/diet/foods";
  static const dietFoodAskAiUrl = "/v1/api/diet/foods/ask-ai";
  static const doctorDietFoodRecommendationsUrl = "/v1/api/diet/foods/recommendations";
  static const dietFoodRecipeUrl = "/v1/api/diet/foods/recipe"; // ?foodItemId=&name=

  /*Family links (people with their own Yira account)*/
  static const familyCodeUrl = "/v1/api/auth/family/code";
  static const familyCodeRefreshUrl = "/v1/api/auth/family/code/refresh";
  static const familyLookupUrl = "/v1/api/auth/family/lookup";
  static const familyLinkWithCodeUrl = "/v1/api/auth/family/link-with-code";
  static const familyRequestsUrl = "/v1/api/auth/family/requests"; // + /:id/accept, /:id/decline, /:id/cancel
  static const familyMembersUrl = "/v1/api/auth/family/members";
  static const familyLinksUrl = "/v1/api/auth/family/links"; // + /:id/remove
}


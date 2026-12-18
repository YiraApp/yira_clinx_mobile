import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yiraclinics/core/widgets/ios_icons.dart';
import 'package:yiraclinics/features/data/data_sources/patient_history/past_records_remote_data_source.dart';
import 'package:yiraclinics/features/data/data_sources/share/profile_share_remote_data_source.dart';
import 'package:yiraclinics/features/data/data_sources/share/shared_health_record_remote_data_source.dart';
import 'package:yiraclinics/features/presentation/patient/diet/diet_ui.dart';
import 'package:yiraclinics/features/presentation/patient_profile/widgets/record_tab_ui.dart';

final DateFormat _day = DateFormat('d MMM yyyy');
final DateFormat _dayTime = DateFormat('d MMM, h:mm a');
final NumberFormat _count = NumberFormat.decimalPattern('en_IN');

String _n(num v) => v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

/// Joins the parts that are there with " · ".
String _by(List<String?> parts) => parts.whereType<String>().where((s) => s.trim().isNotEmpty).join(' · ');

String? _date(DateTime? d) => d == null ? null : _day.format(d);

Future<void> _openUrl(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

/// A health record a patient shared through "Share my profile", opened from
/// the link in the app. Read only, the same content as the web page, until the
/// link expires or the patient turns it off.
class SharedHealthRecordScreen extends StatefulWidget {
  const SharedHealthRecordScreen({super.key, required this.token, this.dataSource});

  static const String routeName = '/sharedHealthRecord';

  final String token;

  /// For tests; the app uses the real API.
  final SharedHealthRecordRemoteDataSource? dataSource;

  @override
  State<SharedHealthRecordScreen> createState() => _SharedHealthRecordScreenState();
}

class _SharedHealthRecordScreenState extends State<SharedHealthRecordScreen> {
  late Future<SharedHealthRecord> _future = _load();

  Future<SharedHealthRecord> _load() => (widget.dataSource ?? SharedHealthRecordRemoteDataSource()).fetch(widget.token);

  void _retry() => setState(() {
        _future = _load();
      });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FutureBuilder<SharedHealthRecord>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return _plain(
            isDark,
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4)),
                const SizedBox(height: 14),
                Text('Opening shared health record…', style: DietUi.text(13, FontWeight.w500, DietUi.muted(isDark))),
              ],
            ),
          );
        }
        if (snap.hasError || snap.data == null) {
          final error = snap.error;
          // Expired or turned-off links come with the server's reason; only a
          // failed connection is worth trying again.
          final offline = error is DioException && error.response == null;
          return _plain(
            isDark,
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RecordEmptyState(
                  icon: IosIcons.lock_clock_rounded,
                  title: "This link can't be opened",
                  message: shareErrorMessage(error ?? 'none', 'This link could not be opened.'),
                ),
                if (offline) ...[
                  const SizedBox(height: 16),
                  RecordSecondaryButton(label: 'Try again', icon: IosIcons.refresh_rounded, onPressed: _retry),
                ],
              ],
            ),
          );
        }
        return _RecordView(record: snap.data!);
      },
    );
  }

  Widget _plain(bool isDark, Widget child) => Scaffold(
        backgroundColor: DietUi.background(isDark),
        appBar: DietUi.appBar(context, isDark, title: 'Shared health record'),
        body: Center(child: child),
      );
}

class _Tab {
  const _Tab(this.label, this.count, this.children);
  final String label;
  final int? count;
  final List<Widget> children;
}

class _RecordView extends StatelessWidget {
  const _RecordView({required this.record});

  final SharedHealthRecord record;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final r = record;
    final h = r.history;
    final tabs = <_Tab>[
      _Tab('Overview', null, _overview(isDark)),
      if (h.prescriptions.isNotEmpty) _Tab('Prescriptions', h.prescriptions.length, h.prescriptions.map(_prescription).toList()),
      if (r.records.isNotEmpty) _Tab('Records', r.records.length, r.records.map(_medicalRecord).toList()),
      if (h.documents.isNotEmpty) _Tab('Documents', h.documents.length, h.documents.map(_document).toList()),
      if (h.visits.isNotEmpty) _Tab('Visits', h.visits.length, h.visits.map((v) => _visit(isDark, v)).toList()),
      if (r.medicines.isNotEmpty) _Tab('Medicines', r.medicines.length, r.medicines.map((m) => _medicine(isDark, m)).toList()),
      if (r.notes.isNotEmpty) _Tab('Doctor notes', r.notes.length, r.notes.map((n) => _note(isDark, n)).toList()),
      if (r.dietPlans.isNotEmpty) _Tab('Diet', r.dietPlans.length, r.dietPlans.map((d) => _diet(isDark, d)).toList()),
      if (r.fitness.isNotEmpty) _Tab('Fitness', r.fitness.length, [_fitness(isDark)]),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        backgroundColor: DietUi.background(isDark),
        appBar: DietUi.appBar(context, isDark, title: r.patient.name, subtitle: 'Shared health record · read only'),
        body: Column(
          children: [
            Material(
              color: DietUi.card(isDark),
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: DietUi.blue,
                unselectedLabelColor: DietUi.muted(isDark),
                indicatorColor: DietUi.blue,
                dividerColor: DietUi.line(isDark),
                labelStyle: DietUi.text(13, FontWeight.w600, DietUi.blue),
                unselectedLabelStyle: DietUi.text(13, FontWeight.w500, DietUi.muted(isDark)),
                tabs: [for (final t in tabs) Tab(text: t.count == null ? t.label : '${t.label} ${t.count}')],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final t in tabs)
                    ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      itemCount: t.children.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => t.children[i],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- Overview

  List<Widget> _overview(bool isDark) {
    final p = record.patient;
    final h = record.history;
    final active = record.medicines.where((m) => m.active).toList();
    final latestRx = h.prescriptions.isEmpty ? null : h.prescriptions.first;
    final latest = record.records.where((r) => r.diagnosis != null || r.complaint != null).firstOrNull;
    final today = DateUtils.dateOnly(DateTime.now());
    final upcoming = h.visits
        .where((v) => v.date != null && !v.date!.isBefore(today) && !(v.status ?? '').toLowerCase().contains('cancel'))
        .toList()
      ..sort((a, b) => a.date!.compareTo(b.date!));

    final stats = [
      if (p.heightCm != null) ('Height', '${_n(p.heightCm!)} cm'),
      if (p.weightKg != null) ('Weight', '${_n(p.weightKg!)} kg'),
      if (p.bmi != null) ('BMI', _n(p.bmi!)),
      if (p.bloodGroup != null) ('Blood group', p.bloodGroup!),
    ];
    final emergency = p.emergencyName == null ? null : _by([p.emergencyName, p.emergencyRelation, p.emergencyPhone]);

    return [
      _header(isDark),
      RecordCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const RecordSectionTitle(icon: IosIcons.person_outline_rounded, title: 'Personal details'),
            const SizedBox(height: 10),
            if (stats.isEmpty && emergency == null && p.insurances.isEmpty && p.address == null)
              _quiet(isDark, 'No personal details added.'),
            if (stats.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: [for (final (k, v) in stats) _tile(isDark, k, v)]),
            if (emergency != null) ...[const SizedBox(height: 12), RecordField(label: 'Emergency contact', value: emergency)],
            if (p.insurances.isNotEmpty) ...[const SizedBox(height: 12), RecordField(label: 'Insurance', value: p.insurances.join('\n'))],
            if (p.address != null) ...[const SizedBox(height: 12), RecordField(label: 'Lives in', value: p.address!)],
          ],
        ),
      ),
      RecordCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const RecordSectionTitle(icon: IosIcons.monitor_heart_outlined, title: 'Latest vitals'),
            const SizedBox(height: 10),
            if (h.vitals.isEmpty)
              _quiet(isDark, 'No vitals recorded.')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final v in h.vitals)
                    _tile(isDark, _vitalNames[v.key] ?? v.key, '${v.value} ${v.unit}'.trim(), note: _date(v.date)),
                ],
              ),
          ],
        ),
      ),
      RecordCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const RecordSectionTitle(icon: IosIcons.medication_outlined, title: 'Current medicines'),
            const SizedBox(height: 10),
            if (active.isNotEmpty)
              ..._spaced([for (final m in active.take(5)) RecordMedicineLine(name: _by([m.name, m.dosage]), detail: _by([m.times.join(', '), m.mealRelation]))])
            else if (latestRx != null && latestRx.medicineDetails.isNotEmpty) ...[
              Text('From ${_by([_date(latestRx.date), latestRx.doctor])}', style: DietUi.text(11.5, FontWeight.w400, DietUi.muted(isDark))),
              const SizedBox(height: 8),
              ..._spaced([for (final (name, detail) in latestRx.medicineDetails) RecordMedicineLine(name: name, detail: detail)]),
            ] else
              _quiet(isDark, 'No current medicines.'),
          ],
        ),
      ),
      RecordCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const RecordSectionTitle(icon: IosIcons.medical_information_outlined, title: 'Recent condition'),
            const SizedBox(height: 10),
            if (latest == null)
              _quiet(isDark, 'No diagnosis recorded.')
            else ...[
              Text(_by([_date(latest.date), latest.doctor, latest.hospital]), style: DietUi.text(11.5, FontWeight.w400, DietUi.muted(isDark))),
              ..._fields([('Diagnosis', latest.diagnosis), ('Complaint', latest.complaint), ('Treatment', latest.treatment)]),
            ],
            if (upcoming.isNotEmpty) ...[
              const SizedBox(height: 12),
              DietUi.notice(
                'Next visit ${DateFormat('EEE, d MMM').format(upcoming.first.date!)}'
                '${_by([upcoming.first.doctor, upcoming.first.hospital]).isEmpty ? '' : ' · ${_by([upcoming.first.doctor, upcoming.first.hospital])}'}',
                DietUi.blue,
                IosIcons.event_available_outlined,
                isDark,
              ),
            ],
          ],
        ),
      ),
    ];
  }

  Widget _header(bool isDark) {
    final p = record.patient;
    final byline = _by([p.age == null ? null : '${p.age} yrs', p.gender, p.dateOfBirth == null ? null : 'Born ${_day.format(p.dateOfBirth!)}']);
    final until = record.expiresAt == null ? '' : ' · open until ${_dayTime.format(record.expiresAt!)}';
    return RecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Avatar(url: p.photoUrl, initials: p.initials),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: DietUi.text(17, FontWeight.w700, RecordUi.ink(isDark), height: 1.25)),
                    if (byline.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(byline, style: DietUi.text(12, FontWeight.w400, DietUi.muted(isDark))),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (p.bloodGroup != null || p.phone != null || p.email != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (p.bloodGroup != null) RecordPill('Blood group ${p.bloodGroup}', color: DietUi.red),
                if (p.phone != null) RecordPill(p.phone!),
                if (p.email != null) RecordPill(p.email!),
              ],
            ),
          ],
          const SizedBox(height: 12),
          RecordMeta(icon: IosIcons.shield_outlined, text: 'Shared by the patient · read only$until'),
        ],
      ),
    );
  }

  static const _vitalNames = {
    'bloodPressure': 'BP',
    'heartRate': 'Pulse',
    'temperature': 'Temp',
    'spo2': 'SpO2',
    'weight': 'Weight',
    'height': 'Height',
  };

  // ------------------------------------------------------------------ Lists

  Widget _prescription(PastPrescription p) => RecordCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RecordCardHeader(
              icon: IosIcons.medication_outlined,
              title: p.doctor ?? 'Prescription',
              subtitle: _by([_date(p.date), p.hospital]),
              trailing: p.pdfUrl == null
                  ? null
                  : RecordIconAction(icon: IosIcons.picture_as_pdf_outlined, tooltip: 'Open PDF', onTap: () => _openUrl(p.pdfUrl!)),
            ),
            if (p.diagnoses.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final d in p.diagnoses) RecordPill(d, color: DietUi.amber)]),
            ],
            if (p.medicineDetails.isNotEmpty) ...[
              const RecordDivider(),
              ..._spaced([for (final (name, detail) in p.medicineDetails) RecordMedicineLine(name: name, detail: detail)]),
            ],
            if (p.labTests.isNotEmpty) ...[
              const RecordDivider(),
              RecordLabTestLines(tests: p.labTests),
            ],
            if (p.notes != null) ...[const SizedBox(height: 12), RecordField(label: 'Notes', value: p.notes!)],
          ],
        ),
      );

  Widget _medicalRecord(SharedMedicalRecord r) => RecordCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RecordCardHeader(
              icon: IosIcons.medical_information_outlined,
              title: r.type ?? 'Medical record',
              subtitle: _by([_date(r.date), r.doctor, r.hospital]),
            ),
            ..._fields([
              ('Diagnosis', r.diagnosis),
              ('Complaint', r.complaint),
              ('Symptoms', r.symptoms),
              ('Examination', r.examination),
              ('Treatment', r.treatment),
              ('Follow-up', _date(r.followUpDate)),
            ]),
            if (r.vitals.isNotEmpty) ...[
              const SizedBox(height: 12),
              RecordVitalsRow(summary: r.vitals.map((v) => '${v.$1}: ${v.$2}').join(', ')),
            ],
          ],
        ),
      );

  Widget _document(PastDocument d) {
    final name = d.name.toLowerCase();
    final icon = name.endsWith('.pdf')
        ? IosIcons.picture_as_pdf_outlined
        : RegExp(r'\.(jpe?g|png|heic|webp|gif)$').hasMatch(name)
            ? IosIcons.image_outlined
            : IosIcons.description_outlined;
    final url = d.url;
    final canOpen = url != null && url.startsWith('http');
    return RecordCard(
      onTap: canOpen ? () => _openUrl(url) : null,
      child: RecordCardHeader(
        icon: icon,
        title: d.name,
        subtitle: _by([d.category, _date(d.date), d.hospital]),
        trailing: canOpen ? const Icon(IosIcons.open_in_new_rounded, size: 16, color: DietUi.slate) : null,
      ),
    );
  }

  Widget _visit(bool isDark, PastVisit v) => RecordCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RecordCardHeader(
              icon: IosIcons.event_outlined,
              title: v.doctor ?? v.type ?? 'Visit',
              subtitle: _by([_date(v.date), v.hospital, v.doctor == null ? null : v.type]),
              trailing: v.status == null ? null : RecordStatusPill(v.status!),
            ),
            if (v.reason != null) ...[const SizedBox(height: 10), RecordField(label: 'Reason', value: v.reason!)],
          ],
        ),
      );

  Widget _medicine(bool isDark, SharedMedicine m) {
    final String period;
    if (m.continuous) {
      period = m.startDate == null ? 'Ongoing' : 'Since ${_date(m.startDate)}';
    } else {
      period = _by([_date(m.startDate), _date(m.endDate)]).replaceAll(' · ', ' – ');
    }
    return RecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RecordCardHeader(
            icon: IosIcons.medication_outlined,
            title: _by([m.name, m.dosage]),
            subtitle: _by([m.times.join(', '), m.mealRelation]),
            trailing: RecordPill(m.active ? 'Taking' : 'Stopped', color: m.active ? DietUi.green : null),
          ),
          ..._fields([
            ('For', m.condition),
            ('Instructions', m.instructions),
            ('Prescribed by', m.doctor),
            ('Dates', period.isEmpty ? null : period),
          ]),
        ],
      ),
    );
  }

  Widget _note(bool isDark, SharedNote n) => RecordCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RecordCardHeader(
              icon: n.title == null && n.fileUrl == null ? IosIcons.notes_rounded : IosIcons.lightbulb_outline_rounded,
              title: n.title ?? 'Doctor note',
              subtitle: _by([_date(n.date), n.doctor, n.hospital]),
            ),
            if (n.text.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(n.text, style: DietUi.text(13, FontWeight.w400, DietUi.body(isDark), height: 1.45)),
            ],
            if (n.fileUrl != null) ...[
              const SizedBox(height: 12),
              RecordSecondaryButton(label: n.fileName ?? 'Open file', icon: IosIcons.open_in_new_rounded, onPressed: () => _openUrl(n.fileUrl!)),
            ],
          ],
        ),
      );

  Widget _diet(bool isDark, SharedDietPlan d) {
    final targets = _by([
      d.targetCalories == null ? null : '${_n(d.targetCalories!)} kcal',
      d.targetProteinG == null ? null : 'Protein ${_n(d.targetProteinG!)} g',
      d.targetCarbsG == null ? null : 'Carbs ${_n(d.targetCarbsG!)} g',
      d.targetFatG == null ? null : 'Fat ${_n(d.targetFatG!)} g',
    ]);
    final days = <int, List<SharedMeal>>{};
    for (final m in d.meals) {
      days.putIfAbsent(m.day, () => []).add(m);
    }
    return RecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RecordCardHeader(
            icon: IosIcons.restaurant_menu_outlined,
            title: d.name,
            subtitle: d.madeByPatient ? 'Made by the patient' : _by([d.doctor, d.hospital]),
            trailing: d.status == null ? null : RecordStatusPill(d.status!),
          ),
          ..._fields([
            ('For', d.condition),
            ('Diet', d.dietType),
            ('Dates', _by([_date(d.startDate), _date(d.endDate)]).replaceAll(' · ', ' – ')),
            ('Daily target', targets),
            ("Doctor's notes", d.doctorNotes),
          ]),
          if (d.foodsToPrefer.isNotEmpty) ...[
            const SizedBox(height: 12),
            _label(isDark, 'Prefer'),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final f in d.foodsToPrefer) RecordPill(f, color: DietUi.green)]),
          ],
          if (d.foodsToAvoid.isNotEmpty) ...[
            const SizedBox(height: 12),
            _label(isDark, 'Avoid'),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final f in d.foodsToAvoid) RecordPill(f, color: DietUi.red)]),
          ],
          if (days.isNotEmpty)
            Theme(
              data: ThemeData(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                iconColor: DietUi.blue,
                collapsedIconColor: DietUi.muted(isDark),
                title: Text('Meal plan · ${d.meals.length} ${d.meals.length == 1 ? 'meal' : 'meals'}',
                    style: DietUi.text(13, FontWeight.w600, DietUi.blue)),
                children: [
                  for (final day in (days.keys.toList()..sort())) ...[
                    if (days.length > 1) ...[_label(isDark, 'Day $day')],
                    ..._spaced([
                      for (final m in days[day]!)
                        RecordMedicineLine(
                          name: _by([m.food, m.quantity == null ? null : '${_n(m.quantity!)} ${m.unit ?? ''}'.trim()]),
                          detail: _by([m.slot, m.time, m.calories == null ? null : '${_n(m.calories!)} kcal']),
                        ),
                    ]),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _fitness(bool isDark) {
    final days = record.fitness;
    return RecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const RecordSectionTitle(icon: IosIcons.directions_walk_rounded, title: 'Synced from the phone'),
          for (var i = 0; i < days.length; i++) ...[
            if (i > 0) const RecordDivider() else const SizedBox(height: 10),
            Text(days[i].date == null ? 'Day' : DateFormat('EEE, d MMM yyyy').format(days[i].date!),
                style: DietUi.text(12.5, FontWeight.w600, RecordUi.ink(isDark))),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final m in _readings(days[i])) RecordPill(m)]),
          ],
        ],
      ),
    );
  }

  static List<String> _readings(SharedFitnessDay d) {
    String? some(num? v, String Function(num v) show) => v == null || v <= 0 ? null : show(v);
    return [
      some(d.steps, (v) => '${_count.format(v.round())} steps'),
      some(d.distanceKm, (v) => '${_n(v)} km'),
      some(d.sleepMinutes, (v) => 'Sleep ${v ~/ 60} h ${(v % 60).round()} m'),
      some(d.restingHeartRate, (v) => 'Resting HR ${_n(v)}'),
      some(d.heartRateAvg, (v) => 'Avg HR ${_n(v)}'),
      some(d.bloodOxygen, (v) => 'SpO2 ${_n(v)}%'),
      d.bloodPressure == null ? null : 'BP ${d.bloodPressure}',
      some(d.weightKg, (v) => 'Weight ${_n(v)} kg'),
      some(d.bloodGlucose, (v) => 'Glucose ${_n(v)} mg/dL'),
    ].whereType<String>().toList();
  }

  // ---------------------------------------------------------------- Helpers

  /// Each labelled value that is there, with space above.
  static List<Widget> _fields(List<(String, String?)> fields) => [
        for (final (label, value) in fields)
          if (value != null && value.trim().isNotEmpty) ...[const SizedBox(height: 12), RecordField(label: label, value: value)],
      ];

  static List<Widget> _spaced(List<Widget> lines) => [
        for (var i = 0; i < lines.length; i++) ...[if (i > 0) const SizedBox(height: 8), lines[i]],
      ];

  Widget _quiet(bool isDark, String text) => Text(text, style: DietUi.text(12.5, FontWeight.w400, DietUi.muted(isDark)));

  Widget _label(bool isDark, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: DietUi.text(11, FontWeight.w500, DietUi.muted(isDark))),
      );

  Widget _tile(bool isDark, String label, String value, {String? note}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(color: RecordUi.soft(isDark), borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: DietUi.text(10.5, FontWeight.w500, DietUi.muted(isDark))),
            const SizedBox(height: 1),
            Text(value, style: DietUi.text(13.5, FontWeight.w600, RecordUi.ink(isDark))),
            if (note != null) Text(note, style: DietUi.text(10, FontWeight.w400, DietUi.muted(isDark))),
          ],
        ),
      );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.url, required this.initials});

  final String? url;
  final String initials;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fallback = Container(
      alignment: Alignment.center,
      color: DietUi.blue.withValues(alpha: isDark ? 0.18 : 0.08),
      child: Text(initials, style: DietUi.text(20, FontWeight.w700, DietUi.blue)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 60,
        height: 60,
        child: url == null ? fallback : Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback),
      ),
    );
  }
}

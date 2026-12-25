import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:racerunner/models/app_settings.dart';
import 'package:racerunner/models/run_session.dart';
import 'package:racerunner/services/export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  RunSession run(int index) => RunSession(
    id: 'test-$index',
    date: DateTime(2026, 12, 25).subtract(Duration(days: index)),
    distance: index.isEven ? 3.25 : 2.50,
    targetDistance: 3.0,
    duration: 1200 + index,
  );

  test('generates an A4 history PDF with no runs', () async {
    final bytes = await ExportService().createReport(
      [],
      runnerName: 'Guest Runner',
    );
    expect(bytes.take(5).toList(), ascii.encode('%PDF-'));
    expect(bytes.length, greaterThan(1000));
  });

  test('generates a PDF for multiple pages and miles preferences', () async {
    final bytes = await ExportService().createReport(
      List.generate(75, run),
      settings: const AppSettings(useMiles: true),
      runnerName: 'Test Runner',
    );
    expect(bytes.take(5).toList(), ascii.encode('%PDF-'));
    expect(bytes.length, greaterThan(1000));
  });

  test(
    'unsupported script in optional runner name does not block export',
    () async {
      final bytes = await ExportService().createReport([
        run(0),
      ], runnerName: 'सौरव');
      expect(bytes.take(5).toList(), ascii.encode('%PDF-'));
    },
  );
}

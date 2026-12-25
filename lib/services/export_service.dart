import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/app_settings.dart';
import '../models/run_session.dart';
import '../utils/run_formatter.dart';

class ExportService {
  static final _ink = PdfColor.fromInt(0xFF0D0F12);
  static final _lime = PdfColor.fromInt(0xFFC6F432);
  static final _muted = PdfColor.fromInt(0xFF525B68);
  static final _pale = PdfColor.fromInt(0xFFF3F5F7);
  static final _border = PdfColor.fromInt(0xFFDDE2E7);
  static const _logoPath = 'assets/branding/racerunner_icon.png';

  String _two(int n) => n.toString().padLeft(2, '0');

  String _date(DateTime value) {
    final d = value.toLocal();
    return '${d.year}-${_two(d.month)}-${_two(d.day)}';
  }

  String _time(DateTime value) {
    final d = value.toLocal();
    return '${_two(d.hour)}:${_two(d.minute)}';
  }

  // Standard PDF fonts make offline export self-contained. If a name needs
  // other scripts, omit the optional name rather than corrupting its spelling.
  String? _printableName(String? value) {
    final name = value?.trim().replaceAll(RegExp(r'[\r\n\t]+'), ' ');
    if (name == null || name.isEmpty) return null;
    return name.runes.every((r) => r >= 32 && r <= 126) ? name : null;
  }

  pw.Widget _metric(String title, String value) => pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 13, vertical: 14),
    decoration: pw.BoxDecoration(
      color: _pale,
      border: pw.Border.all(color: _border, width: .7),
      borderRadius: pw.BorderRadius.circular(8),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(title, style: pw.TextStyle(color: _muted, fontSize: 9)),
        pw.SizedBox(height: 6),
        pw.Text(
          value,
          style: pw.TextStyle(
            color: _ink,
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    ),
  );

  pw.Widget _metricsRow(List<pw.Widget> items) => pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i != 0) pw.SizedBox(width: 8),
        pw.Expanded(child: items[i]),
      ],
    ],
  );

  /// Create an A4 report from the current local history snapshot. No cloud
  /// request, external font download, or account credentials are needed.
  Future<Uint8List> createReport(
    List<RunSession> runs, {
    AppSettings settings = const AppSettings(),
    String? runnerName,
  }) async {
    final sorted = List<RunSession>.of(runs)
      ..sort((a, b) => b.date.compareTo(a.date));
    final totalKm = sorted.fold<double>(0, (sum, r) => sum + r.distance);
    final totalSeconds = sorted.fold<int>(0, (sum, r) => sum + r.duration);
    final displayDistance = settings.displayDistance(totalKm);
    final unit = settings.distanceUnit;
    final goals = sorted.where((r) => r.targetAchieved).length;
    final averageSpeed = totalSeconds > 0
        ? displayDistance * 3600 / totalSeconds
        : 0.0;
    final generated = DateTime.now();
    final name = _printableName(runnerName);
    final logoData = await rootBundle.load(_logoPath);
    final logo = pw.MemoryImage(
      logoData.buffer.asUint8List(
        logoData.offsetInBytes,
        logoData.lengthInBytes,
      ),
    );
    final document = pw.Document(
      title: 'RaceRunner - Running Performance Report',
      author: 'RaceRunner',
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        maxPages: 1000,
        header: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 18),
          child: pw.Container(
            padding: const pw.EdgeInsets.all(15),
            decoration: pw.BoxDecoration(
              color: _ink,
              borderRadius: pw.BorderRadius.circular(9),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Image(logo, width: 54, height: 54),
                pw.SizedBox(width: 13),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'RaceRunner',
                        style: pw.TextStyle(
                          color: _lime,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 22,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Running Performance Report',
                        style: const pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 12),
                pw.Text(
                  _date(generated),
                  style: const pw.TextStyle(
                    color: PdfColors.grey300,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ),
        footer: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 12),
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Divider(color: _border, thickness: .7),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'RaceRunner | Local history snapshot',
                    style: pw.TextStyle(color: _muted, fontSize: 9),
                  ),
                  pw.Text(
                    'Page ${context.pageNumber} of ${context.pagesCount}',
                    style: pw.TextStyle(color: _muted, fontSize: 9),
                  ),
                ],
              ),
            ],
          ),
        ),
        build: (context) => [
          if (name != null) ...[
            pw.Text(
              name,
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: _ink,
              ),
            ),
            pw.SizedBox(height: 4),
          ],
          pw.Text(
            sorted.isEmpty
                ? 'All available running history'
                : 'History period: ${_date(sorted.last.date)} to ${_date(sorted.first.date)}',
            style: pw.TextStyle(color: _muted, fontSize: 10),
          ),
          pw.SizedBox(height: 17),
          pw.Text(
            'Performance overview',
            style: pw.TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          _metricsRow([
            _metric(
              'Total distance',
              '${displayDistance.toStringAsFixed(2)} $unit',
            ),
            _metric('Total runs', sorted.length.toString()),
            _metric('Total time', RunFormatter.formatDuration(totalSeconds)),
          ]),
          pw.SizedBox(height: 8),
          _metricsRow([
            _metric(
              'Average pace',
              '${RunFormatter.formatPace(totalSeconds, displayDistance)} /$unit',
            ),
            _metric(
              'Average speed',
              '${averageSpeed.toStringAsFixed(1)} ${settings.speedUnit}',
            ),
            _metric('Goals achieved', '$goals / ${sorted.length}'),
          ]),
          pw.SizedBox(height: 22),
          pw.Text(
            'Running history',
            style: pw.TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 7),
          pw.Text(
            'Newest first | Local date and time | Includes available unsynced runs',
            style: pw.TextStyle(color: _muted, fontSize: 9),
          ),
          pw.SizedBox(height: 10),
          if (sorted.isEmpty)
            pw.Container(
              color: _pale,
              padding: const pw.EdgeInsets.all(14),
              child: pw.Text('No completed runs yet.'),
            )
          else
            pw.TableHelper.fromTextArray(
              headers: [
                'Date / time',
                'Distance ($unit)',
                'Target ($unit)',
                'Duration',
                'Pace (/$unit)',
                'Goal',
              ],
              data: [
                for (final run in sorted)
                  [
                    '${_date(run.date)}\n${_time(run.date)}',
                    settings.displayDistance(run.distance).toStringAsFixed(2),
                    settings
                        .displayDistance(run.targetDistance)
                        .toStringAsFixed(2),
                    RunFormatter.formatDuration(run.duration),
                    RunFormatter.formatPace(
                      run.duration,
                      settings.displayDistance(run.distance),
                    ),
                    run.targetAchieved ? 'Reached' : 'Not reached',
                  ],
              ],
              border: null,
              headerDecoration: pw.BoxDecoration(color: _ink),
              headerStyle: const pw.TextStyle(
                color: PdfColors.white,
                fontSize: 9,
              ),
              cellStyle: pw.TextStyle(color: _ink, fontSize: 9),
              rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
              oddRowDecoration: pw.BoxDecoration(color: _pale),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 9,
              ),
              headerAlignment: pw.Alignment.centerLeft,
              cellAlignment: pw.Alignment.centerLeft,
              columnWidths: const {
                0: pw.FlexColumnWidth(1.65),
                1: pw.FlexColumnWidth(1.05),
                2: pw.FlexColumnWidth(1.05),
                3: pw.FlexColumnWidth(1.1),
                4: pw.FlexColumnWidth(1.1),
                5: pw.FlexColumnWidth(1.2),
              },
            ),
          pw.SizedBox(height: 14),
          pw.Text(
            'Distance, target, duration and pace are based on your recorded run summaries.',
            style: pw.TextStyle(color: _muted, fontSize: 9),
          ),
        ],
      ),
    );
    return document.save();
  }

  Future<void> exportRuns(
    List<RunSession> runs, {
    AppSettings settings = const AppSettings(),
    String? runnerName,
  }) async {
    final bytes = await createReport(
      runs,
      settings: settings,
      runnerName: runnerName,
    );
    await SharePlus.instance.share(
      ShareParams(
        title: 'RaceRunner report',
        files: [XFile.fromData(bytes, mimeType: 'application/pdf')],
        fileNameOverrides: ['racerunner_history_${_date(DateTime.now())}.pdf'],
      ),
    );
  }
}

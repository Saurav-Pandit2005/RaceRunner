import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import '../models/run_session.dart';

class ExportService {
  Future<void> exportRuns(List<RunSession> runs) async {
    final csv = StringBuffer(
      'Date,Distance (km),Target (km),Duration (seconds),Target achieved\r\n',
    );
    for (final run in runs) {
      csv.write(
        '${run.date.toIso8601String()},${run.distance},${run.targetDistance},${run.duration},${run.targetAchieved}\r\n',
      );
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            Uint8List.fromList(utf8.encode(csv.toString())),
            mimeType: 'text/csv',
          ),
        ],
        fileNameOverrides: ['racerunner_history.csv'],
      ),
    );
  }
}

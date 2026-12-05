import 'dart:io';

import 'package:intl/intl.dart';

import '../core/csv_encoder.dart';
import '../data/database_service.dart';
import '../data/models.dart';
import 'media_store_service.dart';

typedef ExportResult = ({int count, String displayPath});

abstract interface class ExportService {
  Future<ExportResult> exportCsv(DeviceOwner owner);
}

class CsvExportService implements ExportService {
  CsvExportService({
    required this._database,
    required this._mediaStore,
    required this._temporaryDirectory,
    this._clock = DateTime.now,
    this.pageSize = 200,
  });

  static const String exportDirectory = 'Feedbackly/Exports';

  static const List<String> header = [
    'Device Owner',
    'User Details',
    'Bug/Issue',
    'User Device',
    'Description and Media Links',
  ];

  final DatabaseService _database;
  final MediaStoreService _mediaStore;
  final Future<Directory> Function() _temporaryDirectory;
  final DateTime Function() _clock;
  final int pageSize;

  @override
  Future<ExportResult> exportCsv(DeviceOwner owner) async {
    final name =
        'feedback_${DateFormat('yyyyMMdd_HHmmss').format(_clock())}.csv';
    final workspace = await (await _temporaryDirectory()).createTemp('export');
    try {
      final file = File('${workspace.path}/$name');
      final sink = file.openWrite();
      var count = 0;
      try {
        sink.write(CsvEncoder.byteOrderMark);
        sink.write('${CsvEncoder.encodeRow(header)}${CsvEncoder.lineBreak}');
        FeedbackEntry? cursor;
        while (true) {
          final page = await _database.feedbackPage(
            owner.uid,
            after: cursor,
            limit: pageSize,
          );
          for (final entry in page) {
            sink.write(
              '${CsvEncoder.encodeRow(row(owner, entry))}${CsvEncoder.lineBreak}',
            );
          }
          count += page.length;
          if (page.length < pageSize) break;
          cursor = page.last;
          await sink.flush();
        }
      } finally {
        await sink.close();
      }
      final saved = await _mediaStore.saveToDownloads(
        sourcePath: file.path,
        fileName: name,
        mimeType: 'text/csv',
        directory: exportDirectory,
      );
      return (count: count, displayPath: saved.displayPath);
    } finally {
      // The plaintext temp copy contains personal data.
      await workspace.delete(recursive: true);
    }
  }

  static List<String> row(DeviceOwner owner, FeedbackEntry entry) {
    final links = entry.media.isEmpty
        ? 'Media: none'
        : 'Media:\n${entry.media.map((m) => m.displayPath).join('\n')}';
    return [
      '${owner.name} <${owner.email}>',
      'Name: ${entry.submitter.name}\n'
          'Email: ${entry.submitter.email}\n'
          'Contact: ${entry.submitter.contact}',
      '${entry.bug.title}\n'
          'Category: ${entry.bug.category.label}\n'
          'Severity: ${entry.bug.severity.label}\n'
          'Submitted: ${DateFormat('yyyy-MM-dd HH:mm').format(entry.createdAt)}',
      entry.bug.userDevice,
      '${entry.bug.description}\n\n$links',
    ];
  }
}

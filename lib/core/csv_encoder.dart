/// RFC 4180 CSV encoding with spreadsheet formula-injection protection.
///
/// Feedback text is typed by untrusted people and the file is opened by the
/// owner in Excel/Sheets, so a cell such as `=HYPERLINK(...)` must stay text.
abstract final class CsvEncoder {
  /// Makes Excel read the file as UTF-8.
  static const String byteOrderMark = '﻿';

  static const String lineBreak = '\r\n';

  static final RegExp _formulaStart = RegExp(r'^[=+\-@\t\r]');

  static String encodeRow(List<String> cells) =>
      cells.map(_encodeCell).join(',');

  static String _encodeCell(String value) {
    final safe = _formulaStart.hasMatch(value) ? "'$value" : value;
    return '"${safe.replaceAll('"', '""')}"';
  }
}

import 'package:intl/intl.dart';

/// Utilities for storing timestamps in UTC and displaying in local time.
abstract final class DateFormatter {
  /// Formats a UTC or local [DateTime] into local date & time (e.g. "30 Nov 2026, 08:15 PM").
  static String formatLocalDateTime(DateTime dt) {
    final local = dt.toLocal();
    return DateFormat('dd MMM yyyy, hh:mm a').format(local);
  }

  /// Formats a UTC or local [DateTime] into local time only (e.g. "08:15 PM").
  static String formatLocalTime(DateTime dt) {
    final local = dt.toLocal();
    return DateFormat('hh:mm a').format(local);
  }

  /// Parses an ISO-8601 UTC string from Supabase and converts to local [DateTime].
  static DateTime parseUtcToLocal(String isoString) =>
      DateTime.parse(isoString).toLocal();
}

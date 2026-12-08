import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/l10n/gen/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  Fmt get fmt => Fmt(AppLocalizations.of(this));
}

/// Every number, size, duration and date the screens show goes through here,
/// so every language gets its own digits and words in one place.
///
/// Times are shown in the device's time zone. Stored instants are UTC; the
/// conversion happens here and nowhere else.
class Fmt {
  Fmt(this._l10n) : _locale = _l10n.localeName;

  final AppLocalizations _l10n;
  final String _locale;

  String integer(int value) =>
      NumberFormat.decimalPattern(_locale).format(value);

  String _decimal(double value, {required int digits}) {
    final pattern = digits == 0 ? '#,##0' : '#,##0.${'#' * digits}';
    return NumberFormat(pattern, _locale).format(value);
  }

  /// A number with at most one decimal.
  String decimal(double value) => _decimal(value, digits: 1);

  /// A digit of the PIN pad in the language's own numerals.
  String digit(int value) => NumberFormat('0', _locale).format(value);

  String percent(int value) => _l10n.percentValue(integer(value));

  /// A size in binary units, with as many decimals as are worth reading.
  String bytes(int bytes) {
    if (bytes < ByteUnits.kib) return _l10n.sizeBytes(integer(bytes));
    if (bytes < ByteUnits.mib) {
      return _l10n.sizeKb(_scaled(bytes / ByteUnits.kib));
    }
    if (bytes < ByteUnits.gib) {
      return _l10n.sizeMb(_scaled(bytes / ByteUnits.mib));
    }
    return _l10n.sizeGb(_scaled(bytes / ByteUnits.gib, generous: true));
  }

  String _scaled(double value, {bool generous = false}) {
    if (value >= 100) return _decimal(value, digits: 0);
    if (value >= 10) return _decimal(value, digits: generous ? 1 : 0);
    return _decimal(value, digits: generous ? 2 : 1);
  }

  /// A length of time in words. Never negative.
  String duration(Duration value) {
    final total = value.isNegative ? 0 : value.inSeconds;
    final hours = total ~/ 3600;
    final minutes = total % 3600 ~/ 60;
    final seconds = total % 60;
    if (hours > 0) {
      return _l10n.durationHoursMinutes(integer(hours), integer(minutes));
    }
    if (minutes > 0) {
      return seconds == 0
          ? _l10n.durationMinutes(integer(minutes))
          : _l10n.durationMinutesSeconds(integer(minutes), integer(seconds));
    }
    return _l10n.durationSeconds(integer(seconds));
  }

  String hours(double value) => _l10n.hoursValue(_decimal(value, digits: 1));

  String time(DateTime instant) =>
      DateFormat.Hm(_locale).format(instant.toLocal());

  String timeWithSeconds(DateTime instant) =>
      DateFormat.Hms(_locale).format(instant.toLocal());

  String dateTime(DateTime instant) =>
      DateFormat.MMMd(_locale).add_Hm().format(instant.toLocal());

  /// The heading of one day in a list: today, yesterday, or the date.
  String day(DateTime localDay, DateTime now) {
    final today = CalendarDay.dayOf(now.toLocal());
    final difference = today.difference(CalendarDay.dayOf(localDay)).inHours;
    // A day is 23 to 25 hours long where clocks change.
    if (difference.abs() < 12) return _l10n.galleryToday;
    if (difference > 0 && difference < 36) return _l10n.galleryYesterday;
    return DateFormat.MMMMEEEEd(_locale).format(localDay);
  }
}

/// Calendar days in the device's time zone.
abstract final class CalendarDay {
  static DateTime dayOf(DateTime local) =>
      DateTime(local.year, local.month, local.day);
}

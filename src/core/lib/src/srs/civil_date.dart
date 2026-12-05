import 'package:meta/meta.dart';

import '../errors/domain_error.dart';

/// Timezone-independent local civil calendar date (YYYY-MM-DD).
/// Human study days, streaks, and FSRS due dates use this rather than raw UTC
/// so day rollovers match the learner's local midnight even across DST changes.
@immutable
class CivilDate implements Comparable<CivilDate> {
  factory CivilDate(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > _daysInMonth(year, month)) {
      throw DomainError('INVALID_CIVIL_DATE', <String, Object?>{
        'year': year,
        'month': month,
        'day': day,
      });
    }
    return CivilDate._(year, month, day);
  }

  const CivilDate._(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  static final RegExp _isoPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  static CivilDate parse(String iso) {
    final match = _isoPattern.firstMatch(iso.trim());
    if (match == null) {
      throw DomainError('INVALID_CIVIL_DATE', <String, Object?>{'value': iso});
    }
    return CivilDate(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  factory CivilDate.fromLocalDateTime(DateTime local) {
    return CivilDate(local.year, local.month, local.day);
  }

  /// ISO weekday: 1 = Monday .. 7 = Sunday.
  int get weekday => DateTime.utc(year, month, day).weekday;

  CivilDate addDays(int days) {
    // Using UTC noon arithmetic avoids any host-OS DST offset shift.
    final shifted =
        DateTime.utc(year, month, day, 12).add(Duration(days: days));
    return CivilDate._(shifted.year, shifted.month, shifted.day);
  }

  int daysSince(CivilDate other) {
    final a = DateTime.utc(year, month, day, 12);
    final b = DateTime.utc(other.year, other.month, other.day, 12);
    return a.difference(b).inDays;
  }

  String toIsoDate() {
    final y = year.toString().padLeft(4, '0');
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  int compareTo(CivilDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  bool operator <(CivilDate other) => compareTo(other) < 0;
  bool operator <=(CivilDate other) => compareTo(other) <= 0;
  bool operator >(CivilDate other) => compareTo(other) > 0;
  bool operator >=(CivilDate other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      other is CivilDate &&
      year == other.year &&
      month == other.month &&
      day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIsoDate();

  static int _daysInMonth(int year, int month) {
    const lengths = <int>[0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (month == 2 && _isLeapYear(year)) {
      return 29;
    }
    return lengths[month];
  }

  static bool _isLeapYear(int year) =>
      (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
}

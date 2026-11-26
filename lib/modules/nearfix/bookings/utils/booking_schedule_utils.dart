/// Clock abstraction to allow deterministic testing of 24-hour response
/// deadlines and simulated time advancement without waiting.
class BookingClock {
  static DateTime Function() _nowProvider = DateTime.now;

  /// Returns current simulated or real time.
  static DateTime now() => _nowProvider();

  /// Sets a fixed custom time for testing.
  static void setCustomTime(DateTime time) {
    _nowProvider = () => time;
  }

  /// Sets a dynamic custom time provider for testing.
  static void setCustomTimeProvider(DateTime Function() provider) {
    _nowProvider = provider;
  }

  /// Resets clock back to real system time.
  static void reset() {
    _nowProvider = DateTime.now;
  }
}

/// Utilities for parsing scheduled booking start times and calculating
/// 24-hour response deadlines based on whichever occurs first:
/// - Request creation time + 24 hours
/// - Scheduled service start time
class BookingScheduleUtils {
  BookingScheduleUtils._();

  /// Parses the starting time from a scheduled date and timeSlot string.
  /// Handles slots such as:
  /// - '09:00 AM – 11:00 AM'
  /// - '10:00 AM – 12:00 PM'
  /// - '02:00 PM – 04:00 PM'
  /// - '04:00 PM – 06:00 PM'
  /// - '11:00 AM – 01:00 PM'
  static DateTime parseScheduledStartTime(DateTime scheduledDate, String timeSlot) {
    try {
      final parts = timeSlot.split(RegExp(r'[–\-]'));
      final startPart = parts.first.trim(); // e.g. "10:00 AM"
      final timeAndPeriod = startPart.split(' ');
      final timeStr = timeAndPeriod[0];
      final period = timeAndPeriod.length > 1 ? timeAndPeriod[1].toUpperCase() : 'AM';
      final hourMinute = timeStr.split(':');
      int hour = int.parse(hourMinute[0]);
      final int minute = hourMinute.length > 1 ? int.parse(hourMinute[1]) : 0;

      if (period == 'PM' && hour < 12) {
        hour += 12;
      } else if (period == 'AM' && hour == 12) {
        hour = 0;
      }

      return DateTime(
        scheduledDate.year,
        scheduledDate.month,
        scheduledDate.day,
        hour,
        minute,
      );
    } catch (_) {
      // Fallback: 10:00 AM on scheduled date
      return DateTime(
        scheduledDate.year,
        scheduledDate.month,
        scheduledDate.day,
        10,
        0,
      );
    }
  }

  /// Checks if the scheduled service start time is in the future.
  static bool isScheduledInFuture(
    DateTime scheduledDate,
    String timeSlot, [
    DateTime? now,
  ]) {
    final current = now ?? BookingClock.now();
    final start = parseScheduledStartTime(scheduledDate, timeSlot);
    return start.isAfter(current);
  }

  /// Calculates the request expiry deadline using whichever occurs first:
  /// - Request creation time plus 24 hours.
  /// - Scheduled service start time.
  static DateTime calculateExpiryDeadline(
    DateTime createdAt,
    DateTime scheduledDate,
    String timeSlot,
  ) {
    final scheduledStart = parseScheduledStartTime(scheduledDate, timeSlot);
    final deadline24h = createdAt.add(const Duration(hours: 24));
    return scheduledStart.isBefore(deadline24h) ? scheduledStart : deadline24h;
  }
}

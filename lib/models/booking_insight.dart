// Resultado del análisis de reservas que produce el Isolate de BookingInsightService.
class BookingInsight {
  final int scheduled;
  final int confirmed;
  final int cancelled;
  final int expired;
  final int pending;

  final double confirmRate;
  final double platformConfirmRate;

  final double avgHoursToConfirm;
  final double medianHoursToConfirm;
  final double platformAvgHoursToConfirm;

  // Histograma de lead-time a confirmación: [<1h, 1-6h, 6-24h, >24h].
  final List<int> leadTimeBuckets;

  // Reservas por día de semana (0 = lunes ... 6 = domingo).
  final List<int> weekdayCounts;

  final double trendCurrent;
  final double trendPrevious;

  final int riskCount;
  final String headline;

  const BookingInsight({
    required this.scheduled,
    required this.confirmed,
    required this.cancelled,
    required this.expired,
    required this.pending,
    required this.confirmRate,
    required this.platformConfirmRate,
    required this.avgHoursToConfirm,
    required this.medianHoursToConfirm,
    required this.platformAvgHoursToConfirm,
    required this.leadTimeBuckets,
    required this.weekdayCounts,
    required this.trendCurrent,
    required this.trendPrevious,
    required this.riskCount,
    required this.headline,
  });

  bool get isEmpty => scheduled == 0;

  factory BookingInsight.fromComputed(Map<String, dynamic> m) {
    double d(String k) => (m[k] as num?)?.toDouble() ?? 0.0;
    int i(String k) => (m[k] as num?)?.toInt() ?? 0;
    return BookingInsight(
      scheduled: i('scheduled'),
      confirmed: i('confirmed'),
      cancelled: i('cancelled'),
      expired: i('expired'),
      pending: i('pending'),
      confirmRate: d('confirmRate'),
      platformConfirmRate: d('platformConfirmRate'),
      avgHoursToConfirm: d('avgHoursToConfirm'),
      medianHoursToConfirm: d('medianHoursToConfirm'),
      platformAvgHoursToConfirm: d('platformAvgHoursToConfirm'),
      leadTimeBuckets: List<int>.from(
          (m['leadTimeBuckets'] as List?)?.map((e) => (e as num).toInt()) ??
              const [0, 0, 0, 0]),
      weekdayCounts: List<int>.from(
          (m['weekdayCounts'] as List?)?.map((e) => (e as num).toInt()) ??
              const [0, 0, 0, 0, 0, 0, 0]),
      trendCurrent: d('trendCurrent'),
      trendPrevious: d('trendPrevious'),
      riskCount: i('riskCount'),
      headline: (m['headline'] as String?) ?? '',
    );
  }
}

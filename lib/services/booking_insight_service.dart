import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/booking_insight.dart';

// Isolate de larga duración que agrega el historial de reservas fuera del
// hilo de UI y publica el BookingInsight por un Stream broadcast.
class BookingInsightService {
  static final BookingInsightService instance =
      BookingInsightService._internal();
  factory BookingInsightService() => instance;
  BookingInsightService._internal();

  Isolate? _isolate;
  SendPort? _toIsolate;
  ReceivePort? _fromIsolate;
  bool _starting = false;
  Completer<void>? _ready;

  final StreamController<BookingInsight> _controller =
      StreamController<BookingInsight>.broadcast();
  Stream<BookingInsight> get insightStream => _controller.stream;

  Future<void> _ensureIsolate() async {
    if (_toIsolate != null) return;
    if (_starting) return _ready!.future;
    _starting = true;
    _ready = Completer<void>();

    _fromIsolate = ReceivePort();
    _isolate = await Isolate.spawn(_isolateEntry, _fromIsolate!.sendPort);

    _fromIsolate!.listen((message) {
      if (message is SendPort) {
        _toIsolate = message;
        if (!(_ready?.isCompleted ?? true)) _ready!.complete();
      } else if (message is Map) {
        _controller.add(
          BookingInsight.fromComputed(Map<String, dynamic>.from(message)),
        );
      }
    });

    await _ready!.future;
  }

  Future<void> refresh(String userId) async {
    await _ensureIsolate();

    final cacheKey = "insight_payload_$userId";
    Map<String, dynamic>? payload = await _fetchFromNetwork(userId);

    if (payload != null) {
      await _persist(cacheKey, payload);
    } else {
      payload = await _readPersisted(cacheKey);
    }

    if (payload == null) return;
    _toIsolate!.send(payload);
  }

  Future<Map<String, dynamic>?> _fetchFromNetwork(String userId) async {
    final url = Uri.parse(
      "${ApiConfig.analyticsUrl}/analytics/reports/booking-insight/$userId",
    );
    try {
      final resp = await http.get(url).timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        return jsonDecode(resp.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<void> _persist(String key, Map<String, dynamic> payload) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(payload));
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> _readPersisted(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> dispose() async {
    _fromIsolate?.close();
    _isolate?.kill(priority: Isolate.immediate);
    await _controller.close();
  }

  static void _isolateEntry(SendPort toMain) {
    final port = ReceivePort();
    toMain.send(port.sendPort);

    port.listen((message) {
      if (message is Map) {
        final result = _computeInsight(Map<String, dynamic>.from(message));
        toMain.send(result);
      }
    });
  }

  static Map<String, dynamic> _computeInsight(Map<String, dynamic> payload) {
    final sessions = (payload['sessions'] as List?) ?? const [];
    final benchmark =
        (payload['benchmark'] as Map?)?.cast<String, dynamic>() ?? const {};

    int scheduled = sessions.length;
    int confirmed = 0, cancelled = 0, expired = 0, pending = 0;
    final List<double> confirmHours = [];
    final List<int> leadBuckets = [0, 0, 0, 0];
    final List<int> weekday = [0, 0, 0, 0, 0, 0, 0];
    final now = DateTime.now().toUtc();
    int riskCount = 0;

    final last7Start = now.subtract(const Duration(days: 7));
    final prev7Start = now.subtract(const Duration(days: 14));
    int last7Total = 0, last7Confirmed = 0, prev7Total = 0, prev7Confirmed = 0;

    for (final raw in sessions) {
      final s = (raw as Map).cast<String, dynamic>();
      final status = s['status'] as String? ?? 'pending';
      final schedTs = DateTime.tryParse(s['scheduled_ts'] as String? ?? '')
          ?.toUtc();
      final hours = (s['hours_to_outcome'] as num?)?.toDouble();

      switch (status) {
        case 'confirmed':
          confirmed++;
          break;
        case 'cancelled':
          cancelled++;
          break;
        case 'expired':
          expired++;
          break;
        default:
          pending++;
      }

      if (status == 'confirmed' && hours != null) {
        confirmHours.add(hours);
        if (hours < 1) {
          leadBuckets[0]++;
        } else if (hours < 6) {
          leadBuckets[1]++;
        } else if (hours < 24) {
          leadBuckets[2]++;
        } else {
          leadBuckets[3]++;
        }
      }

      if (schedTs != null) {
        weekday[(schedTs.weekday - 1).clamp(0, 6)]++;

        if (schedTs.isAfter(last7Start)) {
          last7Total++;
          if (status == 'confirmed') last7Confirmed++;
        } else if (schedTs.isAfter(prev7Start)) {
          prev7Total++;
          if (status == 'confirmed') prev7Confirmed++;
        }

        if (status == 'pending' &&
            now.difference(schedTs) > const Duration(hours: 24)) {
          riskCount++;
        }
      }
    }

    final confirmRate = scheduled > 0 ? confirmed / scheduled : 0.0;
    final avgHours = confirmHours.isNotEmpty
        ? confirmHours.reduce((a, b) => a + b) / confirmHours.length
        : 0.0;
    final medianHours = _median(confirmHours);
    final trendCurrent = last7Total > 0 ? last7Confirmed / last7Total : 0.0;
    final trendPrevious = prev7Total > 0 ? prev7Confirmed / prev7Total : 0.0;

    final platformConfirmRate =
        (benchmark['platform_confirm_rate'] as num?)?.toDouble() ?? 0.0;
    final platformAvgHours =
        (benchmark['platform_avg_hours_to_confirm'] as num?)?.toDouble() ?? 0.0;

    final headline = _buildHeadline(
      scheduled: scheduled,
      confirmRate: confirmRate,
      platformConfirmRate: platformConfirmRate,
      medianHours: medianHours,
      riskCount: riskCount,
      trendCurrent: trendCurrent,
      trendPrevious: trendPrevious,
    );

    return {
      'scheduled': scheduled,
      'confirmed': confirmed,
      'cancelled': cancelled,
      'expired': expired,
      'pending': pending,
      'confirmRate': confirmRate,
      'platformConfirmRate': platformConfirmRate,
      'avgHoursToConfirm': avgHours,
      'medianHoursToConfirm': medianHours,
      'platformAvgHoursToConfirm': platformAvgHours,
      'leadTimeBuckets': leadBuckets,
      'weekdayCounts': weekday,
      'trendCurrent': trendCurrent,
      'trendPrevious': trendPrevious,
      'riskCount': riskCount,
      'headline': headline,
    };
  }

  static double _median(List<double> xs) {
    if (xs.isEmpty) return 0.0;
    final sorted = List<double>.from(xs)..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid];
    return (sorted[mid - 1] + sorted[mid]) / 2;
  }

  static String _buildHeadline({
    required int scheduled,
    required double confirmRate,
    required double platformConfirmRate,
    required double medianHours,
    required int riskCount,
    required double trendCurrent,
    required double trendPrevious,
  }) {
    if (scheduled == 0) {
      return 'Aún no tienes reservas suficientes para analizar tu patrón.';
    }

    final pct = (confirmRate * 100).round();
    final plat = (platformConfirmRate * 100).round();
    final buffer = StringBuffer('Confirmas el $pct% de tus reservas');
    if (platformConfirmRate > 0) {
      buffer.write(' (plataforma: $plat%).');
    } else {
      buffer.write('.');
    }

    if (riskCount > 0) {
      buffer.write(
        ' Tienes $riskCount sin confirmar hace +24h: confírmalas antes de '
        'que venzan.',
      );
    } else if (medianHours > 24) {
      buffer.write(
        ' Sueles tardar ${medianHours.round()}h en confirmar; hazlo antes '
        'para no arriesgar vencimientos.',
      );
    } else if (trendCurrent > trendPrevious && trendPrevious > 0) {
      buffer.write(' Tu tasa de confirmación va mejorando esta semana.');
    }

    return buffer.toString();
  }
}

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:g45_flutter/services/conection_service.dart';
import 'package:g45_flutter/services/detail_cache_service.dart';
import 'package:g45_flutter/widgets/gradient_background.dart';

class ReservationHistoryDetailPage extends StatefulWidget {
  final String sessionId;
  final Map<String, dynamic> initialData;
  final bool isTutor;

  const ReservationHistoryDetailPage({
    super.key,
    required this.sessionId,
    required this.initialData,
    required this.isTutor,
  });

  @override
  State<ReservationHistoryDetailPage> createState() =>
      _ReservationHistoryDetailPageState();
}

class _ReservationHistoryDetailPageState
    extends State<ReservationHistoryDetailPage> {
  late Map<String, dynamic> _data;
  double? _tutorRating;
  int _tutorReviews = 0;
  bool _loading = true;

  bool _isOffline = false;
  StreamSubscription<bool>? _connSub;

  @override
  void initState() {
    super.initState();

    // Render inmediato: LRU si ya lo abrimos antes, si no la data que venía en la lista. Así la pantalla nunca arranca en blanco.
    _data = DetailCacheService().get(widget.sessionId) ?? widget.initialData;

    _isOffline = !ConnectionService().hasConnection;
    _connSub = ConnectionService().connectionStream.listen((online) {
      if (mounted) setState(() => _isOffline = !online);
    });

    _load();
  }

  @override
  void dispose() {
    _connSub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final db = FirebaseFirestore.instance;
    final tutorId = (_data["tutor"]?["id"] ?? "") as String;

    try {
      // Cargas en paralelo (no dependen entre sí): detalle de la sesión + reseñas del tutor para resumir su calificación.
      final results = await Future.wait([
        _loadSession(db),
        _loadTutorReviews(db, tutorId),
      ]);

      final session = results[0] as Map<String, dynamic>?;
      final reviews = results[1] as List<QueryDocumentSnapshot>;

      if (session != null) {
        _data = session;
        DetailCacheService().put(widget.sessionId, session);
      }

      if (reviews.isNotEmpty) {
        final ratings = reviews
            .map(
              (d) => ((d.data() as Map)["rating"] as num?)?.toDouble() ?? 0.0,
            )
            .toList();
        _tutorReviews = ratings.length;
        _tutorRating = ratings.reduce((a, b) => a + b) / ratings.length;
      }
    } catch (_) {
      // Sin conexión o error: nos quedamos con lo que ya está en pantalla.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Cache-first: intenta el servidor y, si no hay red, cae a la copia que Firestore guarda en disco (persistencia offline).
  Future<Map<String, dynamic>?> _loadSession(FirebaseFirestore db) async {
    final ref = db.collection("sessions").doc(widget.sessionId);
    try {
      final fresh = await ref.get(const GetOptions(source: Source.server));
      return fresh.data();
    } catch (_) {
      final cached = await ref.get(const GetOptions(source: Source.cache));
      return cached.data();
    }
  }

  Future<List<QueryDocumentSnapshot>> _loadTutorReviews(
    FirebaseFirestore db,
    String tutorId,
  ) async {
    if (tutorId.isEmpty) return [];
    final snap = await db
        .collection("reviews")
        .where("tutorId", isEqualTo: tutorId)
        .get();
    return snap.docs;
  }

  DateTime? _asDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final other = widget.isTutor ? _data["student"] : _data["tutor"];

    final roleLabel = widget.isTutor ? "ESTUDIANTE" : "TUTOR";

    final scheduledAt = _asDate(_data["scheduledAt"]);
    final createdAt = _asDate(_data["createdAt"]);
    final status = (_data["status"] ?? "") as String;
    final skillLabel = (_data["skill"]?["label"] ?? "") as String;
    final price = _data["price"];
    final imageUrl = other?["profileImageUrl"] as String?;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text("Detalle de Reserva"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              if (_isOffline)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  color: Colors.orange.shade700,
                  child: const Row(
                    children: [
                      Icon(Icons.cloud_off, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Sin conexión – mostrando datos guardados",
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_loading) const LinearProgressIndicator(minHeight: 2),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 55,
                        backgroundImage: imageUrl != null
                            ? CachedNetworkImageProvider(imageUrl)
                            : null,
                        child: imageUrl == null
                            ? const Icon(Icons.person, size: 55)
                            : null,
                      ),

                      const SizedBox(height: 14),

                      Text(
                        other?["name"] ?? "—",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        roleLabel,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 13,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 16),

                      _statusBadge(status),

                      const SizedBox(height: 20),

                      _infoCard([
                        if (skillLabel.isNotEmpty)
                          _infoRow(Icons.menu_book, "Materia", skillLabel),
                        if (scheduledAt != null)
                          _infoRow(
                            Icons.event,
                            "Fecha",
                            "${scheduledAt.day}/${scheduledAt.month}/${scheduledAt.year}",
                          ),
                        if (scheduledAt != null)
                          _infoRow(
                            Icons.schedule,
                            "Hora",
                            "${scheduledAt.hour}:${scheduledAt.minute.toString().padLeft(2, '0')}",
                          ),
                        if (price != null)
                          _infoRow(Icons.payments, "Precio", "\$$price"),
                        if (createdAt != null)
                          _infoRow(
                            Icons.history,
                            "Agendada el",
                            "${createdAt.day}/${createdAt.month}/${createdAt.year}",
                          ),
                        if (_tutorRating != null)
                          _infoRow(
                            Icons.star,
                            "Calificación del tutor",
                            "${_tutorRating!.toStringAsFixed(1)}  ($_tutorReviews reseñas)",
                          ),
                      ]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case "confirmada":
      case "concluida":
        color = Colors.green;
        break;
      case "cancelada":
        color = Colors.redAccent;
        break;
      case "vencida":
        color = Colors.grey;
        break;
      default:
        color = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.isEmpty ? "—" : status,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
    );
  }

  Widget _infoCard(List<Widget> rows) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0B122B),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.blue.withOpacity(0.25), blurRadius: 18),
        ],
      ),
      child: Column(children: rows),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.white54, size: 20),
          const SizedBox(width: 14),
          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 15),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

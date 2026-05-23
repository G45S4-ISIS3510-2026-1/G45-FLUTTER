import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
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

    // Render inmediato: LRU si habia sido abierto, si no la data que venía en la lista. Así la pantalla no arranca en blanco.
    _data = DetailCacheService().get(widget.sessionId) ?? widget.initialData;

    _isOffline = !ConnectionService().hasConnection;
    _connSub = ConnectionService().connectionStream.listen((online) {
      if (mounted) setState(() => _isOffline = !online);
    });
  }

  @override
  void dispose() {
    _connSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final other = widget.isTutor ? _data["student"] : _data["tutor"];

    final roleLabel = widget.isTutor ? "ESTUDIANTE" : "TUTOR";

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
                        _infoRow(Icons.book, "Materia", skillLabel),
                        _infoRow(
                          Icons.attach_money,
                          "Precio",
                          price != null ? "\$$price" : "—",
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

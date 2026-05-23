import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:g45_flutter/services/conection_service.dart';
import 'package:g45_flutter/services/detail_cache_service.dart';

class PqrDetailPage extends StatefulWidget {
  final Map<String, dynamic> pqr;

  const PqrDetailPage({super.key, required this.pqr});

  @override
  State<PqrDetailPage> createState() => _PqrDetailPageState();
}

class _PqrDetailPageState extends State<PqrDetailPage> {
  bool _isOffline = false;
  StreamSubscription<bool>? _connSub;

  // Sesión relacionada (si la PQR vino de una tutoría).
  Map<String, dynamic>? _relatedSession;
  bool _loadingRelated = false;

  @override
  void initState() {
    super.initState();

    _isOffline = !ConnectionService().hasConnection;
    _connSub = ConnectionService().connectionStream.listen((online) {
      if (mounted) setState(() => _isOffline = !online);
    });

    final sessionId = widget.pqr["relatedIncident"];
    if (sessionId != null && sessionId.toString().isNotEmpty) {
      _loadRelatedSession(sessionId.toString());
    }
  }

  @override
  void dispose() {
    _connSub?.cancel();
    super.dispose();
  }

  Future<void> _loadRelatedSession(String sessionId) async {
    setState(() => _loadingRelated = true);

    // LRU primero (puede haberse abierto desde el historial de reservas).
    final cached = DetailCacheService().get(sessionId);
    if (cached != null) {
      setState(() {
        _relatedSession = cached;
        _loadingRelated = false;
      });
      return;
    }

    final ref = FirebaseFirestore.instance
        .collection("sessions")
        .doc(sessionId);
    try {
      Map<String, dynamic>? data;
      try {
        data = (await ref.get(const GetOptions(source: Source.server))).data();
      } catch (_) {
        data = (await ref.get(const GetOptions(source: Source.cache))).data();
      }

      if (data != null) {
        DetailCacheService().put(sessionId, data);
      }

      if (mounted) {
        setState(() {
          _relatedSession = data;
          _loadingRelated = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingRelated = false);
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case "resuelto":
        return Colors.green;
      case "rechazado":
        return Colors.red;
      case "pendiente":
        return Colors.orange;
      default:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = (widget.pqr["type"] ?? "PQR") as String;
    final description = (widget.pqr["description"] ?? "") as String;
    final status = (widget.pqr["status"] ?? "Pendiente") as String;
    final topic = (widget.pqr["topic"] ?? "") as String;
    final createdAt = DateTime.tryParse(
      widget.pqr["createdAt"]?.toString() ?? "",
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0D1B2A),

      body: SafeArea(child: Column()),
    );
  }

  Widget _relatedSessionCard(Map<String, dynamic> session) {
    final skill = (session["skill"]?["label"] ?? "") as String;

    final raw = session["scheduledAt"];
    DateTime? date;
    if (raw is Timestamp) {
      date = raw.toDate();
    } else if (raw is String) {
      date = DateTime.tryParse(raw);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF091235),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.link, color: Colors.white54),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Tutoría relacionada",
                  style: TextStyle(color: Colors.white54, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  skill.isEmpty ? "Sesión" : skill,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (date != null)
            Text(
              "${date.day}/${date.month}/${date.year}",
              style: const TextStyle(color: Colors.white),
            ),
        ],
      ),
    );
  }
}

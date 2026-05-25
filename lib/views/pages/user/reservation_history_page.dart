import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:g45_flutter/services/analytics_service.dart';
import 'package:g45_flutter/services/conection_service.dart';
import 'package:provider/provider.dart';

import 'package:g45_flutter/viewmodels/auth_viewmodel.dart';

import 'package:g45_flutter/widgets/reservation/reservation_history_list.dart';

class ReservationHistoryPage extends StatefulWidget {
  const ReservationHistoryPage({super.key});

  @override
  State<ReservationHistoryPage> createState() => _ReservationHistoryPageState();
}

class _ReservationHistoryPageState extends State<ReservationHistoryPage> {
  bool isTutor = false;
  DateTime? historyStartTime;
  List<QueryDocumentSnapshot> _docs = [];
  bool _isLoading = true;
  String? _statusMessage;

  Future<void> _loadSessions() async {
    final user = AuthViewModel.instance.userCache;
    if (user == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _statusMessage = 'No hay usuario disponible';
        });
      }
      return;
    }

    final field = isTutor ? 'tutor.id' : 'student.id';
    final query = FirebaseFirestore.instance
        .collection('sessions')
        .where(field, isEqualTo: user.id);

    // Anti-pattern: esperar al servidor antes de renderizar la pantalla.
    // Estrategia: usar primero la copia local de Firestore y solo refrescar desde red si hay conexión.
    setState(() {
      _isLoading = _docs.isEmpty;
      _statusMessage = null;
    });

    try {
      if (!ConnectionService().hasConnection) {
        final cached = await query.get(const GetOptions(source: Source.cache));
        if (cached.docs.isNotEmpty) {
          if (mounted) {
            setState(() {
              _docs = cached.docs;
              _isLoading = false;
              _statusMessage = 'Mostrando datos guardados';
            });
          }
          return;
        }

        throw Exception('Sin conexión a internet');
      }

      final cached = await query.get(const GetOptions(source: Source.cache));
      if (cached.docs.isNotEmpty) {
        if (mounted) {
          setState(() {
            _docs = cached.docs;
            _isLoading = false;
          });
        }
      }

      final server = await query.get(const GetOptions(source: Source.server));
      if (mounted) {
        setState(() {
          _docs = server.docs;
          _isLoading = false;
          _statusMessage = null;
        });
      }
    } catch (_) {
      final cached = await query.get(const GetOptions(source: Source.cache));
      if (cached.docs.isNotEmpty) {
        if (mounted) {
          setState(() {
            _docs = cached.docs;
            _isLoading = false;
            _statusMessage = 'Mostrando datos guardados';
          });
        }
        return;
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
          _statusMessage = 'No se pudo cargar la información. Reintenta cuando tengas conexión.';
        });
      }
    }
  }

  // Recomputa la consulta solo cuando cambia el filtro Estudiante/Tutor,
  // no en cada rebuild.
  void _toggleRole(bool tutor) {
    if (isTutor == tutor) return;

    setState(() {
      isTutor = tutor;
      _docs = [];
      _statusMessage = null;
    });

    _loadSessions();
  }

  //-------------------------------------
  // Init
  //-------------------------------------
  @override
  void initState() {
    super.initState();

    historyStartTime = DateTime.now();
    _loadSessions();
  }

  //-------------------------------------
  // Dispose
  //-------------------------------------
  @override
  void dispose() {
    final secondsSpent = DateTime.now().difference(historyStartTime!).inSeconds;

    AnalyticsService.instance.logEvent('time_spent_history', {
      'seconds': secondsSpent,
    });

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authVM = Provider.of<AuthViewModel>(context);

    final user = authVM.userCache;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('No user')));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF11183C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF11183C),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Reservas',
          style: TextStyle(
            color: Colors.white,
            fontSize: 42,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _toggleRole(false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: !isTutor
                            ? const Color(0xFFF2C300)
                            : const Color(0xFF4B57A5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Text(
                          'Estudiante',
                          style: TextStyle(
                            color: !isTutor ? Colors.black : Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _toggleRole(true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: isTutor
                            ? const Color(0xFFF2C300)
                            : const Color(0xFF4B57A5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Text(
                          'Tutor',
                          style: TextStyle(
                            color: isTutor ? Colors.black : Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_isLoading)
            const Expanded(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_docs.isEmpty && _statusMessage != null)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.wifi_off,
                        size: 72,
                        color: Colors.white54,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _statusMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _loadSessions,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: Column(
                children: [
                  if (_statusMessage != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1B263B),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _statusMessage!,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  if (_statusMessage != null) const SizedBox(height: 12),
                  Expanded(
                    child: ReservationHistoryList(docs: _docs, isTutor: isTutor),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:g45_flutter/services/analytics_service.dart';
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
  late Future<List<QueryDocumentSnapshot>> _future;

  Future<List<QueryDocumentSnapshot>> _loadSessions() async {
    final user = AuthViewModel.instance.userCache;
    if (user == null) return [];

    final field = isTutor ? "tutor.id" : "student.id";

    final query = FirebaseFirestore.instance
        .collection("sessions")
        .where(field, isEqualTo: user.id);

    // Cache-first: si no hay red, Firestore devuelve la copia en disco.
    try {
      final snap = await query.get(const GetOptions(source: Source.server));
      return snap.docs;
    } catch (_) {
      final snap = await query.get(const GetOptions(source: Source.cache));
      return snap.docs;
    }
  }

  // Recomputa la consulta solo cuando cambia el filtro Estudiante/Tutor,
  // no en cada rebuild.
  void _toggleRole(bool tutor) {
    if (isTutor == tutor) return;
    setState(() {
      isTutor = tutor;
      _future = _loadSessions();
    });
  }

  //-------------------------------------
  // Init
  //-------------------------------------
  @override
  void initState() {
    super.initState();

    historyStartTime = DateTime.now();
    _future = _loadSessions();
  }
  //-------------------------------------
  // Dispose
  //------------------------------------- 
  @override
  void dispose() {
    final secondsSpent = DateTime.now().difference(historyStartTime!).inSeconds;

    AnalyticsService.instance.logEvent("time_spent_history", {
      "seconds": secondsSpent,
    });

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authVM = Provider.of<AuthViewModel>(context);

    final user = authVM.userCache;

    if (user == null) {
      return const Scaffold(body: Center(child: Text("No user")));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF11183C),

      appBar: AppBar(
        backgroundColor: const Color(0xFF11183C),
        elevation: 0,

        iconTheme: const IconThemeData(color: Colors.white),

        title: const Text(
          "Reservas",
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
                          "Estudiante",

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
                          "Tutor",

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

          Expanded(
            child: FutureBuilder<List<QueryDocumentSnapshot>>(
              future: _future,

              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      snapshot.error.toString(),

                      style: const TextStyle(color: Colors.white),
                    ),
                  );
                }

                final docs = snapshot.data ?? [];

                return ReservationHistoryList(docs: docs, isTutor: isTutor);
              },
            ),
          ),
        ],
      ),
    );
  }
}

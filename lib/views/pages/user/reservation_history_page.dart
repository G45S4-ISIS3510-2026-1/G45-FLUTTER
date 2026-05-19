import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'package:g45_flutter/viewmodels/auth_viewmodel.dart';

import 'package:g45_flutter/widgets/reservation/reservation_history_list.dart';

class ReservationHistoryPage extends StatefulWidget {
  const ReservationHistoryPage({super.key});

  @override
  State<ReservationHistoryPage> createState() =>
      _ReservationHistoryPageState();
}

class _ReservationHistoryPageState
    extends State<ReservationHistoryPage> {

  bool isTutor = false;

  Future<List<QueryDocumentSnapshot>> _loadSessions(
    String userId,
  ) async {

    final field =
        isTutor ? "tutor.id" : "student.id";

    print("FIELD:");
    print(field);

    print("USER ID:");
    print(userId);

    final snapshot =
        await FirebaseFirestore.instance
            .collection("sessions")
            .where(field, isEqualTo: userId)
            .get();

    print("DOCS FOUND:");
    print(snapshot.docs.length);

    return snapshot.docs;
  }

  @override
  Widget build(BuildContext context) {

    final authVM =
        Provider.of<AuthViewModel>(context);

    final user = authVM.userCache;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text("No user"),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF11183C),

      appBar: AppBar(
        backgroundColor: const Color(0xFF11183C),
        elevation: 0,

        iconTheme: const IconThemeData(
          color: Colors.white,
        ),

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
            padding:
                const EdgeInsets.symmetric(
              horizontal: 20,
            ),

            child: Row(
              children: [

                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        isTutor = false;
                      });
                    },

                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(
                        vertical: 14,
                      ),

                      decoration: BoxDecoration(
                        color: !isTutor
                            ? const Color(0xFFF2C300)
                            : const Color(0xFF4B57A5),

                        borderRadius:
                            BorderRadius.circular(20),
                      ),

                      child: Center(
                        child: Text(
                          "Estudiante",

                          style: TextStyle(
                            color: !isTutor
                                ? Colors.black
                                : Colors.white,

                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        isTutor = true;
                      });
                    },

                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(
                        vertical: 14,
                      ),

                      decoration: BoxDecoration(
                        color: isTutor
                            ? const Color(0xFFF2C300)
                            : const Color(0xFF4B57A5),

                        borderRadius:
                            BorderRadius.circular(20),
                      ),

                      child: Center(
                        child: Text(
                          "Tutor",

                          style: TextStyle(
                            color: isTutor
                                ? Colors.black
                                : Colors.white,

                            fontWeight:
                                FontWeight.bold,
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
            child:
                FutureBuilder<
                    List<QueryDocumentSnapshot>
                >(
              future: _loadSessions(user.id),

              builder: (context, snapshot) {

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {

                  return const Center(
                    child:
                        CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {

                  return Center(
                    child: Text(
                      snapshot.error.toString(),

                      style: const TextStyle(
                        color: Colors.white,
                      ),
                    ),
                  );
                }

                final docs =
                    snapshot.data ?? [];

                return ReservationHistoryList(
                  docs: docs,
                  isTutor: isTutor,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
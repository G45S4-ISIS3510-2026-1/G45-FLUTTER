import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:g45_flutter/views/pages/user/reservation_history_detail_page.dart';

import 'reservation_history_card.dart';

class ReservationHistoryList extends StatelessWidget {
  final List<QueryDocumentSnapshot> docs;
  final bool isTutor;

  const ReservationHistoryList({
    super.key,
    required this.docs,
    required this.isTutor,
  });

  @override
  Widget build(BuildContext context) {

    if (docs.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [

            Icon(
              Icons.inventory_2_outlined,
              size: 120,
              color: Colors.white,
            ),

            SizedBox(height: 20),

            Text(
              "No se encontraron reservas/sesiones",

              textAlign: TextAlign.center,

              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 20,
      ),

      itemCount: docs.length,

      itemBuilder: (context, index) {

        final doc = docs[index];

        final data =
            doc.data()
                as Map<String, dynamic>;

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ReservationHistoryDetailPage(
                  sessionId: doc.id,
                  initialData: data,
                  isTutor: isTutor,
                ),
              ),
            );
          },

          child: ReservationHistoryCard(
            data: data,
            isTutor: isTutor,
          ),
        );
      },
    );
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:g45_flutter/viewmodels/auth_viewmodel.dart';
import 'package:provider/provider.dart';


import 'review_history_card.dart';

class ReviewHistoryList extends StatelessWidget {
  const ReviewHistoryList({super.key});

  @override
  Widget build(BuildContext context) {
    final authVM = Provider.of<AuthViewModel>(
      context,
      listen: false,
    );

    final user = authVM.userCache;

    if (user == null) {
      return const Center(
        child: Text(
          "Usuario no encontrado",
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("reviews")
          .where("authorId", isEqualTo: user.id)
          .snapshots(),

      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (!snapshot.hasData ||
            snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              "No hay reviews",
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
              ),
            ),
          );
        }

        final reviews = snapshot.data!.docs;

        return ListView.builder(
          itemCount: reviews.length,

          itemBuilder: (context, index) {
            final data =
                reviews[index].data()
                    as Map<String, dynamic>;

            return ReviewHistoryCard(
              review: data,
            );
          },
        );
      },
    );
  }
}
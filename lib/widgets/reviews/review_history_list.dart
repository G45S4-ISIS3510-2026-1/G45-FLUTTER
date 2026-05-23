import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:g45_flutter/models/user.dart';
import 'package:g45_flutter/repositories/user_repository.dart';
import 'package:g45_flutter/viewmodels/auth_viewmodel.dart';
import 'package:provider/provider.dart';

import 'review_history_card.dart';

class ReviewHistoryList extends StatefulWidget {
  const ReviewHistoryList({super.key});

  @override
  State<ReviewHistoryList> createState() =>
      _ReviewHistoryListState();
}

class _ReviewHistoryListState
    extends State<ReviewHistoryList> {

  Stream<QuerySnapshot>? _reviewStream;

  String? _userId;

  final UserRepository repo =
      UserRepository();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final authVM =
        Provider.of<AuthViewModel>(
      context,
    );

    final user =
        authVM.userCache;

    if (user == null ||
        user.id == _userId) {
      return;
    }

    _userId = user.id;

    _reviewStream =
        FirebaseFirestore.instance
            .collection("reviews")
            .where(
              "authorId",
              isEqualTo: user.id,
            )
            .snapshots();
  }

  @override
  Widget build(BuildContext context) {

    if (_reviewStream == null) {

      return const Center(
        child: Text(
          "Usuario no encontrado",

          style: TextStyle(
            color: Colors.white,
          ),
        ),
      );
    }

    return StreamBuilder<
        QuerySnapshot>(
      stream: _reviewStream,

      builder: (
        context,
        snapshot,
      ) {

        if (snapshot.connectionState ==
            ConnectionState.waiting) {

          return const Center(
            child:
                CircularProgressIndicator(),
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

        final reviews =
            snapshot.data!.docs;

        return ListView.builder(
          cacheExtent: 600,

          itemCount: reviews.length,

          itemBuilder:
              (context, index) {

            final data =
                reviews[index].data()
                    as Map<String, dynamic>;

            final tutorId =
                data["tutorId"];

            return FutureBuilder<
                User?>(
              future:
                  repo.getUserById(
                tutorId,
              ),

              builder: (
                context,
                tutorSnapshot,
              ) {

                final tutor =
                    tutorSnapshot.data;

                return RepaintBoundary(
                  key: ValueKey(
                    reviews[index].id,
                  ),

                  child:
                      ReviewHistoryCard(
                    review: data,
                    tutor: tutor,
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
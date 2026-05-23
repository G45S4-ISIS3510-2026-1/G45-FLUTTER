import 'package:flutter/material.dart';

import 'package:g45_flutter/views/pages/user/pqr_detail_page.dart';
import 'package:g45_flutter/widgets/pqr/pqr_history_card.dart';

class PqrHistoryList extends StatelessWidget {

  final List<dynamic> pqrs;

  const PqrHistoryList({
    super.key,
    required this.pqrs,
  });

  @override
  Widget build(BuildContext context) {

    return ListView.builder(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 10,
      ),

      itemCount: pqrs.length,

      itemBuilder: (context, index) {

        final pqr = pqrs[index];

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PqrDetailPage(
                  pqr: Map<String, dynamic>.from(pqr),
                ),
              ),
            );
          },

          child: PqrHistoryCard(
            pqr: pqr,
          ),
        );
      },
    );
  }
}
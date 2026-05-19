import 'package:flutter/material.dart';
import 'package:g45_flutter/widgets/reviews/review_history_list.dart';

class ReviewsHistoryPage extends StatelessWidget {
  
  const ReviewsHistoryPage({super.key});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1247),

      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 10,
              ),

              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),

                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),

                  const SizedBox(width: 10),

                  const Text(
                    "Historial Reviews",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const Expanded(
              child: ReviewHistoryList(),
            ),
          ],
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ReservationHistoryCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isTutor;

  const ReservationHistoryCard({
    super.key,
    required this.data,
    required this.isTutor,
  });

  @override
  Widget build(BuildContext context) {
    final scheduledAt =
        (data["scheduledAt"] as Timestamp).toDate();

    final otherUser =
        isTutor ? data["student"] : data["tutor"];

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: const Color(0xFF0B122B),

        borderRadius: BorderRadius.circular(24),

        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 18,
          ),
        ],
      ),

      child: Row(
        children: [

          CircleAvatar(
            radius: 35,

            backgroundImage:
                otherUser["profileImageUrl"] != null
                    ? CachedNetworkImageProvider(
                        otherUser["profileImageUrl"],
                      )
                    : null,

            child:
                otherUser["profileImageUrl"] == null
                    ? const Icon(Icons.person)
                    : null,
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                Text(
                  otherUser["name"],

                  maxLines: 1,

                  overflow:
                      TextOverflow.ellipsis,

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  data["skill"]["label"],

                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 18,
                  ),
                ),

                const SizedBox(height: 12),

                Container(
                  width: double.infinity,

                  padding:
                      const EdgeInsets.symmetric(
                    vertical: 10,
                  ),

                  decoration: BoxDecoration(
                    color: Colors.redAccent,

                    borderRadius:
                        BorderRadius.circular(18),
                  ),

                  child: Center(
                    child: Text(
                      data["status"],

                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight:
                            FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          Column(
            children: [

              Text(
                "${scheduledAt.day}/${scheduledAt.month}/${scheduledAt.year}",

                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                "${scheduledAt.hour}:${scheduledAt.minute.toString().padLeft(2, '0')}",

                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
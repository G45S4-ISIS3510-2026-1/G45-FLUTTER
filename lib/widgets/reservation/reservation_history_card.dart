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
        (data["scheduledAt"]
                as Timestamp)
            .toDate();

    final otherUser =
        isTutor
            ? data["student"]
            : data["tutor"];

    final profileImageUrl =
        otherUser?["profileImageUrl"]
            as String?;

    final skillLabel =
        data["skill"]?["label"] ??
            "Sin habilidad";

    final status =
        data["status"] ??
            "Sin estado";

    final otherUserName =
        otherUser?["name"] ??
            "Usuario";

    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 20,
      ),

      padding:
          const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color:
            const Color(0xFF0B122B),

        borderRadius:
            const BorderRadius.all(
          Radius.circular(24),
        ),

        boxShadow: const [
          BoxShadow(
            color:
                Color(0x4D2196F3),
            blurRadius: 18,
          ),
        ],
      ),

      child: Row(
        children: [

          CircleAvatar(
            radius: 35,

            backgroundImage:
                profileImageUrl !=
                        null
                    ? CachedNetworkImageProvider(
                        profileImageUrl,
                      )
                    : null,

            child:
                profileImageUrl ==
                        null
                    ? const Icon(
                        Icons.person,
                      )
                    : null,
          ),

          const SizedBox(
            width: 16,
          ),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,

              children: [

                Text(
                  otherUserName,

                  maxLines: 1,

                  overflow:
                      TextOverflow
                          .ellipsis,

                  style:
                      const TextStyle(
                    color:
                        Colors.white,

                    fontSize: 26,

                    fontWeight:
                        FontWeight
                            .bold,
                  ),
                ),

                const SizedBox(
                  height: 6,
                ),

                Text(
                  skillLabel,

                  style:
                      const TextStyle(
                    color:
                        Colors.white70,

                    fontSize: 18,
                  ),
                ),

                const SizedBox(
                  height: 12,
                ),

                Container(
                  width:
                      double.infinity,

                  padding:
                      const EdgeInsets.symmetric(
                    vertical: 10,
                  ),

                  decoration:
                      BoxDecoration(
                    color:
                        Colors.redAccent,

                    borderRadius:
                        const BorderRadius.all(
                      Radius.circular(
                        18,
                      ),
                    ),
                  ),

                  child: Center(
                    child: Text(
                      status,

                      style:
                          const TextStyle(
                        color:
                            Colors.black,

                        fontWeight:
                            FontWeight
                                .bold,

                        fontSize:
                            18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(
            width: 12,
          ),

          Column(
            children: [

              Text(
                "${scheduledAt.day}/${scheduledAt.month}/${scheduledAt.year}",

                style:
                    const TextStyle(
                  color:
                      Colors.white,

                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 8,
              ),

              Text(
                "${scheduledAt.hour}:${scheduledAt.minute.toString().padLeft(2, '0')}",

                style:
                    const TextStyle(
                  color:
                      Colors.white,

                  fontSize: 22,

                  fontWeight:
                      FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
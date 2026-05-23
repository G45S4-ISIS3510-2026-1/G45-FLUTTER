import 'package:flutter/material.dart';
import 'package:g45_flutter/models/user.dart';
import 'package:g45_flutter/views/pages/user/tutor_profile_page.dart';

class ReviewHistoryCard extends StatelessWidget {

  final Map<String, dynamic> review;

  final User? tutor;

  const ReviewHistoryCard({
    super.key,
    required this.review,
    required this.tutor,
  });

  @override
  Widget build(BuildContext context) {

    return InkWell(

      borderRadius:
          BorderRadius.circular(28),

      onTap: () {

        if (tutor == null) return;

        Navigator.push(
          context,

          MaterialPageRoute(
            builder: (_) => TutorProfilePage(
              tutorId: tutor!.id ?? "",
              tutor: tutor!,
            ),
          ),
        );
      },

      child: Container(
        margin:
            const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),

        padding:
            const EdgeInsets.all(20),

        decoration: BoxDecoration(
          color:
              const Color(0xFF030B4F),

          borderRadius:
              const BorderRadius.all(
            Radius.circular(28),
          ),

          boxShadow: const [
            BoxShadow(
              color: Color(0x592196F3),
              blurRadius: 24,
              spreadRadius: 3,
            ),
          ],
        ),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            Row(
              children: [

                CircleAvatar(
                  radius: 28,

                  backgroundImage:
                      tutor?.profileImageUrl !=
                              null
                          ? NetworkImage(
                              tutor!
                                  .profileImageUrl!,
                            )
                          : null,

                  child:
                      tutor?.profileImageUrl ==
                              null
                          ? const Icon(
                              Icons.person,
                            )
                          : null,
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,

                    children: [

                      Text(
                        tutor?.name ??
                            "Tutor",

                        style:
                            const TextStyle(
                          color:
                              Colors.white,

                          fontSize: 24,

                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),

                      const SizedBox(
                        height: 4,
                      ),

                      Text(
                        tutor?.major ?? "",

                        style:
                            const TextStyle(
                          color:
                              Colors.white70,

                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),

                const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white70,
                  size: 18,
                ),
              ],
            ),

            const SizedBox(height: 22),

            Text(
              review["details"] ?? "",

              style: const TextStyle(
                color: Colors.white70,
                fontSize: 18,
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [

                const Icon(
                  Icons.star,
                  color: Colors.amber,
                ),

                const SizedBox(width: 6),

                Text(
                  "${review["rating"] ?? 0}",

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
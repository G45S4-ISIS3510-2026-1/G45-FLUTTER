import 'package:flutter/material.dart';

class PqrHistoryCard extends StatelessWidget {

  final dynamic pqr;

  const PqrHistoryCard({
    super.key,
    required this.pqr,
  });

  Color _statusColor(String status) {

    switch (status.toLowerCase()) {

      case "resuelto":
        return Colors.green;

      case "rechazado":
        return Colors.red;

      case "pendiente":
        return Colors.orange;

      default:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {

    final String type =
        pqr["type"] ?? "PQR";

    final String description =
        pqr["description"] ?? "";

    final String status =
        pqr["status"] ?? "Pendiente";

    return Container(

      margin: const EdgeInsets.only(
        bottom: 14,
      ),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: const Color(0xFF091235),

        borderRadius:
            BorderRadius.circular(25),

        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.25),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          //---------------------------------
          // TYPE + STATUS
          //---------------------------------
          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,

            children: [

              Expanded(
                child: Text(
                  type,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              Container(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),

                decoration: BoxDecoration(
                  color: _statusColor(status),
                  borderRadius:
                      BorderRadius.circular(20),
                ),

                child: Text(
                  status,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          //---------------------------------
          // DESCRIPTION
          //---------------------------------
          Text(
            description,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}
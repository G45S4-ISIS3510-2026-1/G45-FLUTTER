import 'package:flutter/material.dart';
import 'package:g45_flutter/models/session.dart';

class SessionDetailPage extends StatelessWidget {

  final Session session;

  const SessionDetailPage({
    super.key,
    required this.session,
  });

  Color _statusColor(String status) {

    switch (status.toLowerCase()) {

      case 'concluida':
        return const Color(0xFF34C759);

      case 'cancelada':
        return const Color(0xFFFF3B30);

      case 'vencida':
        return const Color(0xFFFF9500);

      default:
        return const Color(0xFFFFC107);
    }
  }

  @override
  Widget build(BuildContext context) {

    final colors = Theme.of(context).colorScheme;
    final dt = session.scheduledAt.toLocal();
    final statusColor = _statusColor(session.status);

    return Scaffold(
      backgroundColor: colors.surface,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,

        title: const Text(
          "Detalle de Sesión",
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [

              //-----------------------------------
              // SKILL CARD
              //-----------------------------------

              Container(
                width: double.infinity,

                padding: const EdgeInsets.all(24),

                decoration: BoxDecoration(
                  color: colors.surfaceContainer,

                  borderRadius: BorderRadius.circular(28),

                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    Text(
                      session.skill?['label'] ?? "Sesión",

                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 22),

                    //-----------------------------------
                    // STATUS BADGE
                    //-----------------------------------

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),

                      decoration: BoxDecoration(
                        color: statusColor,

                        borderRadius: BorderRadius.circular(16),

                        boxShadow: [
                          BoxShadow(
                            color: statusColor.withOpacity(0.4),
                            blurRadius: 10,
                            spreadRadius: 1,
                          ),
                        ],
                      ),

                      child: Text(
                        session.status.toUpperCase(),

                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              //-----------------------------------
              // DATE
              //-----------------------------------

              _infoCard(
                context,
                icon: Icons.calendar_month,
                title: "Fecha",
                value: "${dt.day}/${dt.month}/${dt.year}",
              ),

              //-----------------------------------
              // TIME
              //-----------------------------------

              _infoCard(
                context,
                icon: Icons.access_time,
                title: "Hora",
                value:
                    "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}",
              ),

              //-----------------------------------
              // TUTOR
              //-----------------------------------

              _infoCard(
                context,
                icon: Icons.school,
                title: "Tutor",
                value: session.tutorName ?? "No disponible",
              ),

              //-----------------------------------
              // STUDENT
              //-----------------------------------

              _infoCard(
                context,
                icon: Icons.person,
                title: "Estudiante",
                value: session.studentName ?? "No disponible",
              ),

              //-----------------------------------
              // SESSION ID
              //-----------------------------------

              if (session.id != null)

                _infoCard(
                  context,
                  icon: Icons.tag,
                  title: "ID Sesión",
                  value: session.id!,
                ),

              //-----------------------------------
              // EXTRA SPACE
              //-----------------------------------

              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
  }) {

    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,

      margin: const EdgeInsets.only(bottom: 16),

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: colors.surfaceContainer,

        borderRadius: BorderRadius.circular(22),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: Row(
        children: [

          //-----------------------------------
          // ICON
          //-----------------------------------

          Container(
            padding: const EdgeInsets.all(14),

            decoration: BoxDecoration(
              color: colors.primary.withOpacity(0.15),
              shape: BoxShape.circle,
            ),

            child: Icon(
              icon,
              color: colors.primary,
              size: 28,
            ),
          ),

          const SizedBox(width: 18),

          //-----------------------------------
          // TEXTS
          //-----------------------------------

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [

                Text(
                  title,

                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 16,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  value,

                  overflow: TextOverflow.ellipsis,

                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
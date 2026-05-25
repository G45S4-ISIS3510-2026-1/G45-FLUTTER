import 'package:flutter/material.dart';

class ProfileOptions extends StatelessWidget {
  final VoidCallback onReservationsTap;
  final VoidCallback onReviewsTap;
  final VoidCallback onFavoritesTap;
  final VoidCallback onPqrTap;

  const ProfileOptions({
    super.key,
    required this.onReservationsTap,
    required this.onReviewsTap,
    required this.onFavoritesTap,
    required this.onPqrTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [

        _option(
          title: "Historial de Reservas",
          icon: Icons.history,
          onTap: onReservationsTap,
        ),

        _option(
          title: "Reseñas",
          icon: Icons.star_outline,
          onTap: onReviewsTap,
        ),

        _option(
          title: "Tutores Favoritos",
          icon: Icons.favorite_border,
          onTap: onFavoritesTap,
        ),

        _option(
          title: "Historial de PQR",
          icon: Icons.help_outline,
          onTap: onPqrTap,
        ),
      ],
    );
  }

  Widget _option({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 8,
      ),

      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),

        borderRadius: BorderRadius.circular(22),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 6,
        ),

        leading: Icon(
          icon,
          color: Colors.white,
          size: 28,
        ),

        title: Text(
          title,

          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),

        trailing: const Icon(
          Icons.arrow_forward_ios,
          color: Colors.white70,
          size: 18,
        ),

        onTap: onTap,
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:g45_flutter/models/user.dart';
import 'package:g45_flutter/services/conection_service.dart';
import 'package:g45_flutter/viewmodels/auth_viewmodel.dart';
import 'package:g45_flutter/views/pages/user/pqr_page.dart';
import 'package:g45_flutter/views/pages/user/reviews_history_page.dart';
import 'package:g45_flutter/widgets/profile/profile_extra_info.dart';
import 'package:g45_flutter/widgets/profile/profile_header.dart';
import 'package:g45_flutter/widgets/profile/profile_options.dart';
import 'package:g45_flutter/widgets/profile/profile_stats.dart';
import 'package:provider/provider.dart';
import 'package:g45_flutter/views/pages/user/reservation_history_page.dart';
import 'package:g45_flutter/views/pages/user/favorites_page.dart';
import 'package:g45_flutter/views/pages/tutor/become_tutor.dart';
import 'package:g45_flutter/views/pages/user/pqr_history_page.dart';


class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  User? user;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await loadUser();
      if (mounted) {
        Provider.of<AuthViewModel>(context, listen: false).refreshUser();
      }
    });
  }

  Future<void> loadUser() async {
    final authVM = Provider.of<AuthViewModel>(context, listen: false);
    final cached = await authVM.getUserCache();
    if (!mounted) return;
    setState(() {
      user = cached;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final authUser = context.select<AuthViewModel, User?>(
      (authVM) => authVM.userCache,
    );
    final displayUser = authUser ?? user;

    if (isLoading || displayUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Stack(
                children: [
                  ProfileHeader(user: displayUser),

                  Positioned(
                    top: 10,
                    right: 20,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),

                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const PqrPage()),
                        );
                      },

                      icon: const Icon(Icons.help_outline, size: 28),

                      label: const Text(
                        "PQR",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (displayUser.isTutoring)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.tertiary,
                        foregroundColor: colorScheme.onTertiary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text("Ver agenda de tutor"),
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        ConnectionService().checkAndExecute(context, () async {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const BecomeTutor(),
                            ),
                          );
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.tertiary,
                        foregroundColor: colorScheme.onTertiary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text("Conviertete en tutor!"),
                    ),
                  ),
                ),
              ProfileStats(user: displayUser),
              ProfileExtraInfo(user: displayUser),
              ProfileOptions(
                onReservationsTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ReservationHistoryPage(),
                    ),
                  );
                },
                onReviewsTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ReviewsHistoryPage(),
                    ),
                  );
                },
                onFavoritesTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FavoritesPage()),
                  );
                },
                onPqrTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PqrHistoryPage()),
                  );
                },
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  onPressed: () {
                    ConnectionService().checkAndExecute(context, () async {
                      final authVM = context.read<AuthViewModel>();
                      await authVM.logout();
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.error,
                    foregroundColor: colorScheme.onError,
                  ),
                  child: const Text("Cerrar Sesión"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

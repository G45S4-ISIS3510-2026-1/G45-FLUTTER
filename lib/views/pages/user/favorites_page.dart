import 'package:flutter/material.dart';
import 'package:g45_flutter/models/user.dart';
import 'package:g45_flutter/repositories/user_repository.dart';
import 'package:g45_flutter/views/pages/user/tutor_profile_page.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  List<User> favoriteTutors = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadFavorites();
  }

  Future<void> loadFavorites() async {
    final repo = UserRepository();

    try {
      final favIds = await repo.getFavorites();

      // Concurrencia: en vez de pedir cada tutor en serie (N awaits, una
      // ronda de red por favorito), disparamos todas las peticiones a la vez
      // y las recogemos con Future.wait. La carga pasa de O(N) rondas
      // secuenciales a una sola, manteniendo el filtro de nulos/errores por id.
      final fetched = await Future.wait(
        favIds.map((id) async {
          try {
            return await repo.getUserById(id);
          } catch (_) {
            return null;
          }
        }),
      );

      final tutors = fetched.whereType<User>().toList();

      setState(() {
        favoriteTutors = tutors;
        isLoading = false;
      });

      print("FAVORITOS CARGADOS: ${favoriteTutors.length}");
    } catch (e) {
      print("ERROR FAVORITOS: $e");

      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Tutores Favoritos"),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : favoriteTutors.isEmpty
              ? const Center(
                  child: Text(
                    "No tienes tutores favoritos",
                    style: TextStyle(fontSize: 16),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: favoriteTutors.length,
                  itemBuilder: (context, index) {
                    final tutor = favoriteTutors[index];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),

                        leading: CircleAvatar(
                          radius: 28,
                          backgroundImage:
                              tutor.profileImageUrl != null
                                  ? NetworkImage(
                                      tutor.profileImageUrl!,
                                    )
                                  : null,
                          child: tutor.profileImageUrl == null
                              ? const Icon(Icons.person)
                              : null,
                        ),

                        title: Text(
                          tutor.name ?? "Tutor",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),

                        subtitle: Text(
                          tutor.major ?? "",
                        ),

                        trailing: const Icon(
                          Icons.arrow_forward_ios,
                          size: 18,
                        ),

                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TutorProfilePage(
                                tutorId: tutor.id ?? "",
                                tutor: tutor,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
import 'package:flutter/material.dart';
import '../repositories/user_repository.dart';
import '../models/tutor_summary.dart';
import 'package:g45_flutter/services/recent_viewed.dart';
import 'package:g45_flutter/services/lru_cache.dart';

class TutorViewModel extends ChangeNotifier {
  final UserRepository repo;

  //----------------------------------
  // STATE
  //----------------------------------
  List<TutorSummary> tutors = [];

  List<String> lastLoadedIds = [];

  bool isLoading = false;
  bool isFetchingMore = false;

  String? errorMessage;

  int limit = 20;

  //----------------------------------
  // LRU CACHE
  //----------------------------------

  // tutorId -> TutorSummary
  final tutorCache = LruCache<String, TutorSummary>(5);

  // searchQuery -> tutor results
  final searchCache = LruCache<String, List<TutorSummary>>(5);

  // recommendation tutorId -> TutorSummary
  final recommendationsCache = LruCache<String, TutorSummary>(5);

  //----------------------------------
  // GETTER
  //----------------------------------
  List<TutorSummary> get recommendedTutors => recommendationsCache.values;

  TutorViewModel(this.repo);

  //----------------------------------
  // LOAD TUTORS
  //----------------------------------
  Future<void> loadTutors({
    String? name,
    List<String>? skillIds,
    String? major,
  }) async {
    if (isLoading) return;

    isLoading = true;

    errorMessage = null;

    limit = 20;

    notifyListeners();

    //----------------------------------
    // SEARCH CACHE KEY
    //----------------------------------
    final cacheKey =
        "${name ?? ""}-${major ?? ""}-${skillIds?.join(",") ?? ""}";

    //----------------------------------
    // SEARCH CACHE
    //----------------------------------
    final cachedSearch = searchCache.get(cacheKey);

    try {
      //----------------------------------
      // USAR SEARCH CACHE
      //----------------------------------
      if (cachedSearch != null) {
        print("USANDO SEARCH CACHE");

        tutors = cachedSearch;

        isLoading = false;

        notifyListeners();

        return;
      }

      //----------------------------------
      // BACKEND
      //----------------------------------
      tutors = await repo.getTutors(
        name: name,
        skillIds: skillIds,
        major: major,
        limit: limit,
      );

      //----------------------------------
      // GUARDAR SEARCH CACHE
      //----------------------------------
      searchCache.put(cacheKey, tutors.take(5).toList());

      print("SEARCH CACHE UPDATED");

      //----------------------------------
      // GUARDAR EN TUTOR CACHE
      //----------------------------------
      for (final tutor in tutors) {
        if (tutor.id != null) {
          tutorCache.put(tutor.id!, tutor);
        }
      }

      print("LRU CACHE UPDATED");
      print("CACHE SIZE: ${tutorCache.values.length}");
    } catch (e) {
      print("ERROR LOAD TUTORS: $e");

      //----------------------------------
      // FALLBACK SEARCH CACHE
      //----------------------------------
      if (cachedSearch != null) {
        tutors = cachedSearch;

        errorMessage = "Mostrando búsqueda cacheada";

        isLoading = false;

        notifyListeners();

        return;
      }

      //----------------------------------
      // EVENTUAL CONNECTIVITY
      //----------------------------------
      tutors = tutorCache.values.take(4).toList();

      errorMessage = "Mostrando tutores cacheados";

      print("USANDO CACHE LRU");
      print("TUTORES CACHEADOS: ${tutors.length}");
    }

    isLoading = false;

    notifyListeners();
  }

  //----------------------------------
  // LOAD MORE
  //----------------------------------
  Future<void> loadMoreTutors() async {
    if (isFetchingMore) return;

    isFetchingMore = true;

    limit += 20;

    try {
      final newTutors = await repo.getTutors(limit: limit);

      if (newTutors.length == tutors.length) {
        isFetchingMore = false;

        return;
      }

      tutors = newTutors;

      //----------------------------------
      // ACTUALIZAR TUTOR CACHE
      //----------------------------------
      for (final tutor in tutors) {
        if (tutor.id != null) {
          tutorCache.put(tutor.id!, tutor);
        }
      }
    } catch (e) {
      errorMessage = "Error cargando más tutores";
    }

    isFetchingMore = false;

    notifyListeners();
  }

  //----------------------------------
  // LOAD RECOMMENDATIONS
  //----------------------------------
  Future<void> loadRecommendations() async {
    final ids = RecentViewedService().ids;

    if (ids.isEmpty) return;

    //----------------------------------
    // CACHE TEMPORAL
    //----------------------------------
    if (ids.toString() == lastLoadedIds.toString()) {
      print("MISMAS RECOMENDACIONES → usando LRU");

      notifyListeners();

      return;
    }

    lastLoadedIds = List.from(ids);

    try {
      //----------------------------------
      // BACKEND
      //----------------------------------
      final recommendations = await repo.getRecommendations(ids);

      //----------------------------------
      // LIMPIAR CACHE
      //----------------------------------
      recommendationsCache.clear();

      //----------------------------------
      // GUARDAR EN LRU
      //----------------------------------
      for (final tutor in recommendations) {
        if (tutor.id != null) {
          //----------------------------------
          // RECOMMENDATIONS CACHE
          //----------------------------------
          recommendationsCache.put(tutor.id!, tutor);

          //----------------------------------
          // TUTOR CACHE
          //----------------------------------
          tutorCache.put(tutor.id!, tutor);
        }
      }

      print("RECOMMENDATIONS LRU UPDATED");

      print("CACHE SIZE: ${recommendationsCache.values.length}");

      notifyListeners();
    } catch (e) {
      print("ERROR RECOMMENDATIONS: $e");

      //----------------------------------
      // EVENTUAL CONNECTIVITY
      //----------------------------------
      if (recommendationsCache.values.isNotEmpty) {
        print("USANDO RECOMMENDATIONS LRU");

        notifyListeners();

        return;
      }

      //----------------------------------
      // FALLBACK GENERAL
      //----------------------------------
      recommendationsCache.clear();

      for (final tutor in tutorCache.values.take(4)) {
        if (tutor.id != null) {
          recommendationsCache.put(tutor.id!, tutor);
        }
      }

      notifyListeners();
    }
  }
}

import 'package:flutter/material.dart';
import 'package:g45_flutter/services/lru_cache.dart';
import '../models/review.dart';
import '../repositories/review_repository.dart';

class ReviewViewModel extends ChangeNotifier {
  //-------------------------------------
  // STATE
  //-------------------------------------
  final ReviewRepository _repo = ReviewRepository();

  List<Review> _reviews = [];
  bool _isLoading = false;
  String? _errorMessage;
  

  List<Review> get reviews => _reviews;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  final reviewCache = LruCache<String, List<Review>>(5);

  //-------------------------------------
  // GET REVIEWS BY TUTOR
  //-------------------------------------
  Future<void> loadReviewsByTutor(
  String tutorId, {
  bool forceRefresh = false,
}) async {

  //----------------------------------
  // LRU CACHE
  //----------------------------------
  final cachedReviews = reviewCache.get(tutorId);

  if (!forceRefresh && cachedReviews != null) {
    print("USANDO REVIEWS CACHE LRU");

    _reviews = cachedReviews;
    _errorMessage = null;

    notifyListeners();

    return;
  }

  //----------------------------------
  // LOADING
  //----------------------------------
  _isLoading = true;

  notifyListeners();

  try {

    //----------------------------------
    // BACKEND
    //----------------------------------
    _reviews = await _repo.getReviewsByTutor(tutorId);

    //----------------------------------
    // GUARDAR EN LRU
    //----------------------------------
    reviewCache.put(tutorId, _reviews);

    print("REVIEWS CACHE UPDATED");
    print("CACHE SIZE: ${reviewCache.values.length}");

    _errorMessage = null;

  } catch (e) {

    print("ERROR LOAD REVIEWS: $e");

    //----------------------------------
    // EVENTUAL CONNECTIVITY FALLBACK
    //----------------------------------
    if (cachedReviews != null) {

      print("USANDO CACHE OFFLINE");

      _reviews = cachedReviews;

      _errorMessage = "Mostrando reseñas cacheadas";

    } else {

      _errorMessage = "Error cargando reseñas";
    }
  }

  _isLoading = false;

  notifyListeners();
}

  //-------------------------------------
  // CREATE REVIEW (SIN CONTEXT)
  //-------------------------------------
  Future<bool> createReview({
    required String authorId,
    required String tutorId,
    required int rating,
    required String details,
  }) async {
    if (rating == 0) {
      _errorMessage = "Selecciona una calificación";
      notifyListeners();
      return false;
    }

    if (details.isEmpty || details.length < 10) {
      _errorMessage = "La reseña es muy corta";
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      print("====== CREATE REVIEW VM ======");
      print("AUTHOR ID: $authorId");
      print("TUTOR ID: $tutorId");
      print("RATING: $rating");
      print("DETAILS: $details");

      final success = await _repo.createReview(
        authorId: authorId,
        tutorId: tutorId,
        rating: rating,
        details: details,
      );

      print("CREATE REVIEW RESULT: $success");

      if (!success) {
        throw Exception("Error backend");
      }

      // Intentar refrescar, pero NO fallar si el refresh falla
      try {
        await loadReviewsByTutor(tutorId, forceRefresh: true);
      } catch (refreshError) {
        print("ERROR REFRESH REVIEWS DESPUÉS DE CREAR: $refreshError");
      }

      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      print("ERROR CREATE REVIEW VM: $e");

      _isLoading = false;
      _errorMessage = "No se pudo crear la reseña";
      notifyListeners();
      return false;
    }
  }
}

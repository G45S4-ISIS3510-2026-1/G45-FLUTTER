import 'package:flutter/material.dart';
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
  String? _lastLoadedTutorId;

  List<Review> get reviews => _reviews;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  //-------------------------------------
  // GET REVIEWS BY TUTOR
  //-------------------------------------
  Future<void> loadReviewsByTutor(
    String tutorId, {
    bool forceRefresh = false,
  }) async {
    // Anti-pattern: recargar reseñas del mismo tutor en cada navegación.
    // Estrategia: reutilizar el último resultado hasta que se solicite un refresh.
    if (!forceRefresh && _lastLoadedTutorId == tutorId && _reviews.isNotEmpty) {
      _errorMessage = null;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      _reviews = await _repo.getReviewsByTutor(tutorId);
      _lastLoadedTutorId = tutorId;
      _errorMessage = null;
    } catch (e) {
      print("ERROR LOAD REVIEWS: $e");
      _errorMessage = "Error cargando reseñas";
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

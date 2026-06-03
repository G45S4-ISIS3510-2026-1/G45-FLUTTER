import 'package:flutter/material.dart';
import '../repositories/pqr_repository.dart';

class PqrViewModel extends ChangeNotifier {
  //-------------------------------------
  // STATE
  //-------------------------------------
  bool _isLoading = false;
  String? _errorMessage;

  final PqrRepository _repo = PqrRepository();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<Map<String, dynamic>> pqrs = [];
  String? _lastLoadedUserId;

  //-------------------------------------
  // VALIDACIÓN + ENVÍO
  //-------------------------------------
  Future<bool> sendPqr({
    required String authorId,
    required String? type,
    required String description,
    String? sessionId,
  }) async {
    //-------------------------------------
    // VALIDACIONES
    //-------------------------------------
    if (type == null || type.isEmpty) {
      _errorMessage = "Selecciona un tipo de PQR";
      notifyListeners();
      return false;
    }

    if (description.isEmpty || description.length < 10) {
      _errorMessage = "La descripción es muy corta";
      notifyListeners();
      return false;
    }

    //-------------------------------------
    // LOADING
    //-------------------------------------
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      //-------------------------------------
      // LLAMAR REPOSITORY
      //-------------------------------------
      final success = await _repo.createPqr(
        authorId: authorId,
        type: type,
        description: description,
        sessionId: sessionId,
      );

      if (!success) {
        _isLoading = false;

        _errorMessage = "Sin conexión a internet. Intenta nuevamente.";

        notifyListeners();

        return false;
      }

      //-------------------------------------
      // REFRESH LISTA
      //-------------------------------------
      await loadPqrs(authorId, force: true);

      //-------------------------------------
      // SUCCESS
      //-------------------------------------
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  //-------------------------------------
  // LOAD PQRS
  //-------------------------------------
  Future<void> loadPqrs(String userId, {bool force = false}) async {
    if (!force && _lastLoadedUserId == userId) {
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final result = await _repo.getPqrsByAuthor(userId);
      pqrs = result
          .map<Map<String, dynamic>>((pqr) => Map<String, dynamic>.from(pqr))
          .toList(growable: false);
      _lastLoadedUserId = userId;
    } catch (e) {
      print("ERROR LOAD PQRS: $e");
    }

    _isLoading = false;
    notifyListeners();
  }
}

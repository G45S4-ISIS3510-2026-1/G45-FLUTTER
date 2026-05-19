import 'package:flutter/material.dart';
import 'package:g45_flutter/models/user.dart';
import 'package:g45_flutter/repositories/session_repository.dart';
import 'package:g45_flutter/repositories/user_repository.dart';
import 'package:g45_flutter/services/analytics_service.dart';
import 'package:g45_flutter/viewmodels/session_viewmodel.dart';

import '../models/session.dart';

class ReservationDetailViewModel extends ChangeNotifier {
  final SessionRepository _sessionRepo = SessionRepository();
  final UserRepository _userRepo = UserRepository();

  List<Session> _sessions = [];
  bool _isLoading = false;
  String? _errorMessage;
  User? _student;
  User? _tutor;
  Session? _updatedSession;

  List<Session> get sessions => _sessions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  User? get student => _student;
  User? get tutor => _tutor;
  Session? get updatedSession => _updatedSession;

  Future<void> loadSessions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _sessions = await _sessionRepo.getAllSessions();
    } catch (e) {
      _errorMessage = "Error cargando sesiones: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadParticipants(String tutorId, String studentId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Cargas en paralelo con Future.wait para no bloquear el UI thread.
      final results = await Future.wait([
        _userRepo.getUserById(studentId),
        _userRepo.getUserById(tutorId),
      ]);
      _student = results[0];
      _tutor = results[1];
    } catch (e) {
      _errorMessage = "Error cargando participantes: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> cancelSession(Session session, String participantId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _updatedSession = await _sessionRepo.cancelSession(session, participantId);
      // Propaga el nuevo estado al singleton para que Home y Agenda se
      // actualicen sin necesidad de re-fetch al volver.
      if (_updatedSession != null) {
        SessionViewModel.instance.applySessionUpdate(_updatedSession!);
      }
      // BQ Embudo de reservas — evento cliente
      AnalyticsService.instance.logEvent('session_cancelled', {
        'tutor_id': session.tutorId,
        'student_id': session.studentId,
        'session_id': session.id ?? '',
        'cancelled_by': participantId,
      });
    } catch (e) {
      _errorMessage = "Error cancelando sesión: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> confirmSession(Session session, String participantId, String verifCode) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _updatedSession = await _sessionRepo.confirmSession(session, participantId, verifCode);
      // Propaga el nuevo estado al singleton para que Home y Agenda se
      // actualicen sin necesidad de re-fetch al volver.
      if (_updatedSession != null) {
        SessionViewModel.instance.applySessionUpdate(_updatedSession!);
      }
      // BQ Embudo de reservas — evento cliente
      AnalyticsService.instance.logEvent('session_confirmed', {
        'tutor_id': session.tutorId,
        'student_id': session.studentId,
        'session_id': session.id ?? '',
        'confirmed_by': participantId,
      });
    } catch (e) {
      _errorMessage = "Error confirmando sesión: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

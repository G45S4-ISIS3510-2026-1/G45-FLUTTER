import 'package:flutter/material.dart';
import 'package:g45_flutter/repositories/session_repository.dart';
import 'package:g45_flutter/services/analytics_service.dart';
import 'package:g45_flutter/viewmodels/auth_viewmodel.dart';
import 'package:g45_flutter/viewmodels/session_viewmodel.dart';

import '../models/session.dart';

class ReservationGatewayViewModel extends ChangeNotifier {
  final SessionRepository _sessionRepo = SessionRepository();

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<Session?> createSession(Session session) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      Session createdSession = await _sessionRepo.createSession(session);
      // Push al singleton para que Home y Agenda reflejen la nueva sesión
      // inmediatamente, sin esperar al próximo cambio de tab.
      final uid = AuthViewModel.instance.userCache?.id ?? '';
      SessionViewModel.instance.addNewSession(createdSession, uid);
      // BQ Embudo de reservas — evento cliente que complementa al backend
      AnalyticsService.instance.logEvent('session_scheduled', {
        'tutor_id': createdSession.tutorId,
        'student_id': createdSession.studentId,
        'session_id': createdSession.id ?? '',
      });
      return createdSession;
    } catch (e) {
      _errorMessage = "Error creando sesion: $e";
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

import 'package:flutter/material.dart';
import 'package:g45_flutter/services/notification_service.dart';
import 'package:g45_flutter/repositories/session_repository.dart';
import 'package:g45_flutter/services/conection_service.dart';
import 'package:g45_flutter/services/session_cache.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:async';

import '../models/session.dart';

class SessionViewModel extends ChangeNotifier {
  final repository = SessionRepository();

  static final SessionViewModel instance = SessionViewModel.internal();
  factory SessionViewModel() => instance;
  SessionViewModel.internal() {
    listenToFCM();
  }

  List<Session> studentSessions = [];
  List<Session> tutorSessions = [];
  List<Session> previousSessions = [];
  Session? session;
  bool isLoading = false;
  String? errorMessage;
  StreamSubscription<RemoteMessage>? _fcmSubscription;

  Future<void> loadSessionsByStudent(String studentId) async {
    studentSessions = await _loadSessions(
      cacheKey: 'student_$studentId',
      fetch: () => repository.getByStudent(studentId),
      current: studentSessions,
    );
  }

  Future<void> loadSessionsByTutor(String tutorId) async {
    tutorSessions = await _loadSessions(
      cacheKey: 'tutor_$tutorId',
      fetch: () => repository.getByTutor(tutorId),
      current: tutorSessions,
    );
  }

  // Cache-aside: hit fresco -> red -> degradar a stale sin sobrescribir con [].
  Future<List<Session>> _loadSessions({
    required String cacheKey,
    required Future<List<Session>> Function() fetch,
    required List<Session> current,
  }) async {
    final fresh = SessionCache().getFresh(cacheKey);
    if (fresh != null) return fresh;

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    List<Session> result = current;
    try {
      if (ConnectionService().hasConnection) {
        final fetched = await fetch();
        result = fetched;
        await SessionCache().put(cacheKey, fetched);
      } else {
        result = SessionCache().getStale(cacheKey) ??
            await SessionCache().loadPersisted(cacheKey) ??
            current;
      }
    } catch (e) {
      // Degradación: no sobrescribir el caché bueno con vacío.
      result = SessionCache().getStale(cacheKey) ??
          await SessionCache().loadPersisted(cacheKey) ??
          current;
    } finally {
      isLoading = false;
      notifyListeners();
    }
    return result;
  }

  Future<Session?> createSession(Session session) async {
    errorMessage = null;
    if (!ConnectionService().hasConnection) {
      errorMessage = "Sin conexión";
      notifyListeners();
      return null;
    }
    try {
      final created = await repository.createSession(session);
      studentSessions.add(created);
      notifyListeners();
      return created;
    } catch (e) {
      errorMessage = "Error al crear sesión";
      notifyListeners();
      return null;
    }
  }

  // Reemplaza una sesión por ID en cualquiera de las dos listas
  // Lo usan ReservationDetailViewModel tras confirmar/cancelar para que la agenda y el home reflejen el nuevo estado sin re-fetch.
  void applySessionUpdate(Session updated) {
    final sIdx = studentSessions.indexWhere((s) => s.id == updated.id);
    if (sIdx >= 0) studentSessions[sIdx] = updated;
    final tIdx = tutorSessions.indexWhere((s) => s.id == updated.id);
    if (tIdx >= 0) tutorSessions[tIdx] = updated;
    notifyListeners();
  }

  // Inserta una sesión recién creada en la(s) lista(s) que correspondan al usuario actual. Lo usa ReservationGatewayViewModel tras crear.
  void addNewSession(Session created, String currentUserId) {
    if (created.studentId == currentUserId &&
        studentSessions.indexWhere((s) => s.id == created.id) < 0) {
      studentSessions.add(created);
    }
    if (created.tutorId == currentUserId &&
        tutorSessions.indexWhere((s) => s.id == created.id) < 0) {
      tutorSessions.add(created);
    }
    notifyListeners();
  }

  Future<void> loadPreviousSessions(String userId) async {
    previousSessions = await _loadSessions(
      cacheKey: 'previous_$userId',
      fetch: () => repository.getPreviousSessions(userId),
      current: previousSessions,
    );
  }

  void listenToFCM() {
    _fcmSubscription ??= FCMService.instance.notificationStream.listen((
      message,
    ) {
      final type = message.data['type'] as String?;
      switch (type) {
        case 'sesion':
        case 'nueva_sesion':
          if (studentSessions.isNotEmpty) {
            loadSessionsByStudent(studentSessions.first.studentId);
          }
          if (tutorSessions.isNotEmpty) {
            loadSessionsByTutor(tutorSessions.first.tutorId);
          }
          break;
      }
    });
  }

  @override
  void dispose() {
    _fcmSubscription?.cancel();
    super.dispose();
  }
}

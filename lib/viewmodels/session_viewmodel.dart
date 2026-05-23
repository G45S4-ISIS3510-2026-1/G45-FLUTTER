import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:g45_flutter/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:g45_flutter/repositories/session_repository.dart';
import 'package:g45_flutter/services/conection_service.dart';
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
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    if (ConnectionService().hasConnection) {
      try {
        final fetched = await repository.getByStudent(studentId);
        if (fetched != null) {
          studentSessions = fetched;
          await saveSessionsCache('student_sessions', studentSessions);
        }
      } catch (e) {
        print("Error en servidor, cayendo a caché: $e");
        await loadSessionsFromCache('student_sessions', isStudent: true);
      }
    } else {
      await loadSessionsFromCache('student_sessions', isStudent: true);
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadSessionsByTutor(String tutorId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    if (ConnectionService().hasConnection) {
      try {
        final fetched = await repository.getByTutor(tutorId);
        if (fetched != null) {
          tutorSessions = fetched;
          await saveSessionsCache('tutor_sessions', tutorSessions);
        }
      } catch (e) {
        print("Error en servidor, cayendo a caché: $e");
        await loadSessionsFromCache('tutor_sessions', isStudent: false);
      }
    } else {
      await loadSessionsFromCache('tutor_sessions', isStudent: false);
    }

    isLoading = false;
    notifyListeners();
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
      if (created != null) {
        studentSessions.add(created);
        notifyListeners();
      }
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

  Future<void> saveSessionsCache(String key, List<Session> sessions) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = sessions.map((s) => jsonEncode(s.toJson())).toList();
      await prefs.setStringList(key, jsonList);
    } catch (e) {
      print("Error guardando caché: $e");
    }
  }

  Future<void> loadSessionsFromCache(
    String key, {
    required bool isStudent,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String>? jsonList = prefs.getStringList(key);

      if (jsonList == null || jsonList.isEmpty) {
        if (isStudent)
          studentSessions = [];
        else
          tutorSessions = [];
        return;
      }

      final List<Session> tempSessions = [];
      for (var jsonStr in jsonList) {
        final decoded = jsonDecode(jsonStr);
        if (decoded != null && decoded is Map<String, dynamic>) {
          tempSessions.add(Session.fromJson(decoded));
        }
      }

      if (isStudent) {
        studentSessions = tempSessions;
      } else {
        tutorSessions = tempSessions;
      }
    } catch (e) {
      print("Error procesando caché: $e");
      if (isStudent)
        studentSessions = [];
      else
        tutorSessions = [];
    }
  }

  Future<void> loadPreviousSessions(String userId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    if (ConnectionService().hasConnection) {
      try {
        final fetched = await repository.getPreviousSessions(userId);

        previousSessions = fetched;

        await saveSessionsCache('previous_sessions', previousSessions);
      } catch (e) {
        print("Error en servidor, cayendo a caché: $e");

        await loadSessionsFromCache('previous_sessions', isStudent: true);

        previousSessions = studentSessions;
      }
    } else {
      await loadSessionsFromCache('previous_sessions', isStudent: true);

      previousSessions = studentSessions;
    }

    isLoading = false;
    notifyListeners();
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

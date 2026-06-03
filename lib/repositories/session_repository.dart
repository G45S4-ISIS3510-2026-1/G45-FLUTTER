import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/session.dart';

class SessionRepository {
  final String baseUrl = "${ApiConfig.baseUrl}/sessions";

  // POST createSession
  Future<Session> createSession(Session session) async {
    final url = Uri.parse("$baseUrl/");
    final resp = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(session.toJson()),
    );

    if (resp.statusCode != 201) {
      throw Exception("[${resp.statusCode}] ${resp.body}");
    }

    return Session.fromJson(jsonDecode(resp.body));
  }

  // GET getSessionById
  Future<Session> getSessionById(String id) async {
    final url = Uri.parse("$baseUrl/$id");
    final resp = await http.get(url);

    if (resp.statusCode != 200) {
      throw Exception("Error obteniendo sesión: ${resp.statusCode}");
    }

    return Session.fromJson(jsonDecode(resp.body));
  }

  // GET getAllSessions
  Future<List<Session>> getAllSessions() async {
    final url = Uri.parse(baseUrl);
    final resp = await http.get(url);

    if (resp.statusCode == 200) {
      final List data = jsonDecode(resp.body);
      return data.map((json) => Session.fromJson(json)).toList();
    }

    throw Exception("Error obteniendo sesiones: ${resp.statusCode}");
  }

  // GET getByStudent — solo red. El caching es responsabilidad de SessionCache
  // (cache-aside en el ViewModel), no un efecto colateral del catch.
  Future<List<Session>> getByStudent(String studentId) async {
    final url = Uri.parse("$baseUrl/by-student/$studentId");
    final resp = await http.get(url);

    if (resp.statusCode == 200) {
      final List data = jsonDecode(resp.body);
      return data.map((json) => Session.fromJson(json)).toList();
    }
    throw Exception(
      "Error obteniendo sesiones por estudiante: ${resp.statusCode}",
    );
  }

  // GET getByTutor — solo red (ver getByStudent).
  Future<List<Session>> getByTutor(String tutorId) async {
    final url = Uri.parse("$baseUrl/by-tutor/$tutorId");
    final resp = await http.get(url);

    if (resp.statusCode == 200) {
      final List data = jsonDecode(resp.body);
      return data.map((json) => Session.fromJson(json)).toList();
    }
    throw Exception(
      "Error obteniendo sesiones por tutor: ${resp.statusCode}",
    );
  }

  // UPDATE? cancelSession
  Future<Session> cancelSession(Session session, String participantId) async {
    final url = Uri.parse("$baseUrl/${session.id}/$participantId/cancel");
    final resp = await http.patch(url);

    if (resp.statusCode != 200) {
      throw Exception("Error cancelando sesión: ${resp.statusCode}");
    }

    return Session.fromJson(jsonDecode(resp.body));
  }

  // UPDATE? confirmSession
  Future<Session> confirmSession(
    Session session,
    String participantId,
    String verifCode,
  ) async {
    final url = Uri.parse(
      "$baseUrl/${session.id}/$participantId/confirm?verif_code=$verifCode",
    );
    final resp = await http.patch(url);

    if (resp.statusCode != 200) {
      throw Exception("Error confirmando sesión: ${resp.body}");
    }

    return Session.fromJson(jsonDecode(resp.body));
  }

  // GET previous sessions (history) — solo red.
  Future<List<Session>> getPreviousSessions(String userId) async {
    final url = Uri.parse("$baseUrl/previous/$userId");
    final resp = await http.get(url);

    if (resp.statusCode == 200) {
      final List data = jsonDecode(resp.body);

      return data.map((json) => Session.fromJson(json)).toList();
    }

    throw Exception("Error obteniendo sesiones previas: ${resp.statusCode}");
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:g45_flutter/config/api_config.dart';
import 'package:g45_flutter/models/session.dart';
import 'package:g45_flutter/viewmodels/auth_viewmodel.dart';
import 'package:g45_flutter/viewmodels/session_viewmodel.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AgendaViewModel extends ChangeNotifier {
  final SessionViewModel _sessionVM = SessionViewModel.instance;

  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _lastLoadedAt;

  // Si la agenda se cargó hace poco, no vale la pena volver a pegarle a la red
  // cada vez que el usuario entra al tab.
  static const _freshness = Duration(seconds: 30);

  AgendaViewModel() {
    // La agenda refleja la fuente única (SessionViewModel). Cuando ésta cambie
    // (create/confirm/cancel), la agenda re-renderiza sin necesidad de re-fetch.
    _sessionVM.addListener(_onSessionVMChanged);
  }

  void _onSessionVMChanged() => notifyListeners();

  @override
  void dispose() {
    _sessionVM.removeListener(_onSessionVMChanged);
    super.dispose();
  }

  List<Session> get studentSessions => _sessionVM.studentSessions;
  List<Session> get tutorSessions => _sessionVM.tutorSessions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Una lista tanto para las clases que tomaré y que dictaré
  List<Session> get allSessions {
    final List<Session> combined = [
      ..._sessionVM.studentSessions,
      ..._sessionVM.tutorSessions,
    ];
    // Ordenar por fecha
    combined.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return combined;
  }

  Future<void> loadAgenda({bool force = false}) async {
    if (!force &&
        _lastLoadedAt != null &&
        DateTime.now().difference(_lastLoadedAt!) < _freshness) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = AuthViewModel.instance.userCache;
      if (user == null) {
        throw Exception("No hay usuario autenticado.");
      }

      // Cargas en paralelo con Future.wait para no bloquear el UI thread.
      await Future.wait([
        _sessionVM.loadSessionsByStudent(user.id!),
        _sessionVM.loadSessionsByTutor(user.id!),
      ]);
      _lastLoadedAt = DateTime.now();
    } catch (e) {
      _errorMessage = "Error cargando la agenda: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // BQ Sprint 3 — Embudo de reservas. Devuelve scheduled/confirmed/cancelled
  // del usuario. Cachea el último payload en SharedPreferences para mostrar
  // datos cuando no hay conexión.
  Future<Map<String, dynamic>?> loadFunnelStats(String userId) async {
    final url = Uri.parse(
      "${ApiConfig.analyticsUrl}/analytics/reports/booking-funnel/$userId",
    );
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = "funnel_$userId";

    try {
      final resp = await http.get(url);
      if (resp.statusCode == 200) {
        await prefs.setString(cacheKey, resp.body);
        return jsonDecode(resp.body) as Map<String, dynamic>;
      }
    } catch (_) {}

    final cached = prefs.getString(cacheKey);
    if (cached != null) {
      return jsonDecode(cached) as Map<String, dynamic>;
    }
    return null;
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:g45_flutter/data/notifiers.dart';
import 'package:g45_flutter/models/booking_insight.dart';
import 'package:g45_flutter/models/session.dart';
import 'package:g45_flutter/services/booking_insight_service.dart';
import 'package:g45_flutter/viewmodels/agenda_viewmodel.dart';
import 'package:g45_flutter/widgets/offline_banner.dart';
import 'package:g45_flutter/viewmodels/auth_viewmodel.dart';
import 'package:g45_flutter/views/pages/reservation/reservation_detail_page.dart';
import 'package:g45_flutter/widgets/date_card_widget.dart';
import 'package:g45_flutter/widgets/gradient_background.dart';
import 'package:g45_flutter/widgets/session_card_widget.dart';
import 'package:provider/provider.dart';
import 'package:g45_flutter/services/analytics_service.dart';

class AgendaPage extends StatefulWidget {
  const AgendaPage({super.key});

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  late DateTime _selectedDate;
  late DateTime _weekStart;
  StreamSubscription<BookingInsight>? _insightSub;
  BookingInsight? _insight;
  DateTime? agendaStartTime;

  static const _months = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static const _dayFull = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  @override
  void initState() {
    super.initState();

    agendaStartTime = DateTime.now();

    final today = DateTime.now();
    _selectedDate = DateTime(today.year, today.month, today.day);
    _weekStart = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1),
    );

    // El Isolate emite el insight calculado; la UI solo escucha y redibuja.
    _insightSub = BookingInsightService().insightStream.listen((insight) {
      if (mounted) setState(() => _insight = insight);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = Provider.of<AgendaViewModel>(context, listen: false);
      vm.loadAgenda();
      final uid = AuthViewModel.instance.userCache?.id;
      if (uid != null) {
        BookingInsightService().refresh(uid);
      }
    });

    selectedPageNotifier.addListener(onTabChanged);
  }

  void onTabChanged() {
    if (selectedPageNotifier.value == 2 && mounted) {
      final vm = Provider.of<AgendaViewModel>(context, listen: false);
      vm.loadAgenda();
      final uid = AuthViewModel.instance.userCache?.id;
      if (uid != null) {
        BookingInsightService().refresh(uid);
      }
    }
  }

  @override
  void dispose() {
    final secondsSpent = DateTime.now().difference(agendaStartTime!).inSeconds;

    AnalyticsService.instance.logEvent("time_spent_agenda", {
      "seconds": secondsSpent,
    });

    selectedPageNotifier.removeListener(onTabChanged);
    _insightSub?.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final viewModel = Provider.of<AgendaViewModel>(context);
    final userId = AuthViewModel.instance.userCache?.id ?? '';

    final weekDays = List.generate(7, (i) {
      final d = _weekStart.add(Duration(days: i));
      return DateTime(d.year, d.month, d.day);
    });

    final filtered = viewModel.allSessions.where((s) {
      final d = s.scheduledAt;
      return d.year == _selectedDate.year &&
          d.month == _selectedDate.month &&
          d.day == _selectedDate.day;
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(
          'Mi Agenda',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // BANNER OFFLINE — vista protegida ante eventual connectivity
              const OfflineBanner(
                message: 'Sin conexión — mostrando agenda guardada',
              ),

              // BQ Sprint 4 — INSIGHT DE RESERVAS (calculado en Isolate)
              _buildInsightCard(colors),

              // HEADER MES
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_months[_selectedDate.month - 1]}, ${_selectedDate.year}',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.chevron_left,
                            color: colors.onSurfaceVariant,
                          ),
                          onPressed: () => setState(
                            () => _weekStart = _weekStart.subtract(
                              const Duration(days: 7),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.chevron_right,
                            color: colors.onSurfaceVariant,
                          ),
                          onPressed: () => setState(
                            () => _weekStart = _weekStart.add(
                              const Duration(days: 7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // DÍAS
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: weekDays.map((date) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: DateCardWidget(
                        date: date,
                        selectedDate: _selectedDate,
                        onSelected: (d) => setState(() => _selectedDate = d),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 12),

              // TEXTO FECHA + COUNT
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_dayFull[_selectedDate.weekday - 1]}, ${_selectedDate.day} de ${_months[_selectedDate.month - 1]}',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                    if (!viewModel.isLoading)
                      Text(
                        '${filtered.length} SESIONES',
                        style: TextStyle(
                          color: colors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              Expanded(child: _buildList(viewModel, filtered, userId)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInsightCard(ColorScheme colors) {
    final insight = _insight;
    if (insight == null || insight.isEmpty) return const SizedBox.shrink();

    final userPct = (insight.confirmRate * 100).round();
    final platPct = (insight.platformConfirmRate * 100).round();
    final betterThanPlatform =
        insight.confirmRate >= insight.platformConfirmRate;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Titular accionable (el "impacto" que produce el Isolate).
            Row(
              children: [
                Icon(
                  insight.riskCount > 0
                      ? Icons.warning_amber_rounded
                      : Icons.insights,
                  size: 18,
                  color: insight.riskCount > 0 ? Colors.orange : colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    insight.headline,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _funnelStat('Agendadas', insight.scheduled, colors.primary),
                _funnelStat('Confirmadas', insight.confirmed, Colors.green),
                _funnelStat('Canceladas', insight.cancelled, Colors.red),
                _funnelStat('Vencidas', insight.expired, Colors.grey),
              ],
            ),
            if (insight.platformConfirmRate > 0) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    betterThanPlatform
                        ? Icons.trending_up
                        : Icons.trending_down,
                    size: 16,
                    color: betterThanPlatform ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Confirmación $userPct% · plataforma $platPct%'
                    '${insight.medianHoursToConfirm > 0 ? ' · confirmas en ~${insight.medianHoursToConfirm.round()}h' : ''}',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _funnelStat(String label, int value, Color color) {
    return Column(
      children: [
        Text(
          '$value',
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildList(
    AgendaViewModel viewModel,
    List<Session> filtered,
    String userId,
  ) {
    final colors = Theme.of(context).colorScheme;

    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.errorMessage != null) {
      return Center(
        child: Text(
          viewModel.errorMessage!,
          style: TextStyle(color: colors.error),
        ),
      );
    }

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.calendar_today,
              size: 64,
              color: colors.onSurfaceVariant.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No hay sesiones para este día',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final session = filtered[index];

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: SessionCardWidget(
            session: session,
            isTutor: session.tutorId == userId,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ReservationDetailPage(session: session),
                ),
              );
              if (!mounted) return;
              final uid = AuthViewModel.instance.userCache?.id;
              if (uid != null) {
                BookingInsightService().refresh(uid);
              }
            },
          ),
        );
      },
    );
  }
}

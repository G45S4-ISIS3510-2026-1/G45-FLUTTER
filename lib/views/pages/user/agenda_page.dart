import 'dart:async';

import 'package:flutter/material.dart';
import 'package:g45_flutter/data/notifiers.dart';
import 'package:g45_flutter/models/session.dart';
import 'package:g45_flutter/services/conection_service.dart';
import 'package:g45_flutter/viewmodels/agenda_viewmodel.dart';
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
  bool _isOffline = false;
  StreamSubscription<bool>? _connSub;
  Future<Map<String, dynamic>?>? _funnelFuture;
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

    _isOffline = !ConnectionService().hasConnection;
    _connSub = ConnectionService().connectionStream.listen((online) {
      if (mounted) setState(() => _isOffline = !online);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = Provider.of<AgendaViewModel>(context, listen: false);
      vm.loadAgenda();
      final uid = AuthViewModel.instance.userCache?.id;
      if (uid != null) {
        setState(() => _funnelFuture = vm.loadFunnelStats(uid));
      }
    });

    selectedPageNotifier.addListener(onTabChanged);
  }

  void onTabChanged() {
    if (selectedPageNotifier.value == 2 && mounted) {
      Provider.of<AgendaViewModel>(context, listen: false).loadAgenda();
    }
  }

  @override
  void dispose() {
    final secondsSpent = DateTime.now().difference(agendaStartTime!).inSeconds;

    AnalyticsService.instance.logEvent("time_spent_agenda", {
      "seconds": secondsSpent,
    });

    selectedPageNotifier.removeListener(onTabChanged);
    _connSub?.cancel();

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
              // 🔹 BANNER OFFLINE — vista protegida ante eventual connectivity
              if (_isOffline)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  color: Colors.orange.shade700,
                  child: const Row(
                    children: [
                      Icon(Icons.cloud_off, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Sin conexión – mostrando agenda guardada',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),

              // 🔹 BQ EMBUDO DE RESERVAS (Sprint 3)
              FutureBuilder<Map<String, dynamic>?>(
                future: _funnelFuture,
                builder: (ctx, snap) {
                  final data = snap.data;
                  if (data == null) return const SizedBox.shrink();
                  final scheduled = data['scheduled'] ?? 0;
                  final confirmed = data['confirmed'] ?? 0;
                  final cancelled = data['cancelled'] ?? 0;
                  final expired = data['expired'] ?? 0;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _funnelStat('Agendadas', scheduled, colors.primary),
                          _funnelStat('Confirmadas', confirmed, Colors.green),
                          _funnelStat('Canceladas', cancelled, Colors.red),
                          _funnelStat('Vencidas', expired, Colors.grey),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // 🔹 HEADER MES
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

              // 🔹 DÍAS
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

              // 🔹 TEXTO FECHA + COUNT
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
          child: GestureDetector(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ReservationDetailPage(session: session),
                ),
              );
              // Al volver del detalle, refresca el embudo (la lista ya está
              // sincronizada vía SessionViewModel).
              if (!mounted) return;
              final vm = Provider.of<AgendaViewModel>(context, listen: false);
              final uid = AuthViewModel.instance.userCache?.id;
              if (uid != null) {
                setState(() => _funnelFuture = vm.loadFunnelStats(uid));
              }
            },

            child: SessionCardWidget(
              session: session,
              isTutor: session.tutorId == userId,
            ),
          ),
        );
      },
    );
  }
}

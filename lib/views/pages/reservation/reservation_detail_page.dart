import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:g45_flutter/models/session.dart';
import 'package:g45_flutter/viewmodels/reservation_detail_viewmodel.dart';
import 'package:g45_flutter/widgets/gradient_background.dart';
import 'package:g45_flutter/widgets/qr_code_widget.dart';
import 'package:g45_flutter/widgets/session_card_widget.dart';
import 'package:g45_flutter/widgets/simple_user_card_widget.dart';
import 'package:g45_flutter/viewmodels/auth_viewmodel.dart';

class ReservationDetailPage extends StatefulWidget {
  const ReservationDetailPage({super.key, required this.session});

  final Session session;

  @override
  State<ReservationDetailPage> createState() => ReservationDetailPageState();
}

class ReservationDetailPageState extends State<ReservationDetailPage> {
  final ReservationDetailViewModel viewModel = ReservationDetailViewModel();
  late bool isTutorView;
  late String currentUserId;

  @override
  void initState() {
    super.initState();
    currentUserId = AuthViewModel.instance.userCache!.id;
    isTutorView = widget.session.tutorId == currentUserId;
    
    viewModel.loadParticipants(
      widget.session.tutorId,
      widget.session.studentId,
    );
    viewModel.addListener(_onViewModelChanged);
  }

  void _onViewModelChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    viewModel.removeListener(_onViewModelChanged);
    super.dispose();
  }

  Session get _session => viewModel.updatedSession ?? widget.session;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Detalle de Reserva'),
        leading: BackButton(
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  Text(
                    'Detalle de Reserva',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 16),
                  Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.tertiary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _session.status.toUpperCase(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  Column(
                    children: [
                      SessionCardWidget(session: _session),
                      SizedBox(height: 16),
                      if (viewModel.isLoading)
                        CircularProgressIndicator()
                      else if (viewModel.errorMessage != null)
                        Text(
                          viewModel.errorMessage!,
                          style: TextStyle(color: Colors.red),
                        )
                      else ...[
                        if (viewModel.tutor != null)
                          SimpleUserCardWidget(
                            user: viewModel.tutor!,
                            isTutor: true,
                          ),
                        SizedBox(height: 16),
                        if (viewModel.student != null)
                          SimpleUserCardWidget(
                            user: viewModel.student!,
                            isTutor: false,
                          ),
                      ],
                      if (_session.status == 'Pendiente') ...[
                        SizedBox(height: 16),
                        QrCodeWidget(
                          verifCode: _session.verifCode,
                          isTutor: isTutorView,
                          onCodeScanned: (code) async {
                            final messenger = ScaffoldMessenger.of(context);
                            final connectivity = await Connectivity().checkConnectivity();
                            if (connectivity.every((r) => r == ConnectivityResult.none)) {
                              messenger.showSnackBar(
                                const SnackBar(content: Text("Sin conexión a internet")),
                              );
                              return;
                            }
                            viewModel.confirmSession(widget.session, currentUserId, code);
                          },
                        ),
                        SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          label: const Text(
                            'Volver sin confirmar',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey.shade600,
                            minimumSize: const Size(double.infinity, 48),
                          ),
                        ),
                        SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) {
                                return AlertDialog(
                                  title: Text('Cancelar reserva'),
                                  content: Text(
                                    '¿Está seguro de que desea cancelar la reserva?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(context);
                                      },
                                      child: Text('No, volver'),
                                    ),
                                    TextButton(
                                      onPressed: () async {
                                        final messenger = ScaffoldMessenger.of(context);
                                        final navigator = Navigator.of(context);
                                        final connectivity = await Connectivity().checkConnectivity();
                                        if (connectivity.every((r) => r == ConnectivityResult.none)) {
                                          messenger.showSnackBar(
                                            const SnackBar(content: Text("Sin conexión a internet")),
                                          );
                                          return;
                                        }
                                        navigator.pop();
                                        viewModel.cancelSession(
                                          widget.session,
                                          currentUserId,
                                        );
                                      },
                                      child: Text('Sí, cancelar'),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                          child: Text(
                            'Cancelar Reserva',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

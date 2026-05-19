import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:g45_flutter/viewmodels/auth_viewmodel.dart';
import 'package:g45_flutter/viewmodels/pqr_viewmodel.dart';

import 'package:g45_flutter/widgets/pqr/pqr_history_list.dart';

class PqrHistoryPage extends StatefulWidget {
  const PqrHistoryPage({super.key});

  @override
  State<PqrHistoryPage> createState() => _PqrHistoryPageState();
}

class _PqrHistoryPageState extends State<PqrHistoryPage> {

  @override
  void initState() {
    super.initState();

    Future.microtask(() async {
      final authVM =
          Provider.of<AuthViewModel>(context, listen: false);

      final pqrVM =
          Provider.of<PqrViewModel>(context, listen: false);

      final user = await authVM.getUserCache();

      if (user != null) {
        await pqrVM.loadPqrs(user.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {

    final pqrVM = context.watch<PqrViewModel>();

    return Scaffold(
      backgroundColor: const Color(0xFF0D1B2A),

      body: SafeArea(
        child: Column(
          children: [

            //-----------------------------------
            // HEADER
            //-----------------------------------
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              child: Row(
                children: [

                  IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(width: 8),

                  const Text(
                    "Historial PQRs",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            //-----------------------------------
            // BODY
            //-----------------------------------
            Expanded(
              child: pqrVM.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )

                  : pqrVM.pqrs.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [

                              Icon(
                                Icons.report_problem_outlined,
                                size: 90,
                                color: Colors.white54,
                              ),

                              SizedBox(height: 20),

                              Text(
                                "No tienes PQRs",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        )

                      : PqrHistoryList(
                          pqrs: pqrVM.pqrs,
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
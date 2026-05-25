import 'dart:async';
import 'dart:isolate';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class ConnectionService {
  static final ConnectionService instance = ConnectionService.internal();
  factory ConnectionService() => instance;
  ConnectionService.internal();

  bool hasConnection = true;
  Timer? timer;
  Isolate? isolate;
  ReceivePort? receivePort;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _initialized = false;

  final StreamController<bool> connectionController =
      StreamController<bool>.broadcast();
  Stream<bool> get connectionStream => connectionController.stream;

  void initialize() {
    if (_initialized) return;
    _initialized = true;

    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      checkRealConnection();
    });

    timer = Timer.periodic(const Duration(seconds: 5), (time) {
      checkRealConnection();
    });

    checkRealConnection();
    startIsolate();
  }

  Future<void> startIsolate() async {
    receivePort = ReceivePort();

    isolate = await Isolate.spawn(
      isolateCheckConnection,
      receivePort!.sendPort,
    );

    receivePort!.listen((message) {
      if (message is bool && message != hasConnection) {
        updateStateConnection(message);
      }
    });
  }

  static Future<void> isolateCheckConnection(SendPort sendPort) async {
    while (true) {
      await Future.delayed(const Duration(seconds: 10));
      try {
        final isAlive = await InternetConnection().hasInternetAccess;
        sendPort.send(isAlive);
      } catch (e) {
        sendPort.send(false);
      }
    }
  }

  Future<void> checkRealConnection() async {
    try {
      bool isAlive = await InternetConnection().hasInternetAccess;
      if (isAlive != hasConnection) {
        updateStateConnection(isAlive);
      }
    } catch (e) {
      updateStateConnection(false);
    }
  }

  void updateStateConnection(bool newState) {
    hasConnection = newState;
    connectionController.add(newState);
  }

  Future<bool> checkAndExecute(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    await checkRealConnection();

    if (!hasConnection) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sin conexión a internet'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }

    await action();
    return true;
  }

  Future<void> dispose() async {
    timer?.cancel();
    receivePort?.close();
    isolate?.kill(priority: Isolate.immediate);
    await _connectivitySubscription?.cancel();
    await connectionController.close();
  }
}

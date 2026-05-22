import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

final FlutterLocalNotificationsPlugin localNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await showFCMNotification(message);
}

@pragma('vm:entry-point')
void onBackgroundNotificationTap(NotificationResponse response) {
  debugPrint('[FCM] background tap → sessionId: ${response.payload}');
}

Future<Uint8List> downloadImage(String url) async {
  final response = await http.get(Uri.parse(url));
  return response.bodyBytes;
}

Future<void> showFCMNotification(RemoteMessage message) async {
  final title =
      message.notification?.title ?? titleFromNotificationType(message.data['type']);
  final body = message.notification?.body ?? '';
  final imageUrl = message.data['imageUrl'] as String?;

  AndroidNotificationDetails androidDetails;

  if (imageUrl != null && imageUrl.isNotEmpty) {
    final bytes = await compute(downloadImage, imageUrl);
    androidDetails = AndroidNotificationDetails(
      'tutoring_channel',
      'Tutorías',
      channelDescription: 'Notificaciones de sesiones y tutores',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigPictureStyleInformation(
        ByteArrayAndroidBitmap(bytes),
        contentTitle: title,
        summaryText: body,
      ),
    );
  } else {
    androidDetails = const AndroidNotificationDetails(
      'tutoring_channel',
      'Tutorías',
      channelDescription: 'Notificaciones de sesiones y tutores',
      importance: Importance.high,
      priority: Priority.high,
    );
  }

  await localNotificationsPlugin.show(
    id: message.hashCode,
    title: title,
    body: body,
    notificationDetails: NotificationDetails(android: androidDetails),
    payload: message.data['sessionId'],
  );
}

String titleFromNotificationType(String? type) {
  switch (type) {
    case 'PRICE_CHANGE':        return 'Cambio de precio';
    case 'SESSION_SCHEDULED':   return 'Sesión agendada';
    case 'SESSION_CONFIRMED':   return 'Sesión confirmada';
    case 'SESSION_CANCELLED':   return 'Sesión cancelada';
    case 'SESSION_EXPIRING':    return 'Sesión por vencer';
    case 'AVAILABILITY_CHANGE': return 'Cambio de disponibilidad';
    case 'NEW_REVIEW':          return 'Nueva reseña';
    default:                    return 'Notificación';
  }
}

class FCMService {
  FCMService._();
  static final FCMService instance = FCMService._();

  final StreamController<RemoteMessage> streamController =
      StreamController<RemoteMessage>.broadcast();
  Stream<RemoteMessage> get notificationStream => streamController.stream;

  Future<void> initialize() async {
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await localNotificationsPlugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: onForegroundNotificationTap,
      onDidReceiveBackgroundNotificationResponse: onBackgroundNotificationTap,
    );

    final androidPlugin = localNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        'tutoring_channel',
        'Tutorías',
        description: 'Notificaciones de sesiones y tutores',
        importance: Importance.high,
      ),
    );

    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    FirebaseMessaging.onMessage.listen((message) {
      showFCMNotification(message);
      streamController.add(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen(handleNotificationTap);

    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) handleNotificationTap(initial);
  }

  void handleNotificationTap(RemoteMessage message) {
    final type = message.data['type'] as String?;
    final sessionId = message.data['sessionId'] as String?;
    debugPrint('[FCM] tap → type: $type, sessionId: $sessionId');
  }

  void onForegroundNotificationTap(NotificationResponse response) {
    final sessionId = response.payload;
    debugPrint('[FCM] foreground tap → sessionId: $sessionId');
  }
}
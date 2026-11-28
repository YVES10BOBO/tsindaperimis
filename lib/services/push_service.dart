import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../data/content_repository.dart';
import 'reminder_service.dart';

/// Ubutumwa bugera kuri telefoni (Firebase Cloud Messaging).
///
/// Nothing is sent to Firebase until the learner turns this on. Every phone
/// that did joins the topic [topic], so a message to that topic reaches all of
/// them and no list of phones has to be stored.
class PushService {
  PushService._();

  static const String topic = 'all';
  static const Duration _wait = Duration(seconds: 10);

  static bool _ready = false;

  static Future<void> _init() async {
    if (_ready) return;
    // Reads android/app/google-services.json.
    await Firebase.initializeApp();
    // While the app is open Android shows nothing by itself.
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      unawaited(ContentRepository.instance.refreshNotifications());
      final RemoteNotification? n = message.notification;
      if (n != null) {
        unawaited(ReminderService.showMessage(n.title ?? '', n.body ?? ''));
      }
    });
    _ready = true;
  }

  /// Asks permission and starts receiving. False when the learner refuses or
  /// Firebase is not available.
  static Future<bool> enable() async {
    try {
      await _init();
      final NotificationSettings settings =
          await FirebaseMessaging.instance.requestPermission();
      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        return false;
      }
    } catch (error) {
      debugPrint('Push could not be turned on: $error');
      return false;
    }
    unawaited(start());
    return true;
  }

  /// Joins the topic; also run at every launch, in case it failed offline.
  static Future<void> start() async {
    try {
      await _init();
      await FirebaseMessaging.instance.setAutoInitEnabled(true);
      await FirebaseMessaging.instance.subscribeToTopic(topic).timeout(_wait);
    } catch (error) {
      debugPrint('Push subscription failed, will retry later: $error');
    }
  }

  /// Stops receiving and removes this phone's Firebase address.
  static Future<void> disable() async {
    try {
      await _init();
      await FirebaseMessaging.instance.setAutoInitEnabled(false);
      await FirebaseMessaging.instance
          .unsubscribeFromTopic(topic)
          .timeout(_wait);
      await FirebaseMessaging.instance.unregister().timeout(_wait);
    } catch (error) {
      debugPrint('Push could not be turned off completely: $error');
    }
  }
}

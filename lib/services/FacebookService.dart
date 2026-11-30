import 'package:facebook_app_events/facebook_app_events.dart';

class FacebookService {
  static final FacebookAppEvents _facebookAppEvents = FacebookAppEvents();

  static FacebookAppEvents get instance => _facebookAppEvents;

  static Future<void> initialize() async {
    try {
      await _facebookAppEvents.setAutoLogAppEventsEnabled(true);
      await _facebookAppEvents.setAdvertiserTracking(enabled: true);
    } catch (e) {
      // Ignore or log error
    }
  }

  static Future<void> logEvent({
    required String name,
    Map<String, dynamic>? parameters,
  }) async {
    try {
      await _facebookAppEvents.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (e) {
      // Ignore or log error
    }
  }
}

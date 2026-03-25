import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/notifications/notification_service.dart';
import 'package:momentum_app/features/settings/state/reminder_preferences_provider.dart';

final notificationSyncProvider = Provider<NotificationSyncController>((ref) {
  return NotificationSyncController(ref);
});

class NotificationSyncController {
  NotificationSyncController(this.ref);

  final Ref ref;

  Future<void> syncReminderNotifications() async {
    final reminderPrefs = ref.read(reminderPreferencesProvider);

    await NotificationService.instance.initialize();
    await NotificationService.instance.requestPermissions();
    await NotificationService.instance.cancelAllPlannerNotifications();

    if (reminderPrefs.dailyReminderEnabled) {
      await NotificationService.instance.scheduleDailyPlannerReminder(
        hour: reminderPrefs.dailyReminderHour,
        minute: reminderPrefs.dailyReminderMinute,
      );
    }
  }
}
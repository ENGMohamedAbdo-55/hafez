# Hafez (حافظ) — Local Notifications

## Architecture
- `NotificationGateway` (`lib/core/notifications/notification_service.dart`) abstracts `flutter_local_notifications` so all business logic and reconciliation can be tested deterministically with fakes.
- Uses `timezone` + `flutter_timezone` to schedule notifications in the device's local timezone (falling back safely to `Africa/Cairo` or `UTC` if native timezone lookup is unavailable).

## Notification Sources
1. **Custom Reminders (`rem_<id>`)**: Scheduled at `reminder.scheduledDate` when `isActive && !isCompleted && scheduledDate.isAfter(now)`.
2. **Warranty Expiration Alerts (`war_<id>`)**: Scheduled at 09:00 AM on `endDate - settings.warrantyReminderDaysBefore` when enabled and in the future.
3. **Upcoming Maintenance (`mnt_<id>`)**: Scheduled at 09:00 AM on `record.nextMaintenanceDate` when enabled and in the future.

## Synchronization & Reconciliation
`AppServices.reconcileNotifications()` runs:
- On every application startup (`main.dart`)
- Whenever notification settings, locale, reminders, warranties, or maintenance schedules are updated
- After backup restoration

It cancels pending OS schedules and re-registers all valid future schedules derived from Hive, preventing orphaned or lost alarms after device reboots or OS updates.

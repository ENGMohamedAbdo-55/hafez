import 'package:hafez/core/notifications/notification_service.dart';

class FakeScheduledNotification {
  const FakeScheduledNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    this.payload,
  });

  final int id;
  final String title;
  final String body;
  final DateTime scheduledDate;
  final String? payload;
}

class FakeNotificationGateway implements NotificationGateway {
  bool initialized = false;
  bool permissionGranted = true;
  final Map<int, FakeScheduledNotification> scheduled =
      <int, FakeScheduledNotification>{};
  final List<int> cancelledIds = <int>[];
  int cancelAllCount = 0;

  @override
  Future<void> init({void Function(String? payload)? onNotificationTap}) async {
    initialized = true;
  }

  @override
  Future<bool> requestPermissions() async => permissionGranted;

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    if (!scheduledDate.isAfter(DateTime.now())) return;
    scheduled[id] = FakeScheduledNotification(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      payload: payload,
    );
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
    scheduled.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCount++;
    scheduled.clear();
  }

  @override
  Future<List<int>> getPendingNotificationIds() async =>
      scheduled.keys.toList();
}

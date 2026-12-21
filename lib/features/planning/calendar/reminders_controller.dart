import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/services/notifications_service.dart';
import '../../../core/utils/id.dart';
import '../../../data/local/database.dart';

/// Persists calendar reminders and schedules their local notification.
class RemindersController {
  RemindersController(this._ref);

  final Ref _ref;

  Future<void> addReminder({
    required String targetType,
    String? targetId,
    required DateTime triggerAt,
    String? message,
  }) async {
    final id = generateId();
    await _ref
        .read(calendarRepositoryProvider)
        .insertReminder(
          RemindersCompanion.insert(
            id: id,
            targetType: targetType,
            targetId: targetId ?? '',
            triggerAt: triggerAt,
            message: Value(message),
          ),
        );
    await NotificationsService.instance.schedule(
      id: id.hashCode & 0x7fffffff,
      title: 'FlowPilot',
      body: message ?? 'Recordatorio',
      at: triggerAt,
    );
  }

  Future<void> deleteReminder(String id) async {
    await _ref.read(calendarRepositoryProvider).deleteReminder(id);
  }
}

final remindersControllerProvider = Provider<RemindersController>(
  (ref) => RemindersController(ref),
);

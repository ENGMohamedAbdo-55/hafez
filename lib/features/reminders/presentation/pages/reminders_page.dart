import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/constants/app_colors.dart';
import '../../../../core/utils/constants/route_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/helpers/date_formatter.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../../core/utils/widgets/confirm_dialog.dart';
import '../../../../core/utils/widgets/empty_state_widget.dart';
import '../../../../core/utils/widgets/status_badge.dart';
import '../../domain/entities/reminder_entity.dart';
import '../cubit/reminders_cubit.dart';
import '../cubit/reminders_state.dart';

class RemindersPage extends StatelessWidget {
  const RemindersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.localeCode;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('reminders.title'.tr()),
          bottom: TabBar(
            tabs: <Widget>[
              Tab(text: 'reminders.upcoming'.tr()),
              Tab(text: 'reminders.completed'.tr()),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push(RouteConstants.reminderAdd),
          icon: const Icon(Icons.add_alarm_rounded),
          label: Text('reminders.add_title'.tr()),
        ),
        body: BlocBuilder<RemindersCubit, RemindersState>(
          builder: (context, state) {
            if (state.status == RemindersStatus.loading &&
                state.reminders.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            final upcoming = state.upcomingReminders;
            final completed = state.completedReminders;

            return TabBarView(
              children: <Widget>[
                _ReminderList(
                  reminders: upcoming,
                  state: state,
                  localeCode: locale,
                  emptyTitle: 'reminders.empty_upcoming_title'.tr(),
                  emptySubtitle: 'reminders.empty_upcoming_subtitle'.tr(),
                ),
                _ReminderList(
                  reminders: completed,
                  state: state,
                  localeCode: locale,
                  emptyTitle: 'reminders.empty_completed_title'.tr(),
                  emptySubtitle: 'reminders.empty_completed_subtitle'.tr(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ReminderList extends StatelessWidget {
  const _ReminderList({
    required this.reminders,
    required this.state,
    required this.localeCode,
    required this.emptyTitle,
    required this.emptySubtitle,
  });

  final List<ReminderEntity> reminders;
  final RemindersState state;
  final String localeCode;
  final String emptyTitle;
  final String emptySubtitle;

  @override
  Widget build(BuildContext context) {
    if (reminders.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.notifications_none_rounded,
        title: emptyTitle,
        subtitle: emptySubtitle,
        actionLabel: 'reminders.add_title'.tr(),
        onAction: () => context.push(RouteConstants.reminderAdd),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<RemindersCubit>().loadReminders(),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: reminders.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final reminder = reminders[index];
          final assetName = reminder.assetId != null
              ? state.assetsById[reminder.assetId!]?.name
              : null;
          final theme = Theme.of(context);

          return AppCard(
            onTap: () => context.push(
              RouteConstants.reminderEdit.replaceFirst(':id', reminder.id),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    IconButton(
                      tooltip: reminder.isCompleted
                          ? 'reminders.mark_pending'.tr()
                          : 'reminders.mark_completed'.tr(),
                      onPressed: () => context
                          .read<RemindersCubit>()
                          .toggleCompleted(reminder),
                      icon: Icon(
                        reminder.isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: reminder.isCompleted
                            ? AppColors.success
                            : theme.colorScheme.primary,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            reminder.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              decoration: reminder.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            DateFormatter.formatDateTime(
                              reminder.scheduledDate,
                              localeCode,
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: reminder.isOverdue
                                  ? AppColors.error
                                  : theme.colorScheme.onSurfaceVariant,
                              fontWeight: reminder.isOverdue
                                  ? FontWeight.w700
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!reminder.isCompleted)
                      Switch.adaptive(
                        value: reminder.isActive,
                        onChanged: (_) => context
                            .read<RemindersCubit>()
                            .toggleActive(reminder),
                      ),
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline,
                        color: theme.colorScheme.error,
                      ),
                      onPressed: () => _delete(context, reminder),
                    ),
                  ],
                ),
                if (assetName != null || reminder.isOverdue) ...<Widget>[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: <Widget>[
                      if (assetName != null)
                        StatusBadge(
                          label: assetName,
                          color: theme.colorScheme.primary,
                          icon: Icons.devices_other_rounded,
                        ),
                      if (reminder.isOverdue)
                        StatusBadge(
                          label: 'reminders.overdue'.tr(),
                          color: AppColors.error,
                        ),
                    ],
                  ),
                ],
                if (reminder.description.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    reminder.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _delete(BuildContext context, ReminderEntity reminder) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'reminders.delete_title'.tr(),
      message: 'reminders.delete_message'.tr(),
      confirmLabel: 'common.delete'.tr(),
    );
    if (!confirmed || !context.mounted) return;
    final ok = await context.read<RemindersCubit>().deleteReminder(reminder);
    if (context.mounted && ok) {
      context.showSuccessSnackBar('common.success_deleted'.tr());
    }
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../notifications/presentation/providers/notification_settings_controller.dart';
import '../../../profile/presentation/widgets/profile_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminders = ref.watch(notificationSettingsProvider);
    final notificationController =
        ref.read(notificationSettingsProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Profile', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const ProfileCard(),
            const SizedBox(height: 28),
            
            Text('Reminders', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.notifications_active_rounded, color: Colors.amber),
                title: const Text('Daily Review Reminder'),
                subtitle: const Text('Get a daily alert to organize and complete tasks.'),
                value: reminders.enabled,
                onChanged:
                    reminders.isSaving ? null : notificationController.setEnabled,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: Icon(Icons.schedule_rounded, color: theme.colorScheme.primary),
                title: const Text('Reminder Time'),
                subtitle: Text(reminders.time.format(context)),
                trailing: const Icon(Icons.chevron_right_rounded),
                enabled: !reminders.isSaving,
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: reminders.time,
                  );
                  if (picked != null) {
                    await notificationController.setTime(picked);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

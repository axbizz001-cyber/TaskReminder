import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/sanitizers/input_sanitizer.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/validators/task_validators.dart';
import '../../domain/entities/task.dart';
import '../providers/tasks_providers.dart';

class TaskEditorScreen extends ConsumerStatefulWidget {
  const TaskEditorScreen({super.key, this.task});

  final Task? task;

  @override
  ConsumerState<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends ConsumerState<TaskEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  
  bool _hasDueDate = false;
  DateTime? _dueDate;
  
  bool _hasReminder = false;
  DateTime? _remindAt;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _descController = TextEditingController(text: widget.task?.description ?? '');
    
    if (widget.task?.dueDate != null) {
      _hasDueDate = true;
      _dueDate = widget.task!.dueDate;
    } else {
      _dueDate = DateTime.now().add(const Duration(days: 1)); // Default tomorrow
    }

    if (widget.task?.remindAt != null) {
      _hasReminder = true;
      _remindAt = widget.task!.remindAt;
    } else {
      _remindAt = DateTime.now().add(const Duration(hours: 1)); // Default 1 hour from now
    }

    _titleController.addListener(_onChanged);
    _descController.addListener(_onChanged);
  }

  @override
  void dispose() {
    _titleController.removeListener(_onChanged);
    _descController.removeListener(_onChanged);
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  bool get _canSave {
    return TaskValidators.canSave(
          title: _titleController.text,
          description: _descController.text,
        ) &&
        !_saving;
  }

  Future<void> _pickDueDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (pickedDate == null) return;

    if (!mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueDate ?? DateTime.now()),
    );
    if (pickedTime == null) return;

    setState(() {
      _dueDate = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _pickReminderTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _remindAt ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (pickedDate == null) return;

    if (!mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_remindAt ?? DateTime.now()),
    );
    if (pickedTime == null) return;

    setState(() {
      _remindAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    await ref.read(tasksControllerProvider.notifier).save(
          id: widget.task?.id,
          title: InputSanitizer.sanitize(_titleController.text),
          description: InputSanitizer.sanitize(_descController.text),
          isCompleted: widget.task?.isCompleted ?? false,
          dueDate: _hasDueDate ? _dueDate : null,
          remindAt: _hasReminder ? _remindAt : null,
          createdAt: widget.task?.createdAt,
        );

    final state = ref.read(tasksControllerProvider);
    if (!mounted) return;
    setState(() => _saving = false);

    if (state.hasError) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppFailure.save.message)),
      );
      return;
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final titleVal = TaskValidators.title(_titleController.text);
    final descVal = TaskValidators.description(_descController.text);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final formattedDueDate = _dueDate != null
        ? DateFormat('EEE, MMM d, y • h:mm a').format(_dueDate!.toLocal())
        : 'Not set';

    final formattedReminder = _remindAt != null
        ? DateFormat('EEE, MMM d, y • h:mm a').format(_remindAt!.toLocal())
        : 'Not set';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.task == null ? 'New Task' : 'Edit Task'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              onPressed: _canSave ? _save : null,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_rounded),
              label: const Text('Save'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 700;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    isWide ? 32 : 16,
                    16,
                    isWide ? 32 : 16,
                    32,
                  ),
                  children: [
                    // Task Title
                    TextField(
                      controller: _titleController,
                      textInputAction: TextInputAction.next,
                      maxLength: TaskValidators.maxTitleLength,
                      decoration: InputDecoration(
                        labelText: 'Task Title',
                        helperText:
                            'Characters: ${InputSanitizer.sanitize(_titleController.text).length} / ${TaskValidators.maxTitleLength}',
                        errorText: titleVal.isValid ? null : titleVal.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    // Task Description
                    TextField(
                      controller: _descController,
                      minLines: 3,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      maxLength: TaskValidators.maxDescriptionLength,
                      decoration: InputDecoration(
                        alignLabelWithHint: true,
                        labelText: 'Description',
                        helperText:
                            'Characters: ${InputSanitizer.sanitize(_descController.text).length} / ${TaskValidators.maxDescriptionLength}',
                        errorText: descVal.isValid ? null : descVal.error,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Date & Reminder Settings Header
                    Text(
                      'Dates & Notifications',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Due Date Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: const Text('Set Deadline'),
                              subtitle: const Text('Add a due date and time for this task.'),
                              value: _hasDueDate,
                              onChanged: (val) {
                                setState(() {
                                  _hasDueDate = val;
                                  if (val && _dueDate == null) {
                                    _dueDate = DateTime.now().add(const Duration(days: 1));
                                  }
                                });
                              },
                              secondary: Icon(
                                Icons.calendar_month_rounded,
                                color: _hasDueDate ? colorScheme.primary : colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (_hasDueDate) ...[
                              const Divider(height: 1),
                              ListTile(
                                leading: const Icon(Icons.schedule_rounded),
                                title: const Text('Due Date & Time'),
                                subtitle: Text(formattedDueDate),
                                trailing: TextButton.icon(
                                  onPressed: _pickDueDate,
                                  icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                                  label: const Text('Change'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Reminder Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: const Text('Set Reminder Alert'),
                              subtitle: const Text('Receive a notification at a specific time.'),
                              value: _hasReminder,
                              onChanged: (val) {
                                setState(() {
                                  _hasReminder = val;
                                  if (val && _remindAt == null) {
                                    _remindAt = DateTime.now().add(const Duration(hours: 1));
                                  }
                                });
                              },
                              secondary: Icon(
                                Icons.notifications_active_rounded,
                                color: _hasReminder ? Colors.amber.shade700 : colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (_hasReminder) ...[
                              const Divider(height: 1),
                              ListTile(
                                leading: const Icon(Icons.alarm_on_rounded),
                                title: const Text('Notification Time'),
                                subtitle: Text(formattedReminder),
                                trailing: TextButton.icon(
                                  onPressed: _pickReminderTime,
                                  icon: const Icon(Icons.edit_notifications_rounded, size: 18),
                                  label: const Text('Change'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

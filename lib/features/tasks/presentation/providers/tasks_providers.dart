import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../services/supabase_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../../core/utils/auth_debug_logger.dart';
import '../../../notifications/data/notification_service.dart';
import '../../data/datasources/tasks_remote_data_source.dart';
import '../../data/repositories/supabase_tasks_repository.dart';
import '../../domain/entities/task.dart';
import '../../domain/repositories/tasks_repository.dart';
import '../../domain/usecases/tasks_usecases.dart';

final tasksRemoteDataSourceProvider = Provider<TasksRemoteDataSource>((ref) {
  return TasksRemoteDataSource(ref.watch(supabaseClientProvider));
});

final tasksRepositoryProvider = Provider<TasksRepository>((ref) {
  return SupabaseTasksRepository(ref.watch(tasksRemoteDataSourceProvider));
});

final getTasksProvider = Provider<GetTasks>((ref) {
  return GetTasks(ref.watch(tasksRepositoryProvider));
});

final createTaskProvider = Provider<CreateTask>((ref) {
  return CreateTask(ref.watch(tasksRepositoryProvider));
});

final updateTaskProvider = Provider<UpdateTask>((ref) {
  return UpdateTask(ref.watch(tasksRepositoryProvider));
});

final deleteTaskProvider = Provider<DeleteTask>((ref) {
  return DeleteTask(ref.watch(tasksRepositoryProvider));
});

final tasksControllerProvider = StateNotifierProvider.autoDispose<
    TasksController, AsyncValue<TasksState>>((ref) {
  return TasksController(ref)..load();
});

enum TaskStatusFilter { all, completed, pending }

class TasksState {
  const TasksState({
    this.tasks = const [],
    this.searchQuery = '',
    this.statusFilter = TaskStatusFilter.all,
    this.sortDescending = true, // true: soonest deadline first / latest created first
  });

  final List<Task> tasks;
  final String searchQuery;
  final TaskStatusFilter statusFilter;
  final bool sortDescending;

  List<Task> get visibleTasks {
    final query = searchQuery.trim().toLowerCase();
    final filtered = tasks.where((task) {
      final matchesQuery = query.isEmpty ||
          task.title.toLowerCase().contains(query) ||
          task.description.toLowerCase().contains(query);

      final matchesStatus = statusFilter == TaskStatusFilter.all ||
          (statusFilter == TaskStatusFilter.completed && task.isCompleted) ||
          (statusFilter == TaskStatusFilter.pending && !task.isCompleted);

      return matchesQuery && matchesStatus;
    }).toList();

    filtered.sort((a, b) {
      if (a.dueDate != null && b.dueDate != null) {
        final cmp = a.dueDate!.compareTo(b.dueDate!);
        return sortDescending ? cmp : -cmp;
      }
      if (a.dueDate != null) return -1;
      if (b.dueDate != null) return 1;
      final cmp = a.createdAt.compareTo(b.createdAt);
      return sortDescending ? -cmp : cmp;
    });

    return filtered;
  }

  int get totalTasks => tasks.length;
  int get completedTasks => tasks.where((t) => t.isCompleted).length;
  int get pendingTasks => tasks.where((t) => !t.isCompleted).length;
  double get completionRate => totalTasks == 0 ? 0.0 : completedTasks / totalTasks;

  TasksState copyWith({
    List<Task>? tasks,
    String? searchQuery,
    TaskStatusFilter? statusFilter,
    bool? sortDescending,
  }) {
    return TasksState(
      tasks: tasks ?? this.tasks,
      searchQuery: searchQuery ?? this.searchQuery,
      statusFilter: statusFilter ?? this.statusFilter,
      sortDescending: sortDescending ?? this.sortDescending,
    );
  }
}

class TasksController extends StateNotifier<AsyncValue<TasksState>> {
  TasksController(this._ref) : super(const AsyncValue.loading());

  final Ref _ref;
  static const _uuid = Uuid();

  TasksState get _current => state.value ?? const TasksState();

  Future<void> load() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final tasks = await _ref.read(getTasksProvider).call();
      return TasksState(tasks: tasks);
    });
  }

  void setSearchQuery(String query) {
    state = AsyncValue.data(_current.copyWith(searchQuery: query));
  }

  void setStatusFilter(TaskStatusFilter filter) {
    state = AsyncValue.data(_current.copyWith(statusFilter: filter));
  }

  void toggleSortDirection() {
    state = AsyncValue.data(
      _current.copyWith(sortDescending: !_current.sortDescending),
    );
  }

  Future<void> save({
    String? id,
    required String title,
    required String description,
    bool isCompleted = false,
    DateTime? dueDate,
    DateTime? remindAt,
    DateTime? createdAt,
  }) async {
    state = await AsyncValue.guard(() async {
      final now = DateTime.now();
      final user = _ref.read(authRepositoryProvider).currentUser;
      if (user == null) {
        throw StateError('User is not signed in.');
      }

      final task = Task(
        id: id ?? _uuid.v4(),
        userId: user.id,
        title: title,
        description: description,
        isCompleted: isCompleted,
        dueDate: dueDate,
        remindAt: remindAt,
        createdAt: createdAt ?? now,
        updatedAt: now,
      );

      final saved = id == null
          ? await _ref.read(createTaskProvider).call(task)
          : await _ref.read(updateTaskProvider).call(task);

      // Sync local notification, but do not fail saving if notification setup fails.
      final notifications = _ref.read(notificationServiceProvider);
      try {
        await notifications.scheduleTaskReminder(saved);
      } catch (error, stack) {
        AuthDebugLogger.logError('tasks save scheduleTaskReminder', error, stack);
      }

      final tasksList = [..._current.tasks];
      final index = tasksList.indexWhere((item) => item.id == saved.id);
      if (index == -1) {
        tasksList.insert(0, saved);
      } else {
        tasksList[index] = saved;
      }
      return _current.copyWith(tasks: tasksList);
    });
  }

  Future<void> toggleCompletion(Task task) async {
    final updatedTask = task.copyWith(
      isCompleted: !task.isCompleted,
      updatedAt: DateTime.now(),
    );

    // Preserve current tasks list, handling error state gracefully
    final currentTasks = _current.tasks;
    final tasksList = [...currentTasks];
    final index = tasksList.indexWhere((item) => item.id == task.id);
    if (index != -1) {
      tasksList[index] = updatedTask;
    } else {
      // If task not found (state was in error), add it
      tasksList.add(updatedTask);
    }
    state = AsyncValue.data(_current.copyWith(tasks: tasksList));

    state = await AsyncValue.guard(() async {
      final saved = await _ref.read(updateTaskProvider).call(updatedTask);
      final notifications = _ref.read(notificationServiceProvider);
      
      // Update/cancel reminder based on completion - catch errors to not block the save
      try {
        if (saved.isCompleted) {
          await notifications.cancelTaskReminder(saved.id);
        } else {
          await notifications.scheduleTaskReminder(saved);
        }
      } catch (error, stack) {
        AuthDebugLogger.logError('tasks toggleCompletion notification', error, stack);
        // Don't rethrow - notification failure should not block save completion
      }

      // Update the saved task in the list, using current list to avoid empty state issue
      final finalList = [..._current.tasks];
      final finalIndex = finalList.indexWhere((item) => item.id == saved.id);
      if (finalIndex != -1) {
        finalList[finalIndex] = saved;
      } else {
        // Add if not found
        finalList.add(saved);
      }
      return _current.copyWith(tasks: finalList);
    });
  }

  Future<void> delete(String id) async {
    // Cancel notification first
    await _ref.read(notificationServiceProvider).cancelTaskReminder(id);

    state = await AsyncValue.guard(() async {
      await _ref.read(deleteTaskProvider).call(id);
      final tasksList = _current.tasks.where((t) => t.id != id).toList();
      return _current.copyWith(tasks: tasksList);
    });
  }
}

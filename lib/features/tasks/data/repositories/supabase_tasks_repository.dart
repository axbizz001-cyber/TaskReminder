import '../../../../core/sanitizers/input_sanitizer.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/utils/auth_debug_logger.dart';
import '../../domain/entities/task.dart';
import '../../domain/repositories/tasks_repository.dart';
import '../datasources/tasks_remote_data_source.dart';
import '../models/task_model.dart';

class SupabaseTasksRepository implements TasksRepository {
  const SupabaseTasksRepository(this._remoteDataSource);

  final TasksRemoteDataSource _remoteDataSource;

  @override
  Future<List<Task>> getTasks() async {
    try {
      final userId = _remoteDataSource.currentUserId();
      return await _remoteDataSource.getTasks(userId);
    } on AppFailure {
      rethrow;
    } catch (error, stack) {
      AuthDebugLogger.logError('repo getTasks', error, stack);
      throw AppFailure.load;
    }
  }

  @override
  Future<Task> createTask(Task task) async {
    try {
      final sanitized = task.copyWith(
        title: InputSanitizer.sanitize(task.title),
        description: InputSanitizer.sanitize(task.description),
      );
      return await _remoteDataSource.createTask(
        TaskModel.fromEntity(sanitized),
      );
    } on AppFailure {
      rethrow;
    } catch (error, stack) {
      AuthDebugLogger.logError('repo createTask', error, stack);
      throw AppFailure.save;
    }
  }

  @override
  Future<Task> updateTask(Task task) async {
    try {
      final sanitized = task.copyWith(
        title: InputSanitizer.sanitize(task.title),
        description: InputSanitizer.sanitize(task.description),
      );
      return await _remoteDataSource.updateTask(
        TaskModel.fromEntity(sanitized),
      );
    } on AppFailure {
      rethrow;
    } catch (error, stack) {
      AuthDebugLogger.logError('repo updateTask', error, stack);
      throw AppFailure.save;
    }
  }

  @override
  Future<void> deleteTask(String id) async {
    try {
      await _remoteDataSource.deleteTask(id);
    } on AppFailure {
      rethrow;
    } catch (error, stack) {
      AuthDebugLogger.logError('repo deleteTask', error, stack);
      throw AppFailure.delete;
    }
  }
}

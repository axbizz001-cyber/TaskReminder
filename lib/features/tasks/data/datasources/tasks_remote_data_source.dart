import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/utils/auth_debug_logger.dart';
import '../models/task_model.dart';

class TasksRemoteDataSource {
  const TasksRemoteDataSource(this._client);

  final SupabaseClient _client;

  String currentUserId() {
    final user = _client.auth.currentUser;
    if (user == null) {
      AuthDebugLogger.log('tasks currentUserId – no currentUser');
      throw AppFailure.authRequired;
    }
    return user.id;
  }

  Future<List<TaskModel>> getTasks(String userId) async {
    AuthDebugLogger.log('tasks getTasks start user=$userId');
    try {
      final response = await _client
          .from(SupabaseConstants.tasksTable)
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      AuthDebugLogger.log('tasks getTasks success count=${response.length}');
      return response
          .map<TaskModel>(
            (json) => TaskModel.fromJson(Map<String, dynamic>.from(json)),
          )
          .toList();
    } catch (error, stack) {
      AuthDebugLogger.logError('tasks getTasks', error, stack);
      if (AppFailure.isAuthError(error)) throw AppFailure.sessionExpired;
      rethrow;
    }
  }

  Future<TaskModel> createTask(TaskModel task) async {
    AuthDebugLogger.log('tasks createTask start');
    try {
      final response = await _client
          .from(SupabaseConstants.tasksTable)
          .insert(task.toInsertJson())
          .select()
          .single();
      AuthDebugLogger.log('tasks createTask success');
      return TaskModel.fromJson(Map<String, dynamic>.from(response));
    } catch (error, stack) {
      AuthDebugLogger.logError('tasks createTask', error, stack);
      if (AppFailure.isAuthError(error)) throw AppFailure.sessionExpired;
      rethrow;
    }
  }

  Future<TaskModel> updateTask(TaskModel task) async {
    AuthDebugLogger.log('tasks updateTask start id=${task.id}');
    try {
      final response = await _client
          .from(SupabaseConstants.tasksTable)
          .update(task.toUpdateJson())
          .eq('id', task.id)
          .eq('user_id', task.userId)
          .select()
          .single();
      AuthDebugLogger.log('tasks updateTask success');
      return TaskModel.fromJson(Map<String, dynamic>.from(response));
    } catch (error, stack) {
      AuthDebugLogger.logError('tasks updateTask', error, stack);
      if (AppFailure.isAuthError(error)) throw AppFailure.sessionExpired;
      rethrow;
    }
  }

  Future<void> deleteTask(String id) async {
    AuthDebugLogger.log('tasks deleteTask start id=$id');
    try {
      await _client
          .from(SupabaseConstants.tasksTable)
          .delete()
          .eq('id', id)
          .eq('user_id', currentUserId());
      AuthDebugLogger.log('tasks deleteTask success');
    } catch (error, stack) {
      if (error is AppFailure) rethrow;
      AuthDebugLogger.logError('tasks deleteTask', error, stack);
      if (AppFailure.isAuthError(error)) throw AppFailure.sessionExpired;
      rethrow;
    }
  }
}

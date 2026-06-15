import '../../domain/entities/task.dart';
import '../../domain/repositories/tasks_repository.dart';

class GetTasks {
  const GetTasks(this._repository);

  final TasksRepository _repository;

  Future<List<Task>> call() => _repository.getTasks();
}

class CreateTask {
  const CreateTask(this._repository);

  final TasksRepository _repository;

  Future<Task> call(Task task) {
    return _repository.createTask(task);
  }
}

class UpdateTask {
  const UpdateTask(this._repository);

  final TasksRepository _repository;

  Future<Task> call(Task task) {
    return _repository.updateTask(task);
  }
}

class DeleteTask {
  const DeleteTask(this._repository);

  final TasksRepository _repository;

  Future<void> call(String id) => _repository.deleteTask(id);
}

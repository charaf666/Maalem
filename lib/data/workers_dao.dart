import 'package:maalem/core/database/database_helper.dart';
import 'package:maalem/features/workers/domain/worker.dart';

class WorkersDao {
  final DatabaseHelper _db;
  WorkersDao(this._db);

  Future<void> insertWorker(Worker worker) async {
    await _db.insert('workers', worker.toMap());
  }

  Future<List<Worker>> getAllWorkers() async {
    final maps = await _db.query('workers', orderBy: 'name ASC');
    return maps.map((m) => Worker.fromMap(m)).toList();
  }

  Future<List<Worker>> getActiveWorkers() async {
    final maps = await _db.query('workers', where: 'is_active = ?', whereArgs: [1], orderBy: 'name ASC');
    return maps.map((m) => Worker.fromMap(m)).toList();
  }

  Future<Worker?> getWorkerById(String id) async {
    final maps = await _db.query('workers', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Worker.fromMap(maps.first);
  }

  Future<void> updateWorker(Worker worker) async {
    await _db.update('workers', worker.toMap(), where: 'id = ?', whereArgs: [worker.id]);
  }

  Future<void> deleteWorker(String id) async {
    await _db.delete('workers', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> toggleWorkerActive(String id, bool isActive) async {
    await _db.update('workers', {'is_active': isActive ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  // Get workers assigned to a workshop
  Future<List<Worker>> getWorkersForWorkshop(String workshopId) async {
    final maps = await _db.rawQuery('''
      SELECT w.* FROM workers w
      INNER JOIN worker_workshop ww ON w.id = ww.worker_id
      WHERE ww.workshop_id = ?
      ORDER BY w.name ASC
    ''', [workshopId]);
    return maps.map((m) => Worker.fromMap(m)).toList();
  }

  // Get workers NOT assigned to a workshop
  Future<List<Worker>> getWorkersNotInWorkshop(String workshopId) async {
    final maps = await _db.rawQuery('''
      SELECT w.* FROM workers w
      WHERE w.is_active = 1 AND w.id NOT IN (
        SELECT ww.worker_id FROM worker_workshop ww WHERE ww.workshop_id = ?
      )
      ORDER BY w.name ASC
    ''', [workshopId]);
    return maps.map((m) => Worker.fromMap(m)).toList();
  }

  // Assign worker to workshop
  Future<void> assignWorkerToWorkshop(String workerId, String workshopId) async {
    await _db.insert('worker_workshop', {
      'id': '${workerId}_$workshopId',
      'worker_id': workerId,
      'workshop_id': workshopId,
    });
  }

  // Remove worker from workshop
  Future<void> removeWorkerFromWorkshop(String workerId, String workshopId) async {
    await _db.delete('worker_workshop', where: 'worker_id = ? AND workshop_id = ?', whereArgs: [workerId, workshopId]);
  }
}

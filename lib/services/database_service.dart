import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('infiniteboard.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 6, // --- BUMPED TO VERSION 6 ---
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2)
      await db.execute('ALTER TABLE notes ADD COLUMN parentId TEXT');
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE activities (
          id TEXT PRIMARY KEY, projectId TEXT NOT NULL, title TEXT NOT NULL,
          timestamp TEXT NOT NULL, isCompleted INTEGER NOT NULL,
          FOREIGN KEY (projectId) REFERENCES projects (id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE connections (
          id TEXT PRIMARY KEY, projectId TEXT NOT NULL, fromNodeId TEXT NOT NULL,
          toNodeId TEXT NOT NULL, color INTEGER NOT NULL,
          FOREIGN KEY (projectId) REFERENCES projects (id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 5) {
      await db.execute(
        'ALTER TABLE projects ADD COLUMN description TEXT DEFAULT ""',
      );
      await db.execute(
        'ALTER TABLE projects ADD COLUMN themeColor INTEGER DEFAULT 4283143919',
      );
      await db.execute(
        'ALTER TABLE projects ADD COLUMN dailyGoal INTEGER DEFAULT 500',
      );
    }
    // --- NEW IN V6: Element Sizing ---
    if (oldVersion < 6) {
      await db.execute('ALTER TABLE notes ADD COLUMN width REAL DEFAULT 200.0');
      await db.execute(
        'ALTER TABLE notes ADD COLUMN height REAL DEFAULT 200.0',
      );
    }
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE projects (
        id TEXT PRIMARY KEY, title TEXT NOT NULL, deadline TEXT NOT NULL,
        progress TEXT NOT NULL, progressVal REAL NOT NULL, words TEXT NOT NULL,
        description TEXT DEFAULT "", themeColor INTEGER DEFAULT 4283143919, dailyGoal INTEGER DEFAULT 500
      )
    ''');
    await db.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY, projectId TEXT NOT NULL, type TEXT NOT NULL,
        text TEXT NOT NULL, dx REAL NOT NULL, dy REAL NOT NULL, color INTEGER NOT NULL, parentId TEXT,
        width REAL DEFAULT 200.0, height REAL DEFAULT 200.0,
        FOREIGN KEY (projectId) REFERENCES projects (id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE activities (
        id TEXT PRIMARY KEY, projectId TEXT NOT NULL, title TEXT NOT NULL,
        timestamp TEXT NOT NULL, isCompleted INTEGER NOT NULL,
        FOREIGN KEY (projectId) REFERENCES projects (id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE connections (
        id TEXT PRIMARY KEY, projectId TEXT NOT NULL, fromNodeId TEXT NOT NULL,
        toNodeId TEXT NOT NULL, color INTEGER NOT NULL,
        FOREIGN KEY (projectId) REFERENCES projects (id) ON DELETE CASCADE
      )
    ''');
  }

  // ==========================================
  // PROJECT CRUD
  // ==========================================
  Future<void> insertProject(Map<String, dynamic> project) async {
    final db = await instance.database;
    await db.insert(
      'projects',
      project,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getAllProjects() async {
    final db = await instance.database;
    return await db.query('projects');
  }

  Future<void> deleteProject(String id) async {
    final db = await instance.database;
    await db.delete('projects', where: 'id = ?', whereArgs: [id]);
    await db.delete('notes', where: 'projectId = ?', whereArgs: [id]);
    await db.delete('activities', where: 'projectId = ?', whereArgs: [id]);
    await db.delete('connections', where: 'projectId = ?', whereArgs: [id]);
  }

  Future<void> updateProjectElementCount(String projectId, String count) async {
    final db = await instance.database;
    await db.update(
      'projects',
      {'words': count},
      where: 'id = ?',
      whereArgs: [projectId],
    );
  }

  Future<void> updateProjectProgress(String projectId) async {
    final db = await instance.database;
    final totalResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM activities WHERE projectId = ?',
      [projectId],
    );
    final totalTasks = Sqflite.firstIntValue(totalResult) ?? 0;
    final completedResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM activities WHERE projectId = ? AND isCompleted = 1',
      [projectId],
    );
    final completedTasks = Sqflite.firstIntValue(completedResult) ?? 0;

    double newProgressVal = 0.0;
    String newProgressText = "0 Tasks";

    if (totalTasks > 0) {
      newProgressVal = completedTasks / totalTasks;
      newProgressText = "$completedTasks/$totalTasks Tasks";
    }
    await db.update(
      'projects',
      {'progressVal': newProgressVal, 'progress': newProgressText},
      where: 'id = ?',
      whereArgs: [projectId],
    );
  }

  // ==========================================
  // NOTES CRUD
  // ==========================================
  Future<void> insertNote(Map<String, dynamic> note) async {
    final db = await instance.database;
    await db.insert(
      'notes',
      note,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateNoteParent(String noteId, String? parentId) async {
    final db = await instance.database;
    await db.update(
      'notes',
      {'parentId': parentId},
      where: 'id = ?',
      whereArgs: [noteId],
    );
  }

  Future<List<Map<String, dynamic>>> getNotesForProject(
    String projectId,
  ) async {
    final db = await instance.database;
    return await db.query(
      'notes',
      where: 'projectId = ?',
      whereArgs: [projectId],
    );
  }

  Future<void> updateNotePosition(String id, double dx, double dy) async {
    final db = await instance.database;
    await db.update(
      'notes',
      {'dx': dx, 'dy': dy},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateNoteText(String id, String newText) async {
    final db = await instance.database;
    await db.update(
      'notes',
      {'text': newText},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteNote(String id) async {
    final db = await instance.database;
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  // --- NEW: Saving element size to DB ---
  Future<void> updateNoteSize(String id, double width, double height) async {
    final db = await instance.database;
    await db.update(
      'notes',
      {'width': width, 'height': height},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // CONNECTIONS CRUD
  // ==========================================
  Future<void> insertConnection(Map<String, dynamic> connection) async {
    final db = await instance.database;
    await db.insert(
      'connections',
      connection,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getConnectionsForProject(
    String projectId,
  ) async {
    final db = await instance.database;
    return await db.query(
      'connections',
      where: 'projectId = ?',
      whereArgs: [projectId],
    );
  }

  Future<void> deleteConnection(String id) async {
    final db = await instance.database;
    await db.delete('connections', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteConnectionsForNode(String nodeId) async {
    final db = await instance.database;
    await db.delete(
      'connections',
      where: 'fromNodeId = ? OR toNodeId = ?',
      whereArgs: [nodeId, nodeId],
    );
  }

  // ==========================================
  // ACTIVITIES CRUD
  // ==========================================
  Future<void> insertActivity(Map<String, dynamic> activity) async {
    final db = await instance.database;
    await db.insert(
      'activities',
      activity,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getActivitiesForProject(
    String projectId,
  ) async {
    final db = await instance.database;
    return await db.query(
      'activities',
      where: 'projectId = ?',
      whereArgs: [projectId],
      orderBy: 'timestamp DESC',
    );
  }

  Future<void> toggleActivityCompletion(
    String activityId,
    int isCompleted,
  ) async {
    final db = await instance.database;
    await db.update(
      'activities',
      {'isCompleted': isCompleted},
      where: 'id = ?',
      whereArgs: [activityId],
    );
  }

  Future<void> deleteActivity(String activityId) async {
    final db = await instance.database;
    await db.delete('activities', where: 'id = ?', whereArgs: [activityId]);
  }
}

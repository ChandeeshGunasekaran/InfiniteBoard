import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../services/preferences_service.dart'; // --- NEW IMPORT ---

class CanvasConnection {
  final String id;
  final String projectId;
  final String fromNodeId;
  final String toNodeId;
  final Color color;

  CanvasConnection({
    required this.id,
    required this.projectId,
    required this.fromNodeId,
    required this.toNodeId,
    required this.color,
  });

  CanvasConnection clone() => CanvasConnection(
    id: id,
    projectId: projectId,
    fromNodeId: fromNodeId,
    toNodeId: toNodeId,
    color: color,
  );
}

class CanvasNote {
  final String id;
  final String projectId;
  final String type;
  String text;
  Offset position;
  final Color color;
  bool isLocked;
  String? parentId;
  double width;
  double height;

  CanvasNote({
    required this.id,
    required this.projectId,
    required this.type,
    required this.text,
    required this.position,
    required this.color,
    this.isLocked = false,
    this.parentId,
    this.width = 240.0,
    this.height = 200.0,
  });

  CanvasNote clone() => CanvasNote(
    id: id,
    projectId: projectId,
    type: type,
    text: text,
    position: Offset(position.dx, position.dy),
    color: color,
    isLocked: isLocked,
    parentId: parentId,
    width: width,
    height: height,
  );
}

class InfiniteCanvasModel extends ChangeNotifier {
  List<CanvasNote> notes = [];
  List<CanvasConnection> connections = [];

  final List<Map<String, dynamic>> _undoStack = [];
  final List<Map<String, dynamic>> _redoStack = [];

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  void _saveState() {
    _undoStack.add({
      'notes': notes.map((n) => n.clone()).toList(),
      'connections': connections.map((c) => c.clone()).toList(),
    });
    if (_undoStack.length > 20) _undoStack.removeAt(0);
    _redoStack.clear();
  }

  void loadNotes(String projectId) async {
    final data = await DatabaseService.instance.getNotesForProject(projectId);
    notes = data
        .map(
          (n) => CanvasNote(
            id: n['id'],
            projectId: n['projectId'],
            type: n['type'],
            text: n['text'],
            position: Offset(n['dx'], n['dy']),
            color: Color(n['color']),
            parentId:
                (n['parentId'] == null ||
                    n['parentId'].toString() == 'null' ||
                    n['parentId'].toString().isEmpty)
                ? null
                : n['parentId'].toString(),
            width: n['width'] ?? 240.0,
            height: n['height'] ?? 200.0,
          ),
        )
        .toList();

    final connData = await DatabaseService.instance.getConnectionsForProject(
      projectId,
    );
    connections = connData
        .map(
          (c) => CanvasConnection(
            id: c['id'],
            projectId: c['projectId'],
            fromNodeId: c['fromNodeId'],
            toNodeId: c['toNodeId'],
            color: Color(c['color']),
          ),
        )
        .toList();
    notifyListeners();
  }

  void addNote(CanvasNote note) {
    _saveState();
    notes.add(note);
    notifyListeners();
    DatabaseService.instance.insertNote({
      'id': note.id,
      'projectId': note.projectId,
      'type': note.type,
      'text': note.text,
      'dx': note.position.dx,
      'dy': note.position.dy,
      'color': note.color.value,
      'parentId': note.parentId,
      'width': note.width,
      'height': note.height,
    });
    DatabaseService.instance.updateProjectElementCount(
      note.projectId,
      notes.length.toString(),
    );

    // --- THIS ADDS TO YOUR DAILY GOAL WHEN YOU CREATE A NODE ---
    PreferencesService.incrementTodayElements();
  }

  void updateNotePosition(String id, Offset delta) {
    final index = notes.indexWhere((n) => n.id == id);
    if (index != -1) {
      notes[index].position += delta;
      notifyListeners();
    }
  }

  Future<void> updateNoteSize(
    String id,
    double newWidth,
    double newHeight,
  ) async {
    final index = notes.indexWhere((n) => n.id == id);
    if (index != -1) {
      notes[index].width = newWidth;
      notes[index].height = newHeight;
      notifyListeners();
      await DatabaseService.instance.updateNoteSize(id, newWidth, newHeight);
    }
  }

  Future<void> updateNoteText(String id, String newText) async {
    _saveState();
    final index = notes.indexWhere((n) => n.id == id);
    if (index != -1) {
      notes[index].text = newText;
      notifyListeners();
      await DatabaseService.instance.updateNoteText(id, newText);
    }
  }

  void addConnection(CanvasConnection conn) {
    _saveState();
    connections.add(conn);
    notifyListeners();
    DatabaseService.instance.insertConnection({
      'id': conn.id,
      'projectId': conn.projectId,
      'fromNodeId': conn.fromNodeId,
      'toNodeId': conn.toNodeId,
      'color': conn.color.value,
    });
  }

  void toggleLock(String id) {
    final index = notes.indexWhere((n) => n.id == id);
    if (index != -1) {
      notes[index].isLocked = !notes[index].isLocked;
      notifyListeners();
    }
  }

  void onDragStart() => _saveState();

  Future<void> onDragEnd(String id) async {
    final index = notes.indexWhere((n) => n.id == id);
    if (index != -1)
      await DatabaseService.instance.updateNotePosition(
        id,
        notes[index].position.dx,
        notes[index].position.dy,
      );
  }

  Future<void> groupNote(String noteId, String? milestoneId) async {
    _saveState();
    final index = notes.indexWhere((n) => n.id == noteId);
    if (index != -1) {
      notes[index].parentId = milestoneId;
      notifyListeners();
      await DatabaseService.instance.updateNoteParent(noteId, milestoneId);
    }
  }

  void deleteNote(String id, String projectId) {
    _saveState();
    notes.removeWhere((n) => n.id == id);
    connections.removeWhere((c) => c.fromNodeId == id || c.toNodeId == id);
    notifyListeners();
    DatabaseService.instance.deleteNote(id);
    DatabaseService.instance.updateProjectElementCount(
      projectId,
      notes.length.toString(),
    );
  }

  Future<void> undo(String projectId) async {
    if (!canUndo) return;
    _redoStack.add({
      'notes': notes.map((n) => n.clone()).toList(),
      'connections': connections.map((c) => c.clone()).toList(),
    });
    final state = _undoStack.removeLast();
    notes = List<CanvasNote>.from(state['notes']);
    connections = List<CanvasConnection>.from(state['connections']);
    notifyListeners();
    await _syncDatabaseForHistory(projectId);
  }

  Future<void> redo(String projectId) async {
    if (!canRedo) return;
    _undoStack.add({
      'notes': notes.map((n) => n.clone()).toList(),
      'connections': connections.map((c) => c.clone()).toList(),
    });
    final state = _redoStack.removeLast();
    notes = List<CanvasNote>.from(state['notes']);
    connections = List<CanvasConnection>.from(state['connections']);
    notifyListeners();
    await _syncDatabaseForHistory(projectId);
  }

  Future<void> _syncDatabaseForHistory(String projectId) async {
    final oldNotes = await DatabaseService.instance.getNotesForProject(
      projectId,
    );
    for (var n in oldNotes) await DatabaseService.instance.deleteNote(n['id']);
    final oldConns = await DatabaseService.instance.getConnectionsForProject(
      projectId,
    );
    for (var c in oldConns)
      await DatabaseService.instance.deleteConnection(c['id']);

    for (var note in notes) {
      await DatabaseService.instance.insertNote({
        'id': note.id,
        'projectId': note.projectId,
        'type': note.type,
        'text': note.text,
        'dx': note.position.dx,
        'dy': note.position.dy,
        'color': note.color.value,
        'parentId': note.parentId,
        'width': note.width,
        'height': note.height,
      });
    }
    for (var conn in connections) {
      await DatabaseService.instance.insertConnection({
        'id': conn.id,
        'projectId': conn.projectId,
        'fromNodeId': conn.fromNodeId,
        'toNodeId': conn.toNodeId,
        'color': conn.color.value,
      });
    }
  }
}

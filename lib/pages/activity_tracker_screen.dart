import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/database_service.dart';

class ActivityTrackerScreen extends StatefulWidget {
  final String projectId;
  final String projectTitle;
  final String
  projectDescription; // Defaulted to empty so it doesn't break navigation

  const ActivityTrackerScreen({
    super.key,
    required this.projectId,
    required this.projectTitle,
    this.projectDescription = "",
  });

  @override
  State<ActivityTrackerScreen> createState() => _ActivityTrackerScreenState();
}

class _ActivityTrackerScreenState extends State<ActivityTrackerScreen> {
  final Color primaryBackground = const Color(0xFF14181B);
  final Color secondaryBackground = const Color(0xFF1D2428);
  final Color primaryAccent = const Color(0xFF4B39EF);

  List<Map<String, dynamic>> _activities = [];
  final TextEditingController _activityController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    final data = await DatabaseService.instance.getActivitiesForProject(
      widget.projectId,
    );
    setState(() {
      _activities = data;
    });
  }

  Future<void> _addActivity() async {
    if (_activityController.text.trim().isEmpty) return;

    final newActivity = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'projectId': widget.projectId,
      'title': _activityController.text.trim(),
      'timestamp': DateTime.now().toIso8601String(),
      'isCompleted': 0,
    };

    await DatabaseService.instance.insertActivity(newActivity);
    await DatabaseService.instance.updateProjectProgress(widget.projectId);
    _activityController.clear();
    _loadActivities();
  }

  @override
  Widget build(BuildContext context) {
    int completedCount = _activities.where((a) => a['isCompleted'] == 1).length;
    double progress = _activities.isEmpty
        ? 0
        : completedCount / _activities.length;

    return Scaffold(
      backgroundColor: primaryBackground,
      appBar: AppBar(
        backgroundColor: secondaryBackground,
        title: Text(
          "${widget.projectTitle} - Tracker",
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- ROADMAP HEADER (Shows description & Progress) ---
          Container(
            padding: const EdgeInsets.all(24),
            width: double.infinity,
            decoration: BoxDecoration(
              color: secondaryBackground,
              border: const Border(bottom: BorderSide(color: Colors.white12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.projectDescription.isNotEmpty) ...[
                  Text(
                    "Goal:",
                    style: GoogleFonts.inter(
                      color: primaryAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.projectDescription,
                    style: GoogleFonts.inter(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Roadmap Completion",
                      style: GoogleFonts.inter(
                        color: Colors.white54,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      "${(progress * 100).toInt()}%",
                      style: GoogleFonts.inter(
                        color: primaryAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.black26,
                    color: primaryAccent,
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          ),

          // --- ADD TASK FIELD ---
          Container(
            padding: const EdgeInsets.all(16),
            color: secondaryBackground,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _activityController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "Add a new task or milestone...",
                      hintStyle: const TextStyle(color: Colors.white38),
                      filled: true,
                      fillColor: primaryBackground,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: primaryAccent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.add_rounded, color: Colors.white),
                    onPressed: _addActivity,
                  ),
                ),
              ],
            ),
          ),

          // --- TASKS LIST ---
          Expanded(
            child: _activities.isEmpty
                ? Center(
                    child: Text(
                      "No activities tracked yet.",
                      style: GoogleFonts.inter(color: Colors.white54),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _activities.length,
                    itemBuilder: (context, index) {
                      final activity = _activities[index];
                      final isCompleted = activity['isCompleted'] == 1;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: secondaryBackground,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: ListTile(
                          leading: GestureDetector(
                            onTap: () async {
                              await DatabaseService.instance
                                  .toggleActivityCompletion(
                                    activity['id'],
                                    isCompleted ? 0 : 1,
                                  );
                              await DatabaseService.instance
                                  .updateProjectProgress(widget.projectId);
                              _loadActivities();
                            },
                            child: Icon(
                              isCompleted
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: isCompleted
                                  ? Colors.greenAccent
                                  : Colors.white38,
                              size: 28,
                            ),
                          ),
                          title: Text(
                            activity['title'],
                            style: GoogleFonts.inter(
                              color: isCompleted
                                  ? Colors.white38
                                  : Colors.white,
                              decoration: isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Text(
                            activity['timestamp'].toString().substring(0, 10),
                            style: GoogleFonts.inter(
                              color: Colors.white24,
                              fontSize: 12,
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.redAccent,
                              size: 20,
                            ),
                            onPressed: () async {
                              await DatabaseService.instance.deleteActivity(
                                activity['id'],
                              );
                              await DatabaseService.instance
                                  .updateProjectProgress(widget.projectId);
                              _loadActivities();
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

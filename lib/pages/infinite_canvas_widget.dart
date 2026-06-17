import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'infinite_canvas_model.dart';
import '../services/media_service.dart';
import '../services/preferences_service.dart';

import '../components/audio_node_widget.dart';
import '../components/image_node_widget.dart';
import '../components/text_node_widget.dart';
import '../components/milestone_node_widget.dart';
import '../components/anchor_node_widget.dart';
import '../components/link_node_widget.dart';
import '../components/physics_string_painter.dart';

import 'activity_tracker_screen.dart';
import 'sub_canvas_view.dart';

export 'infinite_canvas_model.dart';

class InfiniteCanvasWidget extends StatefulWidget {
  final String projectId;
  final String projectTitle;

  const InfiniteCanvasWidget({
    super.key,
    required this.projectId,
    required this.projectTitle,
  });

  @override
  State<InfiniteCanvasWidget> createState() => _InfiniteCanvasWidgetState();
}

class _InfiniteCanvasWidgetState extends State<InfiniteCanvasWidget> {
  late InfiniteCanvasModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();
  final TransformationController _transformController =
      TransformationController();

  String? _activeHoverMilestoneId;
  bool _isLinkingMode = false;
  Color _stringColor = Colors.white;
  String? _linkingFromNodeId;
  Offset _canvasVelocity = Offset.zero;

  final Color primaryBackground = const Color(0xFF14181B);
  final Color secondaryBackground = const Color(0xFF1D2428);
  final Color alternateColor = const Color(0xFF2B3236);
  final Color primaryText = Colors.white;
  final Color secondaryText = const Color(0xFF95A1AC);
  final Color primaryAccent = const Color(0xFF4B39EF);

  @override
  void initState() {
    super.initState();
    _model = InfiniteCanvasModel();
    _model.loadNotes(widget.projectId);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final size = MediaQuery.of(context).size;
      _transformController.value = Matrix4.identity()
        ..translate(
          -(50000 / 2) + (size.width / 2),
          -(50000 / 2) + (size.height / 2),
        );
    });
  }

  @override
  void dispose() {
    _model.dispose();
    _transformController.dispose();
    super.dispose();
  }

  void _createNewElement(String type, String defaultText, Color color) {
    final size = MediaQuery.of(context).size;
    final screenCenter = Offset(size.width / 2, size.height / 2);
    final canvasPosition = _transformController.toScene(screenCenter);

    double initWidth = 240.0;
    double initHeight = 200.0;

    if (type == 'anchor') {
      initWidth = 60.0;
      initHeight = 60.0;
    } else if (type == 'link') {
      initWidth = 240.0;
      initHeight = 70.0;
    } else if (type == 'audio') {
      // --- EXTENDED: Wider width so long names fit easily ---
      initWidth = 350.0;
      initHeight = 76.0;
    }

    _model.addNote(
      CanvasNote(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        projectId: widget.projectId,
        type: type,
        text: defaultText,
        position: canvasPosition,
        color: color,
        width: initWidth,
        height: initHeight,
      ),
    );
  }

  void _showStringColorPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Select String Color",
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Tap two elements to tie a string between them.",
                style: GoogleFonts.inter(color: Colors.white54, fontSize: 12),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 20,
                runSpacing: 16,
                children:
                    [
                      Colors.white,
                      Colors.redAccent,
                      Colors.blueAccent,
                      Colors.greenAccent,
                      Colors.amber,
                      Colors.purpleAccent,
                    ].map((color) {
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _stringColor = color;
                            _isLinkingMode = true;
                            _linkingFromNodeId = null;
                          });
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white24, width: 2),
                          ),
                        ),
                      );
                    }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditLabelDialog(
    CanvasNote note,
    String actualPath,
    String currentLabel,
  ) {
    TextEditingController controller = TextEditingController(
      text: currentLabel,
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: secondaryBackground,
        title: Text("Rename", style: GoogleFonts.outfit(color: primaryText)),
        content: TextField(
          controller: controller,
          style: TextStyle(color: primaryText),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              "Cancel",
              style: TextStyle(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty)
                _model.updateNoteText(
                  note.id,
                  '$actualPath|||${controller.text.trim()}',
                );
              Navigator.pop(ctx);
            },
            child: const Text(
              "Save",
              style: TextStyle(color: Colors.blueAccent),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditTextDialog(CanvasNote note, String currentText) {
    TextEditingController controller = TextEditingController(text: currentText);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: secondaryBackground,
        title: Text(
          "Edit Text Block",
          style: GoogleFonts.outfit(color: primaryText),
        ),
        content: TextField(
          controller: controller,
          style: TextStyle(color: primaryText),
          autofocus: true,
          maxLines: 5,
          decoration: InputDecoration(
            hintText: "Type your notes here...",
            hintStyle: TextStyle(color: secondaryText),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: alternateColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: primaryAccent),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              "Cancel",
              style: TextStyle(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () {
              final newText = controller.text.trim();
              if (newText.isNotEmpty) {
                _model.updateNoteText(note.id, newText);
              }
              Navigator.pop(ctx);
            },
            child: const Text(
              "Save",
              style: TextStyle(
                color: Colors.blueAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditLinkDialog(
    CanvasNote note,
    String currentUrl,
    String currentLabel,
  ) {
    TextEditingController urlCtrl = TextEditingController(text: currentUrl);
    TextEditingController labelCtrl = TextEditingController(text: currentLabel);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: secondaryBackground,
        title: Text(
          "Edit Bookmark Link",
          style: GoogleFonts.outfit(color: primaryText),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: labelCtrl,
              style: TextStyle(color: primaryText),
              decoration: const InputDecoration(
                hintText: "Display Name (e.g. Google)",
                hintStyle: TextStyle(color: Colors.white24),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlCtrl,
              style: TextStyle(color: primaryText),
              decoration: const InputDecoration(
                hintText: "URL (e.g. www.google.com)",
                hintStyle: TextStyle(color: Colors.white24),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              "Cancel",
              style: TextStyle(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () {
              if (urlCtrl.text.trim().isNotEmpty)
                _model.updateNoteText(
                  note.id,
                  '${urlCtrl.text.trim()}|||${labelCtrl.text.trim().isEmpty ? "Link" : labelCtrl.text.trim()}',
                );
              Navigator.pop(ctx);
            },
            child: const Text(
              "Save",
              style: TextStyle(color: Colors.blueAccent),
            ),
          ),
        ],
      ),
    );
  }

  void _showRecordingDialog() async {
    await MediaService.instance.startRecording();
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: secondaryBackground,
        title: Row(
          children: [
            const Icon(Icons.mic_rounded, color: Colors.redAccent),
            const SizedBox(width: 12),
            Text(
              "Recording...",
              style: GoogleFonts.outfit(color: primaryText, fontSize: 18),
            ),
          ],
        ),
        content: const LinearProgressIndicator(
          color: Colors.redAccent,
          backgroundColor: Colors.black26,
        ),
        actions: [
          TextButton(
            onPressed: () async {
              String? path = await MediaService.instance.stopRecording();
              Navigator.pop(ctx);
              if (path != null)
                _createNewElement(
                  'audio',
                  '$path|||New Audio Note',
                  const Color(0xFF249689),
                );
            },
            child: Text(
              "Stop & Save",
              style: GoogleFonts.inter(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAudioSourceOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: secondaryBackground,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Select Audio Source',
                style: GoogleFonts.outfit(
                  color: secondaryText,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.mic_none_rounded, color: Colors.white),
              title: Text(
                'Record Live Audio',
                style: GoogleFonts.inter(color: primaryText),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _showRecordingDialog();
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.folder_open_rounded,
                color: Colors.white,
              ),
              title: Text(
                'Upload Audio File',
                style: GoogleFonts.inter(color: primaryText),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                String? audioPath = await MediaService.instance.pickAudioFile();
                if (audioPath != null)
                  _createNewElement(
                    'audio',
                    '$audioPath|||Imported Audio',
                    const Color(0xFF249689),
                  );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showImageSourceOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: secondaryBackground,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Select Image Source',
                style: GoogleFonts.outfit(
                  color: secondaryText,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.camera_alt_rounded,
                color: Colors.white,
              ),
              title: Text(
                'Take Photo',
                style: GoogleFonts.inter(color: primaryText),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                String? imagePath = await MediaService.instance.pickImage(
                  fromCamera: true,
                );
                if (imagePath != null)
                  _createNewElement(
                    'image',
                    '$imagePath|||Camera Photo',
                    const Color(0xFFFF7043),
                  );
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_rounded,
                color: Colors.white,
              ),
              title: Text(
                'Choose from Gallery',
                style: GoogleFonts.inter(color: primaryText),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                String? imagePath = await MediaService.instance.pickImage(
                  fromCamera: false,
                );
                if (imagePath != null)
                  _createNewElement(
                    'image',
                    '$imagePath|||Gallery Image',
                    const Color(0xFFFF7043),
                  );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showFolderMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: secondaryBackground,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.push_pin_rounded,
                      color: Color(0xFFFF5963),
                    ),
                    title: Text(
                      'Milestone',
                      style: GoogleFonts.inter(color: primaryText),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _createNewElement(
                        'milestone',
                        'milestone_data|||My New Milestone',
                        const Color(0xFFFF5963),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.text_fields_rounded,
                      color: Color(0xFF4B39EF),
                    ),
                    title: Text(
                      'Text Block',
                      style: GoogleFonts.inter(color: primaryText),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _createNewElement(
                        'text',
                        'Double tap to edit this text block.',
                        const Color(0xFF4B39EF),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.image_rounded,
                      color: Color(0xFFFF7043),
                    ),
                    title: Text(
                      'Image Widget',
                      style: GoogleFonts.inter(color: primaryText),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _showImageSourceOptions();
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.audiotrack_rounded,
                      color: Color(0xFF249689),
                    ),
                    title: Text(
                      'Audio Widget',
                      style: GoogleFonts.inter(color: primaryText),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _showAudioSourceOptions();
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.link_rounded,
                      color: Colors.amber,
                    ),
                    title: Text(
                      'Bookmark Link',
                      style: GoogleFonts.inter(color: primaryText),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _createNewElement(
                        'link',
                        'www.google.com|||New Link',
                        Colors.amber,
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.radio_button_unchecked_rounded,
                      color: Colors.tealAccent,
                    ),
                    title: Text(
                      'Empty Anchor',
                      style: GoogleFonts.inter(color: primaryText),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _createNewElement('anchor', 'anchor', Colors.tealAccent);
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.gesture_rounded,
                      color: Colors.purpleAccent,
                    ),
                    title: Text(
                      'Tie String Tool',
                      style: GoogleFonts.inter(color: primaryText),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _showStringColorPicker();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNodeContent(
    CanvasNote note,
    String actualContent,
    String displayLabel,
  ) {
    switch (note.type) {
      case 'anchor':
        return AnchorNodeWidget(color: note.color);
      case 'link':
        return LinkNodeWidget(
          url: actualContent,
          label: displayLabel,
          color: note.color,
        );
      case 'audio':
        return AudioNodeWidget(
          filePath: actualContent,
          color: note.color,
          label: displayLabel,
          onEdit: () => _showEditLabelDialog(note, actualContent, displayLabel),
        );
      case 'image':
        return ImageNodeWidget(
          filePath: actualContent,
          color: note.color,
          label: displayLabel,
          onEdit: () => _showEditLabelDialog(note, actualContent, displayLabel),
        );
      case 'milestone':
        return MilestoneNodeWidget(
          label: displayLabel,
          color: note.color,
          onEdit: () => _showEditLabelDialog(note, actualContent, displayLabel),
          isDragOver: _activeHoverMilestoneId == note.id,
          onOpenTracker: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SubCanvasView(
                  sharedModel: _model,
                  milestoneId: note.id,
                  milestoneTitle: displayLabel,
                  startX: note.position.dx,
                  startY: note.position.dy,
                ),
              ),
            );
          },
        );
      case 'text':
      default:
        return TextNodeWidget(
          text: actualContent,
          color: note.color,
          onEdit: () => _showEditTextDialog(note, actualContent),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: primaryBackground,
        body: Stack(
          alignment: Alignment.topLeft,
          children: [
            Column(
              children: [
                if (!PreferencesService.focusMode)
                  ClipRRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        decoration: BoxDecoration(
                          color: primaryBackground.withOpacity(0.8),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Row(
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.arrow_back_ios_new_rounded,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                          onPressed: () =>
                                              Navigator.pop(context),
                                        ),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                widget.projectTitle,
                                                style: GoogleFonts.outfit(
                                                  color: primaryText,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              AnimatedBuilder(
                                                animation: _model,
                                                builder: (context, _) => Text(
                                                  '${_model.notes.length} elements',
                                                  style: GoogleFonts.inter(
                                                    color: secondaryText,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  AnimatedBuilder(
                                    animation: _model,
                                    builder: (context, _) {
                                      return Row(
                                        children: [
                                          IconButton(
                                            icon: const Icon(
                                              Icons.track_changes_rounded,
                                              color: Colors.greenAccent,
                                            ),
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) =>
                                                      ActivityTrackerScreen(
                                                        projectId:
                                                            widget.projectId,
                                                        projectTitle:
                                                            widget.projectTitle,
                                                      ),
                                                ),
                                              );
                                            },
                                          ),
                                          IconButton(
                                            icon: Icon(
                                              Icons.undo_rounded,
                                              color: _model.canUndo
                                                  ? Colors.white
                                                  : Colors.white24,
                                            ),
                                            onPressed: () =>
                                                _model.undo(widget.projectId),
                                          ),
                                          IconButton(
                                            icon: Icon(
                                              Icons.redo_rounded,
                                              color: _model.canRedo
                                                  ? Colors.white
                                                  : Colors.white24,
                                            ),
                                            onPressed: () =>
                                                _model.redo(widget.projectId),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            Container(height: 1, color: alternateColor),
                          ],
                        ),
                      ),
                    ),
                  ),

                Expanded(
                  child: AnimatedBuilder(
                    animation: _model,
                    builder: (context, child) {
                      return InteractiveViewer(
                        transformationController: _transformController,
                        boundaryMargin: const EdgeInsets.all(double.infinity),
                        minScale: 0.2,
                        maxScale: 4.0,
                        constrained: false,
                        onInteractionUpdate: (details) => setState(
                          () => _canvasVelocity = details.focalPointDelta,
                        ),
                        onInteractionEnd: (details) =>
                            setState(() => _canvasVelocity = Offset.zero),
                        child: SizedBox(
                          width: 50000,
                          height: 50000,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: PhysicsStringPainter(
                                    connections: _model.connections,
                                    notes: _model.notes
                                        .where((n) => n.parentId == null)
                                        .toList(),
                                    canvasVelocity: _canvasVelocity,
                                  ),
                                ),
                              ),

                              ..._model.notes.where((n) => n.parentId == null).map((
                                note,
                              ) {
                                String displayLabel = 'Label';
                                String actualContent = note.text;
                                if (note.text.contains('|||')) {
                                  final parts = note.text.split('|||');
                                  actualContent = parts[0];
                                  displayLabel = parts[1];
                                }

                                return Positioned(
                                  left: note.position.dx,
                                  top: note.position.dy,
                                  child: GestureDetector(
                                    onTap: () {
                                      if (_isLinkingMode) {
                                        if (_linkingFromNodeId == null) {
                                          setState(
                                            () => _linkingFromNodeId = note.id,
                                          );
                                        } else if (_linkingFromNodeId !=
                                            note.id) {
                                          _model.addConnection(
                                            CanvasConnection(
                                              id: DateTime.now()
                                                  .millisecondsSinceEpoch
                                                  .toString(),
                                              projectId: widget.projectId,
                                              fromNodeId: _linkingFromNodeId!,
                                              toNodeId: note.id,
                                              color: _stringColor,
                                            ),
                                          );
                                          setState(() {
                                            _isLinkingMode = false;
                                            _linkingFromNodeId = null;
                                          });
                                        }
                                      }
                                    },
                                    onDoubleTap: () =>
                                        _model.toggleLock(note.id),
                                    onPanStart: (details) {
                                      if (!note.isLocked && !_isLinkingMode)
                                        _model.onDragStart();
                                    },
                                    onPanUpdate: (details) {
                                      if (note.isLocked || _isLinkingMode)
                                        return;
                                      _model.updateNotePosition(
                                        note.id,
                                        details.delta,
                                      );
                                      setState(
                                        () => _canvasVelocity = details.delta,
                                      );

                                      if (note.type != 'milestone') {
                                        String? foundId;
                                        for (var m in _model.notes.where(
                                          (n) =>
                                              n.type == 'milestone' &&
                                              n.parentId == null,
                                        )) {
                                          if (Rect.fromLTWH(
                                            m.position.dx,
                                            m.position.dy,
                                            m.width,
                                            m.height,
                                          ).contains(note.position)) {
                                            foundId = m.id;
                                            break;
                                          }
                                        }
                                        if (_activeHoverMilestoneId != foundId)
                                          setState(
                                            () => _activeHoverMilestoneId =
                                                foundId,
                                          );
                                      }
                                    },
                                    onPanEnd: (details) async {
                                      setState(
                                        () => _canvasVelocity = Offset.zero,
                                      );
                                      if (note.isLocked || _isLinkingMode)
                                        return;
                                      await _model.onDragEnd(note.id);
                                      if (note.type != 'milestone' &&
                                          _activeHoverMilestoneId != null) {
                                        await _model.groupNote(
                                          note.id,
                                          _activeHoverMilestoneId!,
                                        );
                                      }
                                      setState(
                                        () => _activeHoverMilestoneId = null,
                                      );
                                    },
                                    onLongPress: () {
                                      if (_isLinkingMode) return;
                                      showDialog(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          backgroundColor: secondaryBackground,
                                          title: const Text(
                                            "Edit or Delete?",
                                            style: TextStyle(
                                              color: Colors.white,
                                            ),
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx),
                                              child: const Text(
                                                "Cancel",
                                                style: TextStyle(
                                                  color: Colors.white70,
                                                ),
                                              ),
                                            ),
                                            if (note.type == 'link')
                                              TextButton(
                                                onPressed: () {
                                                  Navigator.pop(ctx);
                                                  _showEditLinkDialog(
                                                    note,
                                                    actualContent,
                                                    displayLabel,
                                                  );
                                                },
                                                child: const Text(
                                                  "Edit Link",
                                                  style: TextStyle(
                                                    color: Colors.amber,
                                                  ),
                                                ),
                                              ),
                                            TextButton(
                                              onPressed: () {
                                                _model.deleteNote(
                                                  note.id,
                                                  widget.projectId,
                                                );
                                                Navigator.pop(ctx);
                                              },
                                              child: const Text(
                                                "Delete Element",
                                                style: TextStyle(
                                                  color: Colors.redAccent,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                    child: Container(
                                      decoration: _linkingFromNodeId == note.id
                                          ? BoxDecoration(
                                              border: Border.all(
                                                color: _stringColor,
                                                width: 4,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            )
                                          : null,
                                      child: SizedBox(
                                        width: note.width,
                                        height: note.height,
                                        child: Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            Positioned.fill(
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                child: _buildNodeContent(
                                                  note,
                                                  actualContent,
                                                  displayLabel,
                                                ),
                                              ),
                                            ),

                                            if (note.isLocked)
                                              const Positioned(
                                                top: -8,
                                                right: -8,
                                                child: Icon(
                                                  Icons.lock_rounded,
                                                  size: 14,
                                                  color: Colors.redAccent,
                                                ),
                                              ),

                                            if (!note.isLocked &&
                                                !_isLinkingMode &&
                                                (note.type == 'text' ||
                                                    note.type == 'image'))
                                              Positioned(
                                                right: -10,
                                                bottom: -10,
                                                child: GestureDetector(
                                                  onPanUpdate: (details) {
                                                    final currentScale =
                                                        _transformController
                                                            .value
                                                            .getMaxScaleOnAxis();
                                                    double newW =
                                                        note.width +
                                                        (details.delta.dx /
                                                            currentScale);
                                                    double newH =
                                                        note.height +
                                                        (details.delta.dy /
                                                            currentScale);

                                                    if (newW < 240) newW = 240;
                                                    if (newH < 150) newH = 150;

                                                    _model.updateNoteSize(
                                                      note.id,
                                                      newW,
                                                      newH,
                                                    );
                                                  },
                                                  child: Container(
                                                    width: 24,
                                                    height: 24,
                                                    decoration: BoxDecoration(
                                                      color: primaryAccent,
                                                      shape: BoxShape.circle,
                                                      border: Border.all(
                                                        color: Colors.white24,
                                                        width: 2,
                                                      ),
                                                    ),
                                                    child: const Icon(
                                                      Icons
                                                          .open_in_full_rounded,
                                                      size: 14,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),

            if (_isLinkingMode)
              Positioned(
                top: 100,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: _stringColor, width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _linkingFromNodeId == null
                              ? "Tap first element to tie string"
                              : "Tap second element to connect",
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 16),
                        GestureDetector(
                          onTap: () => setState(() {
                            _isLinkingMode = false;
                            _linkingFromNodeId = null;
                          }),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white70,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            if (!PreferencesService.focusMode)
              Positioned(
                left: 16,
                bottom: 24,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_model, _transformController]),
                  builder: (context, child) {
                    final size = MediaQuery.of(context).size;
                    const double mapSize = 120.0;
                    const double canvasSize = 50000.0;
                    final scale = mapSize / canvasSize;

                    final matrix = _transformController.value;
                    final viewScale = matrix.getMaxScaleOnAxis();
                    final viewX = -matrix.getTranslation().x / viewScale;
                    final viewY = -matrix.getTranslation().y / viewScale;
                    final viewW = size.width / viewScale;
                    final viewH = size.height / viewScale;

                    return Container(
                      width: mapSize,
                      height: mapSize,
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        border: Border.all(color: Colors.white24),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: viewX * scale,
                            top: viewY * scale,
                            child: Container(
                              width: viewW * scale,
                              height: viewH * scale,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: primaryAccent,
                                  width: 1.5,
                                ),
                                color: primaryAccent.withOpacity(0.2),
                              ),
                            ),
                          ),
                          ..._model.notes.where((n) => n.parentId == null).map((
                            note,
                          ) {
                            return Positioned(
                              left: note.position.dx * scale,
                              top: note.position.dy * scale,
                              child: Container(
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: note.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    );
                  },
                ),
              ),

            if (!_isLinkingMode && !PreferencesService.focusMode)
              Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: FloatingActionButton(
                    onPressed: _showFolderMenu,
                    backgroundColor: primaryAccent,
                    child: const Icon(
                      Icons.create_new_folder_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
              ),

            if (PreferencesService.focusMode)
              Positioned(
                top: 40,
                left: 16,
                child: FloatingActionButton.small(
                  backgroundColor: Colors.black54,
                  onPressed: () => Navigator.pop(context),
                  child: const Icon(Icons.close, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

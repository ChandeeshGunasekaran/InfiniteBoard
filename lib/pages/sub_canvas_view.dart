import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'infinite_canvas_model.dart';
import '../components/audio_node_widget.dart';
import '../components/image_node_widget.dart';
import '../components/text_node_widget.dart';
import '../components/anchor_node_widget.dart';
import '../components/link_node_widget.dart';
import '../components/physics_string_painter.dart';

class SubCanvasView extends StatefulWidget {
  final InfiniteCanvasModel sharedModel;
  final String milestoneId;
  final String milestoneTitle;
  final double startX;
  final double startY;

  const SubCanvasView({
    super.key,
    required this.sharedModel,
    required this.milestoneId,
    required this.milestoneTitle,
    required this.startX,
    required this.startY,
  });

  @override
  State<SubCanvasView> createState() => _SubCanvasViewState();
}

class _SubCanvasViewState extends State<SubCanvasView> {
  final TransformationController _transformController =
      TransformationController();
  Offset _canvasVelocity = Offset.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final size = MediaQuery.of(context).size;
      _transformController.value = Matrix4.identity()
        ..translate(
          -widget.startX + (size.width / 2) - 120,
          -widget.startY + (size.height / 2) - 100,
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14181B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1D2428),
        title: Text(
          widget.milestoneTitle,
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
      body: AnimatedBuilder(
        animation: widget.sharedModel,
        builder: (context, child) {
          final childNotes = widget.sharedModel.notes
              .where((n) => n.parentId == widget.milestoneId)
              .toList();

          return InteractiveViewer(
            transformationController: _transformController,
            boundaryMargin: const EdgeInsets.all(double.infinity),
            minScale: 0.2,
            maxScale: 4.0,
            constrained: false,
            onInteractionUpdate: (details) =>
                setState(() => _canvasVelocity = details.focalPointDelta),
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
                        connections: widget.sharedModel.connections,
                        notes: childNotes,
                        canvasVelocity: _canvasVelocity,
                      ),
                    ),
                  ),
                  ...childNotes.map((note) {
                    String label = 'Label';
                    String content = note.text;
                    if (note.text.contains('|||')) {
                      final p = note.text.split('|||');
                      content = p[0];
                      label = p[1];
                    }

                    return Positioned(
                      left: note.position.dx,
                      top: note.position.dy,
                      child: GestureDetector(
                        onPanUpdate: (details) {
                          if (note.isLocked) return;
                          widget.sharedModel.updateNotePosition(
                            note.id,
                            details.delta,
                          );
                          setState(() => _canvasVelocity = details.delta);
                        },
                        onPanEnd: (details) {
                          setState(() => _canvasVelocity = Offset.zero);
                          if (!note.isLocked)
                            widget.sharedModel.onDragEnd(note.id);
                        },
                        onLongPress: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: const Color(0xFF1D2428),
                              title: const Text(
                                "Manage Item",
                                style: TextStyle(color: Colors.white),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text("Cancel"),
                                ),
                                TextButton(
                                  onPressed: () {
                                    widget.sharedModel.groupNote(note.id, null);
                                    Navigator.pop(ctx);
                                  },
                                  child: const Text("Move to Main Board"),
                                ),
                                TextButton(
                                  onPressed: () {
                                    widget.sharedModel.deleteNote(
                                      note.id,
                                      note.projectId,
                                    );
                                    Navigator.pop(ctx);
                                  },
                                  child: const Text(
                                    "Delete",
                                    style: TextStyle(color: Colors.redAccent),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                        child: SizedBox(
                          width: note.width,
                          height: note.height,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Builder(
                                    builder: (context) {
                                      if (note.type == 'anchor')
                                        return AnchorNodeWidget(
                                          color: note.color,
                                        );
                                      if (note.type == 'link')
                                        return LinkNodeWidget(
                                          url: content,
                                          label: label,
                                          color: note.color,
                                        );
                                      if (note.type == 'audio')
                                        return AudioNodeWidget(
                                          filePath: content,
                                          color: note.color,
                                          label: label,
                                          onEdit: () {},
                                        );
                                      if (note.type == 'image')
                                        return ImageNodeWidget(
                                          filePath: content,
                                          color: note.color,
                                          label: label,
                                          onEdit: () {},
                                        );
                                      return TextNodeWidget(
                                        text: content,
                                        color: note.color,
                                        onEdit: () {},
                                      );
                                    },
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

                              // --- FIX: SELECTIVE RESIZING (TEXT & IMAGE ONLY) ---
                              if (!note.isLocked &&
                                  (note.type == 'text' || note.type == 'image'))
                                Positioned(
                                  right: -10,
                                  bottom: -10,
                                  child: GestureDetector(
                                    onPanUpdate: (details) {
                                      final currentScale = _transformController
                                          .value
                                          .getMaxScaleOnAxis();
                                      double newW =
                                          note.width +
                                          (details.delta.dx / currentScale);
                                      double newH =
                                          note.height +
                                          (details.delta.dy / currentScale);

                                      // --- SAFE BOUNDS FIX ---
                                      if (newW < 240) newW = 240;
                                      if (newH < 150) newH = 150;

                                      widget.sharedModel.updateNoteSize(
                                        note.id,
                                        newW,
                                        newH,
                                      );
                                    },
                                    child: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF4B39EF),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white24,
                                          width: 2,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.open_in_full_rounded,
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
                    );
                  }).toList(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

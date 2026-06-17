import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class MediaService {
  // Singleton pattern
  static final MediaService instance = MediaService._init();
  MediaService._init();

  final ImagePicker _imagePicker = ImagePicker();
  final AudioRecorder _audioRecorder = AudioRecorder();

  // ==========================================
  // IMAGE HANDLING
  // ==========================================

  /// Opens the camera or gallery and returns the local file path of the image.
  Future<String?> pickImage({required bool fromCamera}) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 80, // Compresses slightly to save SQLite space
      );
      return image?.path;
    } catch (e) {
      print("Error picking image: $e");
      return null;
    }
  }

  // ==========================================
  // AUDIO HANDLING (FILE PICKER)
  // ==========================================

  // ==========================================
  // AUDIO HANDLING (FILE PICKER)
  // ==========================================

  /// Opens the device file explorer to select an existing music/audio file.
  Future<String?> pickAudioFile() async {
    try {
      // Put .platform back in!
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
      );

      if (result != null && result.files.single.path != null) {
        return result.files.single.path;
      }
      return null;
    } catch (e) {
      print("Error picking audio file: $e");
      return null;
    }
  }

  // ==========================================
  // AUDIO HANDLING (LIVE RECORDING)
  // ==========================================

  Future<bool> hasRecordPermission() async {
    return await _audioRecorder.hasPermission();
  }

  Future<bool> isRecording() async {
    return await _audioRecorder.isRecording();
  }

  /// Starts recording and saves the temporary file to the app's document directory
  Future<void> startRecording() async {
    try {
      if (await hasRecordPermission()) {
        // Get the secure app directory
        final directory = await getApplicationDocumentsDirectory();

        // Create a unique file name
        final fileName =
            'audio_note_${DateTime.now().millisecondsSinceEpoch}.m4a';
        final filePath = p.join(directory.path, fileName);

        // Start recording
        await _audioRecorder.start(const RecordConfig(), path: filePath);
      }
    } catch (e) {
      print("Error starting record: $e");
    }
  }

  /// Stops the recording and returns the path to the newly saved audio file
  Future<String?> stopRecording() async {
    try {
      final path = await _audioRecorder.stop();
      return path;
    } catch (e) {
      print("Error stopping record: $e");
      return null;
    }
  }

  // Cleanup when app closes
  void dispose() {
    _audioRecorder.dispose();
  }
}

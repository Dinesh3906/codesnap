import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const CodeSnapApp());
}

class CodeSnapApp extends StatelessWidget {
  const CodeSnapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodeSnap',
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: Colors.blueAccent,
        scaffoldBackgroundColor: const Color(0xFF121212),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  File? _image;
  String _extractedText = "";
  bool _isProcessing = false;
  bool _isServerOnline = false;
  String _selectedMode = "paste"; // "paste" or "type"
  final ImagePicker _picker = ImagePicker();
  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  @override
  void initState() {
    super.initState();
    _checkConnection();
  }

  Future<void> _checkConnection() async {
    try {
      final response = await http.get(Uri.parse("http://localhost:5000/ping")).timeout(const Duration(seconds: 2));
      setState(() {
        _isServerOnline = response.statusCode == 200;
      });
    } catch (_) {
      setState(() {
        _isServerOnline = false;
      });
    }
  }

  Future<void> _takePhoto() async {
    final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      setState(() {
        _image = File(photo.path);
        _extractedText = "";
      });
      _processImage();
    }
  }

  Future<void> _pickFromGallery() async {
    final XFile? photo = await _picker.pickImage(source: ImageSource.gallery);
    if (photo != null) {
      setState(() {
        _image = File(photo.path);
        _extractedText = "";
      });
      _processImage();
    }
  }

  Future<void> _processImage() async {
    if (_image == null) return;

    setState(() => _isProcessing = true);

    try {
      final inputImage = InputImage.fromFile(_image!);
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
      
      setState(() {
        _extractedText = recognizedText.text;
      });
    } catch (e) {
      _showSnackBar("OCR Error: $e");
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _sendToLaptop() async {
    if (_extractedText.isEmpty) {
      _showSnackBar("No text to send!");
      return;
    }

    setState(() => _isProcessing = true);

    try {
      // With ADB Reverse, localhost:5000 on the phone maps to the laptop
      final response = await http.post(
        Uri.parse("http://localhost:5000/send"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "text": _extractedText,
          "mode": _selectedMode,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        _showSnackBar("Successfully sent (${_selectedMode == 'paste' ? 'Pasted' : 'Typed'})!");
      } else {
        _showSnackBar("Server Error: ${response.statusCode}");
      }
    } catch (e) {
      _showSnackBar("Connection failed. Check USB/ADB Reverse. Error: $e");
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _textRecognizer.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("CodeSnap"),
            const SizedBox(width: 10),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: _isServerOnline ? Colors.greenAccent : Colors.redAccent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (_isServerOnline ? Colors.greenAccent : Colors.redAccent).withOpacity(0.5),
                    blurRadius: 5,
                    spreadRadius: 2,
                  )
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _checkConnection,
            tooltip: "Check Laptop Connection",
          ),
        ],
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Image Preview Container
            Container(
              height: 300,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.blueAccent.withOpacity(0.5)),
              ),
              child: _image == null
                  ? const Center(child: Text("No Image Selected", style: TextStyle(color: Colors.grey)))
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(19),
                      child: Image.file(_image!, fit: BoxFit.cover),
                    ),
            ),
            const SizedBox(height: 25),
            
            // Buttons Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _actionButton(
                  icon: Icons.camera_alt,
                  label: "Camera",
                  onPressed: _takePhoto,
                ),
                _actionButton(
                  icon: Icons.photo_library,
                  label: "Gallery",
                  onPressed: _pickFromGallery,
                ),
              ],
            ),
            
            const SizedBox(height: 30),
            
            // Text Recognition Display
            if (_extractedText.isNotEmpty || _isProcessing)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Extracted Text:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      if (_isProcessing) const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: SelectableText(
                      _extractedText.isEmpty && _isProcessing ? "Extracting..." : _extractedText,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 25),
                  
                  // Mode Selection Toggle
                  const Text("Transfer Mode:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'paste', label: Text('Fast Paste'), icon: Icon(Icons.bolt)),
                        ButtonSegment(value: 'type', label: Text('Humanoid Type'), icon: Icon(Icons.keyboard)),
                      ],
                      selected: {_selectedMode},
                      onSelectionChanged: (Set<String> newSelection) {
                        setState(() {
                          _selectedMode = newSelection.first;
                        });
                      },
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: Colors.blueAccent.withOpacity(0.3),
                        selectedForegroundColor: Colors.blueAccent,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 25),
                  
                  // Send Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: Icon(_selectedMode == 'paste' ? Icons.send_rounded : Icons.keyboard_command_key),
                      label: Text(_selectedMode == 'paste' ? "Instant Paste" : "Humanoid Type", style: const TextStyle(fontSize: 18)),
                      onPressed: _isProcessing ? null : _sendToLaptop,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({required IconData icon, required String label, required VoidCallback onPressed}) {
    return Column(
      children: [
        IconButton.filledTonal(
          onPressed: onPressed,
          icon: Icon(icon, size: 30),
          padding: const EdgeInsets.all(15),
          style: IconButton.styleFrom(backgroundColor: Colors.blueAccent.withOpacity(0.2)),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeClient();
  runApp(const PlantVision());
}

class PlantVision extends StatelessWidget {
  const PlantVision({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PlantVision', debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.green), useMaterial3: true),
    home: const Home(),
  );
}

class Home extends StatelessWidget {
  const Home({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('PlantVision 🌱')),
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
      mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [const Icon(Icons.local_florist, size: 100, color: Colors.green),
        const SizedBox(height: 20), const Text('Discover plants around you', textAlign: TextAlign.center, style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12), const Text('Take a photo, review optional AI labels, and save your plant notes.', textAlign: TextAlign.center),
        const SizedBox(height: 32), FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanPage())), icon: const Icon(Icons.camera_alt), label: const Text('Scan a plant')),
        const SizedBox(height: 12), OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryPage())), icon: const Icon(Icons.history), label: const Text('Scan history')),
      ])),
  );
}

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}
class _ScanPageState extends State<ScanPage> {
  CameraController? camera;
  XFile? photo;
  final name = TextEditingController();
  final notes = TextEditingController();
  String status = 'Initializing camera…';
  String suggestions = '';
  bool busy = false;

  @override
  void initState() { super.initState(); initCamera(); }
  Future<void> initCamera() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      setState(() => status = 'Camera scanning is available on Android/iOS in this build.'); return;
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw Exception('No camera available');
      final back = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.back, orElse: () => cameras.first);
      final c = CameraController(back, ResolutionPreset.medium, enableAudio: false);
      camera = c;
      await c.initialize();
      if (mounted) setState(() => status = 'Point at a plant and capture a photo.');
    } catch (e) { if (mounted) setState(() => status = 'Camera unavailable: $e'); }
  }
  Future<void> capture() async {
    if (camera == null || !camera!.value.isInitialized || busy) return;
    setState(() { busy = true; status = 'Capturing…'; });
    try {
      final image = await camera!.takePicture();
      if (!mounted) return;
      setState(() { photo = image; status = 'Enter or confirm the plant name.'; });
      ImageLabeler? labeler;
      try {
        labeler = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.5));
        final labels = await labeler.processImage(InputImage.fromFilePath(image.path));
        if (mounted) setState(() => suggestions = labels.take(5).map((l) => '${l.label} (${(l.confidence * 100).round()}%)').join(', '));
      } catch (_) {
        if (mounted) setState(() => suggestions = 'AI labels unavailable. Enter the plant name manually.');
      } finally { await labeler?.close(); }
    } catch (e) { if (mounted) setState(() => status = 'Capture failed: $e'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> save() async {
    if (name.text.trim().isEmpty) { setState(() => status = 'Please enter a plant name.'); return; }
    setState(() { busy = true; status = 'Saving to Serverpod…'; });
    try {
      await client.plant.saveScan(name.text.trim(), notes.text.trim());
      if (mounted) setState(() => status = 'Saved successfully! Open Scan history from the home screen.');
    } catch (e) { if (mounted) setState(() => status = 'Could not save. Check the server connection and try again.'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override
  void dispose() { camera?.dispose(); name.dispose(); notes.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Scan a plant')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      SizedBox(height: 300, child: photo != null ? Image.file(File(photo!.path), fit: BoxFit.contain) : camera?.value.isInitialized == true ? CameraPreview(camera!) : const Center(child: Icon(Icons.camera_alt, size: 70))),
      const SizedBox(height: 12), Text(status),
      if (photo == null) FilledButton.icon(onPressed: busy ? null : capture, icon: const Icon(Icons.camera), label: const Text('Capture photo')),
      if (photo != null) ...[
        Text('AI image labels (not plant identification): $suggestions'),
        const Text('Confirm the plant yourself. The AI does not reliably identify plant species or health.'),
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Plant name')),
        TextField(controller: notes, maxLines: 3, decoration: const InputDecoration(labelText: 'Your observations / care notes')),
        FilledButton.icon(onPressed: busy ? null : save, icon: const Icon(Icons.cloud_upload), label: const Text('Save scan')),
        TextButton(onPressed: busy ? null : () => setState(() { photo = null; suggestions = ''; name.clear(); notes.clear(); status = 'Ready to scan again.'; }), child: const Text('Scan another plant')),
      ],
    ]),
  );
}

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}
class _HistoryPageState extends State<HistoryPage> {
  late Future<List<PlantScan>> scans;
  @override
  void initState() { super.initState(); scans = client.plant.getScans(); }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Scan history')),
    body: FutureBuilder<List<PlantScan>>(future: scans, builder: (context, snapshot) {
      if (snapshot.hasError) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('Could not load history. Check your server connection.'), TextButton(onPressed: () => setState(() => scans = client.plant.getScans()), child: const Text('Retry'))]));
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final rows = snapshot.data!;
      if (rows.isEmpty) return const Center(child: Text('No scans yet.'));
      return ListView.builder(itemCount: rows.length, itemBuilder: (context, i) => ListTile(leading: const CircleAvatar(child: Icon(Icons.eco)), title: Text(rows[i].plantName), subtitle: Text('${rows[i].notes}\n${rows[i].scannedAt.toLocal()}'), isThreeLine: true));
    }),
  );
}

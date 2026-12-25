import 'package:serverpod/serverpod.dart';
import '../generated/protocol.dart';

class PlantEndpoint extends Endpoint {
  Future<PlantScan> saveScan(Session session, String name, String notes) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty || cleanName.length > 100 || notes.length > 1000) {
      throw ArgumentError('Enter a plant name (1–100 characters) and notes up to 1000 characters.');
    }
    return PlantScan.db.insertRow(session, PlantScan(
      plantName: cleanName, notes: notes.trim(), scannedAt: DateTime.now().toUtc(),
    ));
  }

  // Public shared demo history, not suitable for private user data.
  Future<List<PlantScan>> getScans(Session session) =>
      PlantScan.db.find(session, orderBy: (t) => t.id, orderDescending: true, limit: 50);
}

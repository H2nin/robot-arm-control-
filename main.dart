import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Robot Arm Control',
      theme: ThemeData(primarySwatch: Colors.deepPurple),
      home: const ControlPanel(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class ControlPanel extends StatefulWidget {
  const ControlPanel({super.key});

  @override
  State<ControlPanel> createState() => _ControlPanelState();
}

class _ControlPanelState extends State<ControlPanel> {
  double motor1 = 0;
  double motor2 = 0;
  double motor3 = 0;
  double motor4 = 0;

  BluetoothDevice? connectedDevice;
  BluetoothCharacteristic? targetCharacteristic;

  String logText = "";

  void log(String text) {
    setState(() {
      logText += text + "\n";
    });
  }

  void resetMotors() {
    setState(() {
      motor1 = 0;
      motor2 = 0;
      motor3 = 0;
      motor4 = 0;
    });
  }

  void sendData() async {
    if (targetCharacteristic != null) {
      String data =
          "S1:${motor1.round()},S2:${motor2.round()},S3:${motor3.round()},S4:${motor4.round()}";
      await targetCharacteristic!.write(data.codeUnits);
      log("✔ Sent: $data");
    } else {
      log("❌ Not connected to any device");
    }
  }

  Future<void> scanAndConnect() async {
    log("🔍 Scanning for devices...");
    
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 4));

    FlutterBluePlus.scanResults.listen((results) async {
      for (ScanResult r in results) {
        if (r.device.name.isNotEmpty) {
          log("Found device: ${r.device.name}");
          await FlutterBluePlus.stopScan();

          await r.device.connect();
          connectedDevice = r.device;
          log("✅ Connected to ${r.device.name}");

          List<BluetoothService> services = await r.device.discoverServices();
          for (var service in services) {
            for (var characteristic in service.characteristics) {
              if (characteristic.properties.write) {
                targetCharacteristic = characteristic;
                log("✅ Found writable characteristic");
                return;
              }
            }
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Robot Arm Control'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bluetooth),
            onPressed: scanAndConnect,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            sliderTile("Motor 1", motor1, (val) => setState(() => motor1 = val)),
            sliderTile("Motor 2", motor2, (val) => setState(() => motor2 = val)),
            sliderTile("Motor 3", motor3, (val) => setState(() => motor3 = val)),
            sliderTile("Motor 4", motor4, (val) => setState(() => motor4 = val)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(onPressed: resetMotors, child: const Text("Reset")),
                ElevatedButton(onPressed: sendData, child: const Text("Run")),
              ],
            ),
            const SizedBox(height: 20),
            const Text("Log Output:"),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(8),
                color: Colors.black12,
                child: SingleChildScrollView(
                  child: Text(
                    logText,
                    style: const TextStyle(fontFamily: 'Courier'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget sliderTile(String label, double value, Function(double) onChanged) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("$label: ${value.round()}"),
        Slider(
          value: value,
          min: 0,
          max: 180,
          divisions: 180,
          label: value.round().toString(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
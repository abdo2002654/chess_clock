import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum GameMode { fischer, bronstein, hourglass }

class SettingsPage extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  const SettingsPage({super.key, this.initialData});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // Mode selection
  late GameMode selectedMode;

  // Controllers
  late final TextEditingController whiteHrs;
  late final TextEditingController whiteMins;
  late final TextEditingController whiteSecs;
  late final TextEditingController whiteInc;

  late final TextEditingController blackHrs;
  late final TextEditingController blackMins;
  late final TextEditingController blackSecs;
  late final TextEditingController blackInc;

  @override
  void initState() {
    super.initState();
    
    selectedMode = widget.initialData?['gameMode'] ?? GameMode.fischer;
    
    double wt = (widget.initialData?['whiteTime'] ?? 600).toDouble();
    double bt = (widget.initialData?['blackTime'] ?? 600).toDouble();
    double wi = (widget.initialData?['whiteIncrement'] ?? 3).toDouble();
    double bi = (widget.initialData?['blackIncrement'] ?? 3).toDouble();

    whiteHrs = TextEditingController(text: (wt ~/ 3600).toString());
    whiteMins = TextEditingController(text: ((wt % 3600) ~/ 60).toString());
    whiteSecs = TextEditingController(text: (wt % 60).toInt().toString());
    whiteInc = TextEditingController(text: wi.toInt().toString());

    blackHrs = TextEditingController(text: (bt ~/ 3600).toString());
    blackMins = TextEditingController(text: ((bt % 3600) ~/ 60).toString());
    blackSecs = TextEditingController(text: (bt % 60).toInt().toString());
    blackInc = TextEditingController(text: bi.toInt().toString());
  }

  void _validator (String x) {
    int wh = int.tryParse(whiteHrs.text) ?? 0;
    int wm = int.tryParse(whiteMins.text) ?? 0;
    int ws = int.tryParse(whiteSecs.text) ?? 0;

    int bh = int.tryParse(blackHrs.text) ?? 0;
    int bm = int.tryParse(blackMins.text) ?? 0;
    int bs = int.tryParse(blackSecs.text) ?? 0;

    setState(() {
      if (wh > 3) whiteHrs.text = "3";
      if (wh >= 3) {
        whiteHrs.text = "3";
        whiteMins.text = "00";
        whiteSecs.text = "00";
      } else {
        if (wm > 59) whiteMins.text = "59";
        if (ws > 59) whiteSecs.text = "59";
      }

      if (bh > 3) blackHrs.text = "3";
      if (bh >= 3) {
        blackHrs.text = "3";
        blackMins.text = "00";
        blackSecs.text = "00";
      } else {
        if (bm > 59) blackMins.text = "59";
        if (bs > 59) blackSecs.text = "59";
      }

      // Hourglass limit: 3 minutes (180 seconds)
      if (selectedMode == GameMode.hourglass) {
        double whiteTotal = (wh * 3600 + wm * 60 + ws).toDouble();
        if (whiteTotal > 180) {
          whiteHrs.text = "0";
          whiteMins.text = "3";
          whiteSecs.text = "00";
        }

        double blackTotal = (bh * 3600 + bm * 60 + bs).toDouble();
        if (blackTotal > 180) {
          blackHrs.text = "0";
          blackMins.text = "3";
          blackSecs.text = "00";
        }
      }
    });
  }

  @override
  void dispose() {
    whiteHrs.dispose();
    whiteMins.dispose();
    whiteSecs.dispose();
    whiteInc.dispose();
    blackHrs.dispose();
    blackMins.dispose();
    blackSecs.dispose();
    blackInc.dispose();
    super.dispose();
  }

  void _saveSettings() {
    int wh = int.tryParse(whiteHrs.text) ?? 0;
    int wm = int.tryParse(whiteMins.text) ?? 0;
    int ws = int.tryParse(whiteSecs.text) ?? 0;
    int wi = int.tryParse(whiteInc.text) ?? 0;

    int bh = int.tryParse(blackHrs.text) ?? 0;
    int bm = int.tryParse(blackMins.text) ?? 0;
    int bs = int.tryParse(blackSecs.text) ?? 0;
    int bi = int.tryParse(blackInc.text) ?? 0;

    double whiteTotal = (wh * 3600 + wm * 60 + ws).toDouble();
    double blackTotal = (bh * 3600 + bm * 60 + bs).toDouble();

    if (whiteTotal <= 0 || blackTotal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Time cannot be zero for either player!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    
    if (selectedMode == GameMode.hourglass && (whiteTotal > 180 || blackTotal > 180)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Hourglass mode is limited to 3 minutes!"),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }

    Map<String, dynamic> data = {
      "gameMode": selectedMode,
      "whiteTime": whiteTotal,
      "blackTime": blackTotal,
      "whiteIncrement": wi.toDouble(),
      "blackIncrement": bi.toDouble(),
    };

    Navigator.of(context).pop(data);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white)),
        title: const Text('Settings', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.black54,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Game Mode", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: GameMode.values.map((mode) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: ChoiceChip(
                      showCheckmark: false,
                      label: Center(child: Text(mode.name[0].toUpperCase() + mode.name.substring(1))),
                      selected: selectedMode == mode,
                      onSelected: (selected) {
                        if (selected) {
                           setState(() {
                             selectedMode = mode;
                             _validator(""); // Trigger validation for new mode
                           });
                        }
                      },
                      selectedColor: Colors.deepPurple,
                      backgroundColor: Colors.grey[900],
                      labelStyle: TextStyle(color: selectedMode == mode ? Colors.white : Colors.white70),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 30),
            const Text("White's Time", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _buildTextField(whiteHrs, "Hrs", 2)),
                const SizedBox(width: 10),
                Expanded(child: _buildTextField(whiteMins, "Mins", 3)),
                const SizedBox(width: 10),
                Expanded(child: _buildTextField(whiteSecs, "Secs", 3)),
              ],
            ),
            const SizedBox(height: 30),
            const Text("Black's Time", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _buildTextField(blackHrs, "Hrs", 2)),
                const SizedBox(width: 10),
                Expanded(child: _buildTextField(blackMins, "Mins", 3)),
                const SizedBox(width: 10),
                Expanded(child: _buildTextField(blackSecs, "Secs", 3)),
              ],
            ),
            
            if (selectedMode != GameMode.hourglass) ...[
              const SizedBox(height: 30),
              const Text("Increments (Secs)", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _buildTextField(whiteInc, "White", 3)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildTextField(blackInc, "Black", 3)),
                ],
              ),
            ],
            
            const SizedBox(height: 40),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: _saveSettings,
              child: const Text('Apply Settings',
                  style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, int size) {
    return TextField(
      controller: controller,
      onChanged: _validator,
      onTap: () => controller.selection = TextSelection(baseOffset: 0, extentOffset: controller.value.text.length),
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54, fontSize: 12),
        enabledBorder: const OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
        focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Colors.deepPurple, width: 2)),
      ),
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(size)
      ]
    );
  }
}

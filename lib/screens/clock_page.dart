import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'settings_page.dart';

enum Role { black, white }

enum GameState { still, finished, paused, on }

class ClockPage extends StatefulWidget {
  const ClockPage({super.key});

  @override
  State<ClockPage> createState() => _ClockPageState();
}

class _ClockPageState extends State<ClockPage> {
  // Game Settings
  GameMode gameMode = GameMode.fischer;

  double blackInitial = 600;
  double blackTime = 600;
  double blackInitialIncrement = 3;
  int blackMoves = 0;

  double whiteInitial = 600;
  double whiteTime = 600;
  double whiteInitialIncrement = 3;
  int whiteMoves = 0;

  // Accuracy tracking
  final Stopwatch _turnStopwatch = Stopwatch();
  double _lastElapsedSeconds = 0;

  double whiteTimeAtTurnStart = 600;
  double blackTimeAtTurnStart = 600;

  // Manual Time Controllers
  final TextEditingController manualHrs = TextEditingController(text: "0");
  final TextEditingController manualMins = TextEditingController(text: "10");
  final TextEditingController manualSecs = TextEditingController(text: "00");

  Role currentRole = Role.white;
  GameState gameState = GameState.still;

  Timer? _timer;
  bool get isOn => gameState == GameState.on;

  Color get whiteColor {
    if (isOn && currentRole == Role.white) {
      return whiteTime <= 30 ? const Color(0xffAE6600) : const Color(0x991F0083);
    } else if (gameState == GameState.paused && currentRole == Role.white) {
      return const Color(0xffeae5fd);
    } else if (gameState == GameState.finished && whiteTime <= 0) {
      return const Color(0xffA10D00);
    } else {
      return Colors.white;
    }
  }

  Color get blackColor {
    if (isOn && currentRole == Role.black) {
      return blackTime <= 30 ? const Color(0xffAE6600) : const Color(0x991F0083);
    } else if (gameState == GameState.paused && currentRole == Role.black) {
      return const Color(0xffeae5fd);
    } else if (gameState == GameState.finished && blackTime <= 0) {
      return const Color(0xffA10D00);
    } else {
      return Colors.white;
    }
  }

  Color get whiteTextColor {
    if (isOn && currentRole == Role.white) {
      return whiteTime <= 30 ? const Color(0xffffcf8a) : const Color(0xffeae5fd);
    } else if (gameState == GameState.paused && currentRole == Role.white) {
      return const Color(0x991F0083);
    } else if (gameState == GameState.finished && whiteTime <= 0) {
      return const Color(0xffffb4aa);
    } else {
      return Colors.black;
    }
  }

  Color get blackTextColor {
    if (isOn && currentRole == Role.black) {
      return blackTime <= 30 ? const Color(0xffffcf8a) : const Color(0xffeae5fd);
    } else if (gameState == GameState.paused && currentRole == Role.black) {
      return const Color(0x991F0083);
    } else if (gameState == GameState.finished && blackTime <= 0) {
      return const Color(0xffffb4aa);
    } else {
      return Colors.black;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _turnStopwatch.start();
    _lastElapsedSeconds = 0;

    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (whiteTime <= 0 || blackTime <= 0) {
        _stopAndFinalizeTurn();
        setState(() => gameState = GameState.finished);
        HapticFeedback.heavyImpact();
        return;
      }

      final double currentElapsed = _turnStopwatch.elapsedMilliseconds / 1000.0;
      final double delta = currentElapsed - _lastElapsedSeconds;
      _lastElapsedSeconds = currentElapsed;

      setState(() {
        if (currentRole == Role.white) {
          whiteTime -= delta;
          if (gameMode == GameMode.hourglass) blackTime += delta;
        } else {
          blackTime -= delta;
          if (gameMode == GameMode.hourglass) whiteTime += delta;
        }
      });
    });
  }

  void _stopAndFinalizeTurn() {
    _timer?.cancel();
    _turnStopwatch.stop();
    _turnStopwatch.reset();
    _lastElapsedSeconds = 0;
  }

  void switchTurn(Role role) {
    if (gameState == GameState.paused) {
      HapticFeedback.mediumImpact();
      setState(() {
        gameState = GameState.on;
        _startTimer();
      });
      return;
    }
    if (!isOn || currentRole != role) return;

    HapticFeedback.lightImpact();
    _stopAndFinalizeTurn();

    setState(() {
      if (role == Role.white) {
        if (gameMode == GameMode.fischer) {
          whiteTime += whiteInitialIncrement;
        } else if (gameMode == GameMode.bronstein) {
          double spent = whiteTimeAtTurnStart - whiteTime;
          whiteTime += (spent < whiteInitialIncrement ? spent : whiteInitialIncrement);
        }
        currentRole = Role.black;
        whiteMoves += 1;
        blackTimeAtTurnStart = blackTime;
      } else {
        if (gameMode == GameMode.fischer) {
          blackTime += blackInitialIncrement;
        } else if (gameMode == GameMode.bronstein) {
          double spent = blackTimeAtTurnStart - blackTime;
          blackTime += (spent < blackInitialIncrement ? spent : blackInitialIncrement);
        }
        currentRole = Role.white;
        blackMoves += 1;
        whiteTimeAtTurnStart = whiteTime;
      }
      _startTimer();
    });
  }

  void reset() {
    HapticFeedback.vibrate();
    _stopAndFinalizeTurn();
    whiteTime = whiteInitial;
    blackTime = blackInitial;
    whiteTimeAtTurnStart = whiteInitial;
    blackTimeAtTurnStart = blackInitial;
    gameState = GameState.still;
    currentRole = Role.white;
    blackMoves = 0;
    whiteMoves = 0;
  }

  void playPause() {
    HapticFeedback.selectionClick();
    setState(() {
      if (gameState == GameState.still) {
        whiteTimeAtTurnStart = whiteTime;
        blackTimeAtTurnStart = blackTime;
        gameState = GameState.on;
        _startTimer();
      } else if (gameState == GameState.on) {
        gameState = GameState.paused;
        _stopAndFinalizeTurn();
      } else if (gameState == GameState.paused) {
        gameState = GameState.on;
        _startTimer();
      } else if (gameState == GameState.finished) {
        reset();
      }
    });
  }

  void _validator(String x) {
    int h = int.tryParse(manualHrs.text) ?? 0;
    int m = int.tryParse(manualMins.text) ?? 0;
    int s = int.tryParse(manualSecs.text) ?? 0;

    if (h > 3) _updateController(manualHrs, "3");
    if (h >= 3) {
      _updateController(manualHrs, "3");
      _updateController(manualMins, "00");
      _updateController(manualSecs, "00");
    } else {
      if (m > 59) _updateController(manualMins, "59");
      if (s > 59) _updateController(manualSecs, "59");
    }

    // Hourglass limit: 3 minutes (180 seconds)
    if (gameMode == GameMode.hourglass) {
      double total = (h * 3600 + m * 60 + s).toDouble();
      if (total > 180) {
        _updateController(manualHrs, "0");
        _updateController(manualMins, "3");
        _updateController(manualSecs, "00");
      }
    }
  }

  // Helper to prevent cursor jumping when text is auto-corrected
  void _updateController(TextEditingController controller, String value) {
    if (controller.text != value) {
      controller.value = controller.value.copyWith(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    }
  }

  Future<void> _openSettings(ctx) async {
    HapticFeedback.selectionClick();
    final dynamic result = await Navigator.of(ctx).pushNamed(
      "/settings",
      arguments: {
        "gameMode": gameMode,
        "whiteTime": whiteInitial,
        "blackTime": blackInitial,
        "whiteIncrement": whiteInitialIncrement,
        "blackIncrement": blackInitialIncrement,
      },
    );

    if (result != null && result is Map) {
      setState(() {
        gameMode = result['gameMode'] ?? GameMode.fischer;
        whiteInitial = (result['whiteTime'] ?? 600).toDouble();
        blackInitial = (result['blackTime'] ?? 600).toDouble();
        whiteInitialIncrement = (result['whiteIncrement'] ?? 0).toDouble();
        blackInitialIncrement = (result['blackIncrement'] ?? 0).toDouble();
        reset();
      });
    }
  }

  Future<void> _showResetConfirmation() async {
    HapticFeedback.mediumImpact();
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Reset Clock?'),
          content: const Text('Are you sure you want to reset the timers?'),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Reset', style: TextStyle(color: Colors.red))),
          ],
        );
      },
    );
    if (result == true) setState(() => reset());
  }

  Future<void> manualTime(Role role) async {
    HapticFeedback.selectionClick();
    
    double currentTime = role == Role.white ? whiteTime : blackTime;
    manualHrs.text = (currentTime ~/ 3600).toString();
    manualMins.text = ((currentTime % 3600) ~/ 60).toString();
    manualSecs.text = (currentTime % 60).toInt().toString();

    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          titlePadding: const EdgeInsets.all(10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          icon: const Icon(Icons.timer),
          scrollable: true,
          title: const Text("Manual Time"),
          content: Row(
            children: [
              Expanded(child: _buildManualTextField(manualHrs, "Hrs")),
              const SizedBox(width: 5),
              Expanded(child: _buildManualTextField(manualMins, "Mins")),
              const SizedBox(width: 5),
              Expanded(child: _buildManualTextField(manualSecs, "Secs")),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xffA10D00), foregroundColor: Colors.white),
              child: const Text("Cancel"),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xff095300), foregroundColor: Colors.white),
              child: const Text("Confirm"),
            ),
          ],
        );
      },
    );

    if (result == true) {
      HapticFeedback.mediumImpact();
      setState(() {
        int h = int.tryParse(manualHrs.text) ?? 0;
        int m = int.tryParse(manualMins.text) ?? 0;
        int s = int.tryParse(manualSecs.text) ?? 0;
        double newTime = (h * 3600 + m * 60 + s).toDouble();
        
        if (newTime > 0) {
          double maxSecs = gameMode == GameMode.hourglass ? 180 : 3600 * 3;
          if (newTime <= maxSecs) {
            if (role == Role.white) {
              whiteTime = newTime;
              whiteTimeAtTurnStart = newTime; // Keep in sync for Bronstein logic
            } else {
              blackTime = newTime;
              blackTimeAtTurnStart = newTime; // Keep in sync for Bronstein logic
            }
          }
        }
      });
    }
  }

  Widget _buildManualTextField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      onChanged: _validator,
      onTap: () => controller.selection = TextSelection(baseOffset: 0, extentOffset: controller.value.text.length),
      textAlign: TextAlign.center,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.black54, fontSize: 12),
        enabledBorder: const OutlineInputBorder(borderSide: BorderSide(color: Colors.black26)),
        focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Colors.black54)),
      ),
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(2) // Consistent with main settings
      ],
    );
  }

  String _formatTime(double totalSeconds) {
    if (totalSeconds <= 0) return "00:00";
    int minutes = totalSeconds ~/ 60;
    int seconds = (totalSeconds % 60).floor();
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _stopAndFinalizeTurn();
    manualHrs.dispose();
    manualMins.dispose();
    manualSecs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: RotatedBox(quarterTurns: 2, child: _buildTapScreen(Role.black))),
            Container(
              color: Colors.grey[850],
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(icon: const Icon(Icons.settings, color: Colors.white, size: 30), onPressed: () => _openSettings(context)),
                  IconButton(icon: Icon(isOn ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 40), onPressed: playPause),
                  IconButton(icon: const Icon(Icons.refresh, color: Colors.white, size: 30), onPressed: _showResetConfirmation),
                ],
              ),
            ),
            Expanded(child: _buildTapScreen(Role.white)),
          ],
        ),
      ),
    );
  }

  Widget _buildTapScreen(Role role) {
    final bgColor = role == Role.white ? whiteColor : blackColor;
    final textColor = role == Role.white ? whiteTextColor : blackTextColor;

    String modeLabel = gameMode == GameMode.hourglass ? "Hourglass" : "Increment";
    String modeValue = gameMode == GameMode.hourglass ? "N/A" : "${(role == Role.white ? whiteInitialIncrement : blackInitialIncrement).toInt()}s";

    return Material(
      color: bgColor,
      child: InkWell(
        onTap: () => switchTurn(role),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _formatTime(role == Role.white ? whiteTime : blackTime),
                  style: TextStyle(fontSize: 100, color: textColor, fontWeight: FontWeight.w900, fontFamily: "RobotoMono"),
                ),
                Text(
                  role == Role.white 
                      ? whiteTime > 0 ? ((whiteTime % 1) * 10).toStringAsFixed(0) : "0"
                      : blackTime > 0 ? ((blackTime % 1) * 10).toStringAsFixed(0) : "0",
                  style: TextStyle(fontSize: 40, color: textColor, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                if (!isOn) ...[
                  SizedBox(
                    width: 400,
                    child: Row(
                      children: [
                        Expanded(child: _buildStatColumn(role == Role.white ? whiteMoves.toString() : blackMoves.toString(), "moves", textColor)),
                        Expanded(
                          child: Center(
                            child: IconButton.outlined(
                              disabledColor: textColor.withValues(alpha: 0.3),
                              onPressed: () => manualTime(role),
                              icon: const Icon(Icons.settings_input_composite_outlined),
                              style: IconButton.styleFrom(
                                side: BorderSide(color: textColor, width: 2),
                                foregroundColor: textColor,
                                padding: const EdgeInsets.all(12),
                                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(2))),
                              ),
                            ),
                          ),
                        ),
                        Expanded(child: _buildStatColumn(modeValue, modeLabel, textColor)),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  gameMode == GameMode.hourglass ? "" : "Mode: ${gameMode.name.toUpperCase()}",
                  style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatColumn(String value, String label, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: color, fontSize: 32, fontWeight: FontWeight.w300, fontFamily: "RobotoMono")),
        Text(label, style: TextStyle(fontSize: 16, color: color, fontWeight: FontWeight.w700, fontFamily: "RobotoMono")),
      ],
    );
  }
}

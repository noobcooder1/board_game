import 'dart:async';
import 'package:flutter/material.dart';
import 'dice_game.dart';

class BoardGameScreen extends StatefulWidget {
  const BoardGameScreen({super.key});

  @override
  State<BoardGameScreen> createState() => _BoardGameScreenState();
}

class _BoardGameScreenState extends State<BoardGameScreen> {
  // Game State
  int _currentPosition = 0; // 0 to 23
  int _doubleCount = 0;
  bool _isTrapped = false; // "Uninhabited Island" state
  bool _isMoving = false;
  bool _canRoll = true;

  // Constants
  static const int _totalTiles = 40;
  static const int _islandIndex = 10; // Bottom-Left corner

  void _handleRoll(int sum, bool isDouble) async {
    if (_isMoving) return;

    setState(() {
      _canRoll = false; // Prevent rolling while processing
    });

    // 1. Check Double Rules
    if (isDouble) {
      _doubleCount++;
    } else {
      _doubleCount = 0;
    }

    // 2. Move Piece
    await _movePiece(sum);

    // 3. Post-Move Logic
    if (_isTrapped) {
      // Logic for trapped state if needed
    }

    // 4. Allow next roll
    setState(() {
      _canRoll = true;
    });

    if (isDouble) {
      _showToast("Double! Roll Again!");
    }
  }

  Future<void> _movePiece(int steps) async {
    setState(() {
      _isMoving = true;
    });

    for (int i = 0; i < steps; i++) {
      await Future.delayed(const Duration(milliseconds: 300));
      setState(() {
        _currentPosition = (_currentPosition + 1) % _totalTiles;
      });
    }

    // Check if landed on Island
    if (_currentPosition == _islandIndex) {
      _isTrapped = true;
      _showToast("Trapped on Island!");
    } else {
      _isTrapped = false;
    }

    setState(() {
      _isMoving = false;
    });
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Helper to get (x, y) alignment for a given index (0-23)
  final List<Alignment> _tileCoordinates = const [
    // Bottom Row (Right -> Left)
    Alignment(0.85, 0.85), // 0 (Start)
    Alignment(0.60, 0.85), // 1
    Alignment(0.45, 0.85), // 2
    Alignment(0.30, 0.85), // 3
    Alignment(0.15, 0.85), // 4
    Alignment(0.00, 0.85), // 5
    Alignment(-0.15, 0.85), // 6
    Alignment(-0.30, 0.85), // 7
    Alignment(-0.45, 0.85), // 8
    Alignment(-0.60, 0.85), // 9
    Alignment(-0.85, 0.85), // 10
    // Left Col (Bottom -> Top)
    Alignment(-0.85, 0.60), // 11 (Corner - Island)
    Alignment(-0.85, 0.45), // 12
    Alignment(-0.85, 0.30), // 13
    Alignment(-0.85, 0.15), // 14
    Alignment(-0.85, 0.00), // 15
    Alignment(-0.85, -0.15), // 16
    Alignment(-0.85, -0.30), // 17 (Corner - Island)
    Alignment(-0.85, -0.45), // 18
    Alignment(-0.85, -0.60), // 19
    Alignment(-0.85, -0.85), // 20
    // Top Row (Left -> Right)
    Alignment(-0.60, -0.85), // 21
    Alignment(-0.45, -0.85), // 22
    Alignment(-0.30, -0.85), // 23
    Alignment(-0.15, -0.85), // 24
    Alignment(0.00, -0.85), // 25
    Alignment(0.15, -0.85), // 26
    Alignment(0.30, -0.85), // 27
    Alignment(0.45, -0.85), // 28
    Alignment(0.60, -0.85), // 29
    Alignment(0.85, -0.85), // 30
    // Right Col (Top -> Bottom)
    Alignment(0.85, -0.60), // 31
    Alignment(0.85, -0.45), // 32
    Alignment(0.85, -0.30), // 33
    Alignment(0.85, -0.15), // 34
    Alignment(0.85, 0.00), // 35
    Alignment(0.85, 0.15), // 36
    Alignment(0.85, 0.30), // 37
    Alignment(0.85, 0.45), // 38
    Alignment(0.85, 0.60), // 39
    Alignment(0.85, 0.85), // 40
  ];

  Alignment _getAlignment(int index) {
    if (index < 0 || index >= _tileCoordinates.length) {
      return Alignment.center;
    }
    return _tileCoordinates[index];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: SafeArea(
        child: Center(
          child: AspectRatio(
            aspectRatio: 1.0,
            child: Stack(
              children: [
                // 1. Board Background
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Image.asset(
                      'assets/images/board.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

                // 2. Center Dice Area
                Center(
                  child: SizedBox(
                    width: 200,
                    height: 300,
                    child: AbsorbPointer(
                      absorbing: !_canRoll,
                      child: DiceRollerWidget(onRollResult: _handleRoll),
                    ),
                  ),
                ),

                // 3. Game Piece
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    alignment: _getAlignment(_currentPosition),
                    child: Image.asset(
                      'assets/images/piece.png',
                      width: 40,
                      height: 40,
                    ),
                  ),
                ),

                // 4. Debug/Info Overlay
                Positioned(
                  top: 20,
                  left: 20,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Pos: $_currentPosition\nDoubles: $_doubleCount',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

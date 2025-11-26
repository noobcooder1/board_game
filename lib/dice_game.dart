import 'dart:math';
import 'package:flutter/material.dart';

class DiceRollerWidget extends StatefulWidget {
  final Function(int sum, bool isDouble) onRollResult;

  const DiceRollerWidget({super.key, required this.onRollResult});

  @override
  State<DiceRollerWidget> createState() => _DiceRollerWidgetState();
}

class _DiceRollerWidgetState extends State<DiceRollerWidget>
    with TickerProviderStateMixin {
  int leftDice = 1;
  int rightDice = 1;

  // Animation Controllers
  late AnimationController _controller;
  late Animation<double> _heightAnimation;

  // Dynamic Tweens for rotation
  Tween<double>? _leftRotXTween;
  Tween<double>? _leftRotYTween;
  Tween<double>? _rightRotXTween;
  Tween<double>? _rightRotYTween;

  Animation<double>? _leftRotX;
  Animation<double>? _leftRotY;
  Animation<double>? _rightRotX;
  Animation<double>? _rightRotY;

  // State for result overlay
  bool _showResult = false;
  bool _isDouble = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _heightAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0,
          end: -150, // Reduced height for embedded view
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: -150,
          end: 0,
        ).chain(CurveTween(curve: Curves.bounceOut)),
        weight: 60,
      ),
    ]).animate(_controller);

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _showResult = true;
          _isDouble = leftDice == rightDice;
        });
        // Notify parent
        widget.onRollResult(leftDice + rightDice, _isDouble);
      }
    });

    // Initialize default rotations (0)
    _setupTweens(1, 1);
  }

  void _setupTweens(int leftTarget, int rightTarget) {
    // Calculate target rotations for Left Dice
    final leftTargetRot = _getTargetRotation(leftTarget);
    // Add extra spins (e.g., 2 full rotations)
    final double spin = 4 * pi;

    _leftRotXTween = Tween<double>(begin: 0, end: leftTargetRot.x + spin);
    _leftRotYTween = Tween<double>(begin: 0, end: leftTargetRot.y + spin);

    // Calculate target rotations for Right Dice
    final rightTargetRot = _getTargetRotation(rightTarget);

    // Right dice spins opposite/differently
    _rightRotXTween = Tween<double>(begin: 0, end: rightTargetRot.x + spin);
    _rightRotYTween = Tween<double>(
      begin: 0,
      end: rightTargetRot.y - spin,
    ); // Opposite Y spin

    _leftRotX = _leftRotXTween!.animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _leftRotY = _leftRotYTween!.animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _rightRotX = _rightRotXTween!.animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _rightRotY = _rightRotYTween!.animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  // Returns the (X, Y) rotation needed to bring 'value' to the front
  // Assuming initial state is Face 1 at front.
  ({double x, double y}) _getTargetRotation(int value) {
    switch (value) {
      case 1:
        return (x: 0.0, y: 0.0);
      case 6:
        return (x: 0.0, y: pi); // Back
      case 2:
        return (x: -pi / 2, y: 0.0); // Top
      case 5:
        return (x: pi / 2, y: 0.0); // Bottom
      case 3:
        return (x: 0.0, y: -pi / 2); // Right
      case 4:
        return (x: 0.0, y: pi / 2); // Left
      default:
        return (x: 0.0, y: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void rollDice() {
    if (_controller.isAnimating) return;

    setState(() {
      _showResult = false;
      // 1. Determine result immediately
      leftDice = Random().nextInt(6) + 1;
      rightDice = Random().nextInt(6) + 1;

      // 2. Setup animation to land on this result
      _setupTweens(leftDice, rightDice);
    });

    // 3. Play animation
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Transform.translate(
                      offset: Offset(0, _heightAnimation.value),
                      child: CubeDice(
                        size: 60, // Smaller size for board
                        rotationX: _leftRotX?.value ?? 0,
                        rotationY: _leftRotY?.value ?? 0,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Transform.translate(
                      offset: Offset(0, _heightAnimation.value),
                      child: CubeDice(
                        size: 60, // Smaller size for board
                        rotationX: _rightRotX?.value ?? 0,
                        rotationY: _rightRotY?.value ?? 0,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: rollDice,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.blueAccent,
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 12,
                ),
                elevation: 5,
                shadowColor: Colors.black45,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text(
                'ROLL',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ],
        ),
        if (_showResult) ...[
          // Fireworks (On top of dimmer)
          Positioned.fill(child: FireworkOverlay(isDouble: _isDouble)),
          // Result Box (On top of fireworks)
          Center(
            child: ResultOverlay(
              sum: leftDice + rightDice,
              isDouble: _isDouble,
              onClose: () => setState(() => _showResult = false),
            ),
          ),
        ],
      ],
    );
  }
}

class FireworkOverlay extends StatefulWidget {
  final bool isDouble;
  const FireworkOverlay({super.key, this.isDouble = false});

  @override
  State<FireworkOverlay> createState() => _FireworkOverlayState();
}

class _FireworkOverlayState extends State<FireworkOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Particle> _particles = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(duration: const Duration(seconds: 2), vsync: this)
          ..addListener(() {
            setState(() {
              _updateParticles();
            });
          });

    _controller.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_particles.isEmpty) {
      _explode();
      Future.delayed(const Duration(milliseconds: 500), _explode);
      Future.delayed(const Duration(milliseconds: 1000), _explode);

      if (widget.isDouble) {
        // Extra bursts for double
        Future.delayed(const Duration(milliseconds: 250), _explode);
        Future.delayed(const Duration(milliseconds: 750), _explode);
        Future.delayed(const Duration(milliseconds: 1250), _explode);
      }
    }
  }

  void _explode() {
    if (!mounted) return;
    // Use a fixed size for the explosion area if context size is not available or too small
    final size = MediaQuery.maybeOf(context)?.size ?? const Size(300, 300);
    final centerX = _random.nextDouble() * size.width;
    final centerY = _random.nextDouble() * (size.height * 0.6);

    final color = Color.fromARGB(
      255,
      _random.nextInt(255),
      _random.nextInt(255),
      _random.nextInt(255),
    );

    // Enhanced particle count for double
    final count = widget.isDouble ? 100 : 50;

    for (int i = 0; i < count; i++) {
      final angle = _random.nextDouble() * 2 * pi;
      final speed = _random.nextDouble() * 5 + 2;

      // Enhanced size for double
      final pSize = widget.isDouble
          ? _random.nextDouble() * 5 + 3
          : _random.nextDouble() * 3 + 2;

      _particles.add(
        Particle(
          x: centerX,
          y: centerY,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed,
          color: color,
          life: 1.0,
          size: pSize,
        ),
      );
    }
  }

  void _updateParticles() {
    for (var particle in _particles) {
      particle.x += particle.vx;
      particle.y += particle.vy;
      particle.vy += 0.1;
      particle.life -= 0.02;
    }
    _particles.removeWhere((p) => p.life <= 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: FireworkPainter(_particles),
        size: Size.infinite,
      ),
    );
  }
}

class Particle {
  double x, y;
  double vx, vy;
  Color color;
  double life;
  double size;

  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.life,
    required this.size,
  });
}

class FireworkPainter extends CustomPainter {
  final List<Particle> particles;

  FireworkPainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    for (var particle in particles) {
      final paint = Paint()
        ..color = particle.color.withOpacity(particle.life.clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(particle.x, particle.y), particle.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class ResultOverlay extends StatefulWidget {
  final int sum;
  final bool isDouble;
  final VoidCallback onClose;

  const ResultOverlay({
    super.key,
    required this.sum,
    required this.isDouble,
    required this.onClose,
  });

  @override
  State<ResultOverlay> createState() => _ResultOverlayState();
}

class _ResultOverlayState extends State<ResultOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTap: widget.onClose,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.blueAccent, width: 4),
            boxShadow: [
              BoxShadow(
                color: Colors.blueAccent.withOpacity(0.5),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.isDouble)
                const Text(
                  'DOUBLE!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Colors.orange,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              Text(
                '${widget.sum}',
                style: const TextStyle(
                  fontSize: 60,
                  fontWeight: FontWeight.w900,
                  color: Colors.blueAccent,
                  shadows: [
                    Shadow(
                      color: Colors.black12,
                      offset: Offset(4, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CubeDice extends StatelessWidget {
  final double size;
  final double rotationX;
  final double rotationY;

  const CubeDice({
    super.key,
    required this.size,
    required this.rotationX,
    required this.rotationY,
  });

  @override
  Widget build(BuildContext context) {
    final halfSize = size / 2;

    // Combined rotation matrix
    final transform = Matrix4.identity()
      ..setEntry(3, 2, 0.001) // Perspective
      ..rotateX(rotationX)
      ..rotateY(rotationY);

    // List of faces with their initial transforms
    final faces = [
      _Face(
        transform: Matrix4.identity()
          ..translate(0.0, 0.0, halfSize), // Front (1)
        widget: _buildFaceWidget(1),
      ),
      _Face(
        transform: Matrix4.identity()
          ..translate(0.0, 0.0, -halfSize)
          ..rotateY(pi), // Back (6)
        widget: _buildFaceWidget(6),
      ),
      _Face(
        transform: Matrix4.identity()
          ..translate(halfSize, 0.0, 0.0)
          ..rotateY(pi / 2), // Right (3)
        widget: _buildFaceWidget(3),
      ),
      _Face(
        transform: Matrix4.identity()
          ..translate(-halfSize, 0.0, 0.0)
          ..rotateY(-pi / 2), // Left (4)
        widget: _buildFaceWidget(4),
      ),
      _Face(
        transform: Matrix4.identity()
          ..translate(0.0, -halfSize, 0.0)
          ..rotateX(pi / 2), // Top (2)
        widget: _buildFaceWidget(2),
      ),
      _Face(
        transform: Matrix4.identity()
          ..translate(0.0, halfSize, 0.0)
          ..rotateX(-pi / 2), // Bottom (5)
        widget: _buildFaceWidget(5),
      ),
    ];

    // Sort faces by depth (Z-order)
    faces.sort((a, b) {
      final zA = _transformZ(a.transform, transform);
      final zB = _transformZ(b.transform, transform);
      return zA.compareTo(zB); // Draw furthest first
    });

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: faces.map((face) {
          return Transform(
            transform: transform * face.transform,
            alignment: Alignment.center,
            child: face.widget,
          );
        }).toList(),
      ),
    );
  }

  double _transformZ(Matrix4 faceTransform, Matrix4 worldTransform) {
    // Calculate the center of the face in world space
    final combined = worldTransform * faceTransform;
    final z = combined.getTranslation().z;
    return z;
  }

  Widget _buildFaceWidget(int dots) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[300]!, width: 2),
        borderRadius: BorderRadius.circular(size * 0.15),
        boxShadow: [
          const BoxShadow(
            color: Colors.black12,
            blurRadius: 5,
            spreadRadius: 1,
          ),
        ],
      ),
      child: CustomPaint(painter: DicePainter(dots)),
    );
  }
}

class _Face {
  final Matrix4 transform;
  final Widget widget;

  _Face({required this.transform, required this.widget});
}

class DicePainter extends CustomPainter {
  final int value;

  DicePainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;

    final dotSize = size.width * 0.18;
    final center = size.center(Offset.zero);
    final left = size.width * 0.22;
    final right = size.width * 0.78;
    final top = size.height * 0.22;
    final bottom = size.height * 0.78;

    void drawDot(double x, double y) {
      canvas.drawCircle(Offset(x, y), dotSize / 2, paint);
    }

    if (value % 2 != 0) {
      drawDot(center.dx, center.dy);
    }
    if (value >= 2) {
      drawDot(left, top);
      drawDot(right, bottom);
    }
    if (value >= 4) {
      drawDot(right, top);
      drawDot(left, bottom);
    }
    if (value == 6) {
      drawDot(left, center.dy);
      drawDot(right, center.dy);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

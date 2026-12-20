import 'package:material_ui/material_ui.dart';

class StudyIllustration3D extends StatelessWidget {
  const StudyIllustration3D({super.key, this.scale = 1.0});

  final double scale;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: scale,
      child: SizedBox(
        height: 112,
        width: 132,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // Soft Ambient Glow
            Positioned(
              right: 6,
              bottom: 8,
              child: Container(
                width: 90,
                height: 90,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x557B4DFF),
                      blurRadius: 26,
                      spreadRadius: 5,
                    ),
                  ],
                ),
              ),
            ),

            // Top-right Sparkles
            Positioned(
              top: 4,
              right: 2,
              child: Transform.rotate(
                angle: -0.42,
                child: Row(
                  children: [
                    Container(
                      width: 2.5,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      width: 2.5,
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0DAFF),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Stacked 3D Books
            Positioned(
              left: 0,
              bottom: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _book3D(62, const Color(0xFF4CA6FF), const Color(0xFF2563EB)),
                  const SizedBox(height: 2),
                  _book3D(70, const Color(0xFFFF9838), const Color(0xFFE05319)),
                  const SizedBox(height: 2),
                  _book3D(76, const Color(0xFF9F6BFF), const Color(0xFF6232F0)),
                ],
              ),
            ),

            // 3D Graduation Cap
            Positioned(
              left: 6,
              top: 6,
              child: CustomPaint(
                size: const Size(66, 40),
                painter: _GradCap3DPainter(),
              ),
            ),

            // 3D Tilted Laptop with Play Button
            Positioned(
              right: 0,
              bottom: 6,
              child: Column(
                children: [
                  Transform(
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.002)
                      ..rotateY(-0.18),
                    child: Container(
                      width: 72,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF7C6BFF), Color(0xFF3E4DF5)],
                        ),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: const Color(0xFFEAE8FF), width: 2.4),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x55221B6B),
                            blurRadius: 12,
                            offset: Offset(-3, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: Color(0x33FFFFFF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 80,
                    height: 7,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFE2E6FF), Color(0xFF9EA8D8)],
                      ),
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(6),
                        top: Radius.circular(2),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x66121530),
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _book3D(double width, Color top, Color bottom) {
    return Container(
      width: width,
      height: 15,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ),
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x44000000),
            blurRadius: 4,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          width: width * 0.65,
          height: 7,
          margin: const EdgeInsets.only(right: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F6FF),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

class _GradCap3DPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF3E457A), Color(0xFF1E224A)],
      ).createShader(Rect.fromLTWH(w * 0.2, h * 0.42, w * 0.6, h * 0.48));

    final basePath = Path()
      ..moveTo(w * 0.22, h * 0.45)
      ..lineTo(w * 0.22, h * 0.78)
      ..quadraticBezierTo(w * 0.5, h * 0.96, w * 0.78, h * 0.78)
      ..lineTo(w * 0.78, h * 0.45)
      ..close();
    canvas.drawPath(basePath, basePaint);

    final topPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF565E9E), Color(0xFF282D5C)],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.65));

    final topPath = Path()
      ..moveTo(w * 0.5, 0)
      ..lineTo(w, h * 0.34)
      ..lineTo(w * 0.5, h * 0.64)
      ..lineTo(0, h * 0.34)
      ..close();
    canvas.drawShadow(topPath, const Color(0x88000000), 4, false);
    canvas.drawPath(topPath, topPaint);

    final tasselPaint = Paint()
      ..color = const Color(0xFFFFB72B)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final tasselPath = Path()
      ..moveTo(w * 0.5, h * 0.32)
      ..lineTo(w * 0.16, h * 0.46)
      ..lineTo(w * 0.16, h * 0.85);
    canvas.drawPath(tasselPath, tasselPaint);

    canvas.drawCircle(
      Offset(w * 0.16, h * 0.88),
      3.5,
      Paint()..color = const Color(0xFFFF9800),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class MiniLaptopBooks3D extends StatelessWidget {
  const MiniLaptopBooks3D({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 64,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              width: 66,
              height: 46,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7B61FF), Color(0xFF3E4DF5)],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFDCD8FF), width: 2),
                boxShadow: const [
                  BoxShadow(color: Color(0x667B4DFF), blurRadius: 16),
                ],
              ),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 8,
            child: Container(
              width: 74,
              height: 6,
              decoration: BoxDecoration(
                color: const Color(0xFFD6DCFF),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Positioned(
            left: 2,
            bottom: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 11,
                  decoration: BoxDecoration(
                    color: const Color(0xFF9F6BFF),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  width: 40,
                  height: 11,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF8C32),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StudentHeadphonesGraphic extends StatelessWidget {
  const StudentHeadphonesGraphic({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x44FFFFFF), Color(0x18FFFFFF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x44FFFFFF)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            bottom: 8,
            child: Container(
              width: 66,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF153B8B), Color(0xFF4F28C8)],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0x88FFFFFF)),
              ),
              child: const Icon(Icons.laptop_mac_rounded, color: Colors.white, size: 22),
            ),
          ),
          Positioned(
            top: 12,
            child: Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFFFFD6A5), Color(0xFFF4A261)],
                ),
              ),
              child: const Icon(Icons.headphones_rounded, color: Color(0xFF2B1C63), size: 30),
            ),
          ),
        ],
      ),
    );
  }
}

class PythonLogo3D extends StatelessWidget {
  final double size;
  const PythonLogo3D({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: size * 0.12,
            child: Container(
              width: size * 0.62,
              height: size * 0.56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4B9EFF), Color(0xFF2B6CB0)],
                ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(size * 0.22),
                  topRight: Radius.circular(size * 0.22),
                  bottomLeft: Radius.circular(size * 0.14),
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 3)),
                ],
              ),
              child: Align(
                alignment: const Alignment(-0.4, -0.45),
                child: Container(
                  width: size * 0.12,
                  height: size * 0.12,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            right: size * 0.12,
            child: Container(
              width: size * 0.62,
              height: size * 0.56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFE066), Color(0xFFF59E0B)],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(size * 0.22),
                  bottomRight: Radius.circular(size * 0.22),
                  topRight: Radius.circular(size * 0.14),
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 3)),
                ],
              ),
              child: Align(
                alignment: const Alignment(0.4, 0.45),
                child: Container(
                  width: size * 0.12,
                  height: size * 0.12,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ExcelLogo3D extends StatelessWidget {
  final double size;
  const ExcelLogo3D({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: 2,
            child: Container(
              width: size * 0.72,
              height: size * 0.82,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF34D399), Color(0xFF10B981)],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          Positioned(
            left: 2,
            child: Container(
              width: size * 0.56,
              height: size * 0.56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF047857), Color(0xFF065F46)],
                ),
                borderRadius: BorderRadius.circular(7),
                boxShadow: const [
                  BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(2, 3)),
                ],
              ),
              child: Center(
                child: Text(
                  'X',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: size * 0.34,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WebDevLogo3D extends StatelessWidget {
  final double size;
  const WebDevLogo3D({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8B5CFF), Color(0xFF5327C4)],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x557B4DFF), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Center(
        child: Text(
          '</>',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.38,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
      ),
    );
  }
}

class AiMasteryLogo3D extends StatelessWidget {
  final double size;
  const AiMasteryLogo3D({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFA855F7), Color(0xFF0F2B6B)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xAAFFFFFF), width: 1.4),
        boxShadow: const [
          BoxShadow(color: Color(0x55A855F7), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Center(
        child: Text(
          'AI',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.4,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

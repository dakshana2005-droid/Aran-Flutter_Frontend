import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_theme.dart';

enum ServiceType {
  electrical,
  plumbing,
  vehicleService,
  acRepair,
  painting,
  applianceRepair,
}

/// A single rounded white card for a service category:
/// - Coloured icon centered at the top
/// - Semi-bold, clean dark navy label at the bottom (max 2 lines)
/// - Subtle elevation shadow matching Image A
class ServiceGridCard extends StatelessWidget {
  const ServiceGridCard({
    super.key,
    required this.type,
    required this.label,
    required this.onTap,
  });

  final ServiceType type;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 108,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A0F172A),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon representation
              SizedBox(
                height: 40,
                width: 44,
                child: Center(
                  child: _buildServiceIcon(type),
                ),
              ),
              const SizedBox(height: 8),
              // Clean medium-to-semi-bold label (not extra bold, not too light)
              NearFixCustomerText(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  height: 1.18,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServiceIcon(ServiceType type) {
    final assetPath = switch (type) {
      ServiceType.electrical => 'assets/icons/nearfix/electrical.png',
      ServiceType.plumbing => 'assets/icons/nearfix/plumbing.png',
      ServiceType.vehicleService => 'assets/icons/nearfix/vehicle_service.png',
      ServiceType.acRepair => 'assets/icons/nearfix/ac_repair.png',
      ServiceType.painting => 'assets/icons/nearfix/painting.png',
      ServiceType.applianceRepair => 'assets/icons/nearfix/appliance_repair.png',
    };

    return Image.asset(
      assetPath,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return _buildFallbackIcon(type);
      },
    );
  }

  Widget _buildFallbackIcon(ServiceType type) {
    switch (type) {
      case ServiceType.electrical:
        return const Icon(
          Icons.bolt_rounded,
          color: Color(0xFFFF7A00),
          size: 36,
        );

      case ServiceType.plumbing:
        return const _PlumbingIcon();

      case ServiceType.vehicleService:
        return const _VehicleIcon();

      case ServiceType.acRepair:
        return const _AcRepairIcon();

      case ServiceType.painting:
        return const Icon(
          Icons.format_paint_rounded,
          color: Color(0xFFFF7A00),
          size: 34,
        );

      case ServiceType.applianceRepair:
        return const Icon(
          Icons.local_laundry_service_rounded,
          color: Color(0xFF475569),
          size: 34,
        );
    }
  }
}

/// Faucet with bright blue water drop matching screenshot
class _PlumbingIcon extends StatelessWidget {
  const _PlumbingIcon();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(36, 36),
      painter: _PlumbingPainter(),
    );
  }
}

class _PlumbingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pipePaint = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..style = PaintingStyle.fill
      ..strokeCap = StrokeCap.round;

    // Tap body: horizontal pipe + downward nozzle
    final pipePath = Path()
      ..moveTo(size.width * 0.15, size.height * 0.40)
      ..lineTo(size.width * 0.65, size.height * 0.40)
      ..quadraticBezierTo(
        size.width * 0.80,
        size.height * 0.40,
        size.width * 0.80,
        size.height * 0.55,
      )
      ..lineTo(size.width * 0.80, size.height * 0.65)
      ..lineTo(size.width * 0.65, size.height * 0.65)
      ..lineTo(size.width * 0.65, size.height * 0.55)
      ..lineTo(size.width * 0.15, size.height * 0.55)
      ..close();

    canvas.drawPath(pipePath, pipePaint);

    // Tap top handle
    final handlePaint = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.35,
          size.height * 0.22,
          size.width * 0.25,
          size.height * 0.12,
        ),
        const Radius.circular(3),
      ),
      handlePaint,
    );

    // Water drop
    final dropPaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..style = PaintingStyle.fill;

    final dropPath = Path()
      ..moveTo(size.width * 0.725, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.86,
        size.width * 0.725,
        size.height * 0.95,
      )
      ..quadraticBezierTo(
        size.width * 0.63,
        size.height * 0.86,
        size.width * 0.725,
        size.height * 0.72,
      )
      ..close();

    canvas.drawPath(dropPath, dropPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Orange car icon matching screenshot
class _VehicleIcon extends StatelessWidget {
  const _VehicleIcon();

  @override
  Widget build(BuildContext context) {
    return const Icon(
      Icons.directions_car_rounded,
      color: Color(0xFFFF7A00),
      size: 36,
    );
  }
}

/// AC unit with cool breeze waves matching screenshot
class _AcRepairIcon extends StatelessWidget {
  const _AcRepairIcon();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(40, 36),
      painter: _AcUnitPainter(),
    );
  }
}

class _AcUnitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // AC Main Body
    final bodyPaint = Paint()
      ..color = const Color(0xFF64748B)
      ..style = PaintingStyle.fill;

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.05,
        size.height * 0.15,
        size.width * 0.90,
        size.height * 0.40,
      ),
      const Radius.circular(5),
    );
    canvas.drawRRect(bodyRect, bodyPaint);

    // AC Bottom air vent line
    final ventPaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(size.width * 0.12, size.height * 0.46),
      Offset(size.width * 0.88, size.height * 0.46),
      ventPaint,
    );

    // Cool breeze wavy lines (3 cyan waves)
    final wavePaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final xPositions = [0.28, 0.50, 0.72];
    for (final x in xPositions) {
      final wavePath = Path()
        ..moveTo(size.width * x, size.height * 0.62)
        ..quadraticBezierTo(
          size.width * (x - 0.04),
          size.height * 0.73,
          size.width * x,
          size.height * 0.84,
        )
        ..quadraticBezierTo(
          size.width * (x + 0.04),
          size.height * 0.92,
          size.width * x,
          size.height * 0.98,
        );
      canvas.drawPath(wavePath, wavePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

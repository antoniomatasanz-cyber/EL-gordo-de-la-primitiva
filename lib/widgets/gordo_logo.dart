import 'package:material_ui/material_ui.dart';

class GordoLogo extends StatelessWidget {
  const GordoLogo({super.key, this.size = 112, this.showTitle = true});

  final double size;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/gordo_logo.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
        ),
        if (showTitle) ...[
          const SizedBox(height: 12),
          Text(
            'GordoSimple Pro',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: const Color(0xFF68202A),
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ],
    );
  }
}

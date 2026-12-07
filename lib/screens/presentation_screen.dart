import 'package:material_ui/material_ui.dart';

class PresentationScreen extends StatelessWidget {
  final Widget nextScreen;

  const PresentationScreen({
    super.key,
    required this.nextScreen,
  });

  @override
  Widget build(BuildContext context) {
    const burgundy = Color(0xFF8B2433);
    const darkBurgundy = Color(0xFF5C1521);
    const gold = Color(0xFFC79A34);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F5F0),
      body: SafeArea(
        child: Column(
          children: [
            // Header con degradado elegante
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [darkBurgundy, burgundy],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFFAF6EE),
                      border: Border.all(color: gold, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.casino,
                      size: 44,
                      color: burgundy,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'GordoSimple Pro',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: gold.withAlpha(50),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: gold, width: 1),
                    ),
                    child: const Text(
                      'El Gordo de la Primitiva',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFFFE094),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Contenido con características principales
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
                child: Column(
                  children: [
                    _FeatureCard(
                      icon: Icons.local_fire_department_rounded,
                      iconColor: const Color(0xFFD32F2F),
                      title: 'Estrategia Calientes, Fríos y Mixtos',
                      description:
                          'Genera combinaciones según la frecuencia de aparición de los números (Top 20) o al azar cuando tú lo decidas.',
                    ),
                    const SizedBox(height: 14),
                    _FeatureCard(
                      icon: Icons.analytics_rounded,
                      iconColor: const Color(0xFF1976D2),
                      title: 'Top 20 Frecuencias e Historial',
                      description:
                          'Consulta el resumen del último año o el historial completo con estética de bolas claras y frecuencias ordenadas.',
                    ),
                    const SizedBox(height: 14),
                    _FeatureCard(
                      icon: Icons.shield_rounded,
                      iconColor: const Color(0xFF388E3C),
                      title: 'Acceso Privado y Seguro',
                      description:
                          'Tus combinaciones y datos permanecen guardados únicamente en este dispositivo, protegidos por PIN.',
                    ),
                  ],
                ),
              ),
            ),

            // Botón de acción principal
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: burgundy,
                    foregroundColor: Colors.white,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: gold, width: 2),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => nextScreen),
                    );
                  },
                  icon: const Icon(Icons.arrow_forward_rounded, size: 22),
                  label: const Text(
                    'Entrar a la Aplicación',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8DFD1), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withAlpha(20),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2C2C2C),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF666666),
                    height: 1.35,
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

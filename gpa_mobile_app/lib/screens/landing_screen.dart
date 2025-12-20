import 'package:flutter/material.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.06).animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));
    _pulseController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Use the exact primary green used in main.dart to ensure consistent shiny green
    const primaryGreen = Color(0xFF00C853);
    final primary = primaryGreen;
    final bg = primary.withAlpha((0.06 * 255).round());

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: primary,
        elevation: 0,
        centerTitle: true,
        title: const Text('GPA / CGPA Calculator & Simulator'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              decoration: BoxDecoration(
                color: primary,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
              ),
              child: Column(
                children: [
                  Text('Welcome', style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Quickly compute GPA, CGPA and simulate grade combinations', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70), textAlign: TextAlign.center),
                ],
              ),
            ),

            const SizedBox(height: 18),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Why use this app?', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Text('• Manual GPA and CGPA calculations for a semester', style: theme.textTheme.bodyMedium),
                          Text('• Predict GPA needed to reach a target CGPA', style: theme.textTheme.bodyMedium),
                          Text('• Predict CGPA that can be reached with a target GPA', style: theme.textTheme.bodyMedium),
                          Text('• Simulate grade combinations for target GPA', style: theme.textTheme.bodyMedium),
                          const SizedBox(height: 12),
                          Text('Inputs:', style: theme.textTheme.titleSmall),
                          const SizedBox(height: 6),
                          Text('You will be asked to provide credit units per course (CU). Check your curriculum or student Portal for accurate CU values.', style: theme.textTheme.bodySmall),
                        ]),
                      ),
                    ),

                    const SizedBox(height: 22),

                    Center(
                      child: ScaleTransition(
                        scale: _pulseAnim,
                        child: ElevatedButton(
                                onPressed: () => Navigator.pushNamed(context, '/select'),
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E7D32), padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                child: const Text('Continue', style: TextStyle(fontSize: 18, color: Colors.white)),
                              ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Footer with high-contrast developer credit
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          'Developed by Denis Junior • 0762924109 • denisjunior3743@gmail.com',
                          style: theme.textTheme.bodySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

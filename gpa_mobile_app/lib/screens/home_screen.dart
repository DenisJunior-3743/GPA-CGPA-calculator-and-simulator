import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GPA & CGPA Simulator')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(onPressed: () => Navigator.pushNamed(context, '/gpa'), child: const Text('Manual GPA')),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: () => Navigator.pushNamed(context, '/cgpa'), child: const Text('CGPA Tools')),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: () => Navigator.pushNamed(context, '/simulate'), child: const Text('Simulator')),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: () => Navigator.pushNamed(context, '/history'), child: const Text('History')),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: () => Navigator.pushNamed(context, '/login'), child: const Text('Login / Register')),
            const Spacer(),
            Text('Tip: Check your curriculum for correct credit units.', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

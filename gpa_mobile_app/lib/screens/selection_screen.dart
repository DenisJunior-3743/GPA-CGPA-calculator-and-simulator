import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class SelectionScreen extends StatefulWidget {
  const SelectionScreen({super.key});

  @override
  State<SelectionScreen> createState() => _SelectionScreenState();
}

class _SelectionScreenState extends State<SelectionScreen> {
  bool _gpaExpanded = false;
  bool _cgpaExpanded = false;
  final Map<String, bool> _hovering = {};
  final Map<String, bool> _headerHover = {'gpa': false, 'cgpa': false};
  String? _selectedParent; // 'gpa' or 'cgpa' when a child option is chosen

  Widget _optionTile(String parent, String title, String tooltip, VoidCallback onTap, Color primary) {
    _hovering.putIfAbsent(title, () => false);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering[title] = true),
      onExit: (_) => setState(() => _hovering[title] = false),
      child: Tooltip(
        message: tooltip,
        child: Container(
          decoration: BoxDecoration(
            color: _hovering[title]!
                ? primary.withAlpha((0.14 * 255).round())
                : primary.withAlpha((0.06 * 255).round()),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedParent = parent;
                });
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Opening $title...'), duration: const Duration(milliseconds: 600)));
                // small delay so the user sees feedback before navigation
                Future.delayed(const Duration(milliseconds: 250), onTap);
              },
              child: ListTile(
                title: Text(title),
                trailing: const Icon(Icons.chevron_right),
                subtitle: Text(tooltip, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('GPA / CGPA Calculator and Simulator'),
        actions: [
          if (!auth.isLoggedIn) ...[
            TextButton(onPressed: () => Navigator.pushNamed(context, '/login'), child: const Text('Register / Login', style: TextStyle(color: Colors.white))),
          ] else ...[
            TextButton(onPressed: () => auth.logout(), child: const Text('Logout', style: TextStyle(color: Colors.redAccent))),
          ]
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Text('Choose an area to work on. Tap a section to expand options. Hover or long-press an option to see details.'),
                ),
              ),

              const SizedBox(height: 12),

              // GPA Section
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: Column(
                  children: [
                    // Parent header uses primary green for emphasis and remains styled when collapsed
                    MouseRegion(
                      onEnter: (_) => setState(() => _headerHover['gpa'] = true),
                      onExit: (_) => setState(() => _headerHover['gpa'] = false),
                      child: Container(
                        decoration: BoxDecoration(
                            color: _selectedParent == 'gpa'
                              ? Theme.of(context).colorScheme.primary
                              : (_headerHover['gpa']! ? Theme.of(context).colorScheme.primary.withAlpha((0.9 * 255).round()) : Theme.of(context).colorScheme.primary),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                        ),
                        child: ListTile(
                          title: Text('GPA', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          trailing: Icon(_gpaExpanded ? Icons.expand_less : Icons.expand_more, color: Colors.white),
                          onTap: () => setState(() {
                            _gpaExpanded = !_gpaExpanded;
                            if (_gpaExpanded) _cgpaExpanded = false; // hide CGPA options when GPA selected
                          }),
                        ),
                      ),
                    ),
                    if (_gpaExpanded)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                        child: Column(
                          children: [
                            _optionTile('gpa', 'Quick GPA', 'Compute GPA for a single semester', () => Navigator.pushNamed(context, '/gpa'), Theme.of(context).colorScheme.primary),
                            const SizedBox(height: 8),
                            _optionTile('gpa', 'Predict GPA', 'Compute GPA you need to hit your CGPA target', () => Navigator.pushNamed(context, '/predict_gpa'), Theme.of(context).colorScheme.primary),
                            const SizedBox(height: 8),
                            _optionTile('gpa', 'Simulate grade combinations', 'See grade combinations to hit a GPA target', () => Navigator.pushNamed(context, '/simulate'), Theme.of(context).colorScheme.primary),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // CGPA Section
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: Column(
                  children: [
                    MouseRegion(
                      onEnter: (_) => setState(() => _headerHover['cgpa'] = true),
                      onExit: (_) => setState(() => _headerHover['cgpa'] = false),
                      child: Container(
                        decoration: BoxDecoration(
                            color: _selectedParent == 'cgpa'
                              ? Theme.of(context).colorScheme.primary
                              : (_headerHover['cgpa']! ? Theme.of(context).colorScheme.primary.withAlpha((0.9 * 255).round()) : Theme.of(context).colorScheme.primary),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                        ),
                        child: ListTile(
                          title: Text('CGPA', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          trailing: Icon(_cgpaExpanded ? Icons.expand_less : Icons.expand_more, color: Colors.white),
                          onTap: () => setState(() {
                            _cgpaExpanded = !_cgpaExpanded;
                            if (_cgpaExpanded) _gpaExpanded = false; // hide GPA options when CGPA selected
                          }),
                        ),
                      ),
                    ),
                    if (_cgpaExpanded)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                        child: Column(
                          children: [
                            _optionTile('cgpa', 'Calculate CGPA', 'Compute CGPA for covered semesters (by GPA or by course scores)', () => Navigator.pushNamed(context, '/cgpa'), Theme.of(context).colorScheme.primary),
                            const SizedBox(height: 8),
                            _optionTile('cgpa', 'Predict CGPA', 'Get predicted CGPA given expected semester GPA', () => Navigator.pushNamed(context, '/cgpa_predict'), Theme.of(context).colorScheme.primary),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // Bottom bar icons: Back, Home, Exit
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _bottomIcon(Icons.arrow_back, 'Back', () => Navigator.maybePop(context)),
                  _bottomIcon(Icons.home, 'Home', () => Navigator.pushReplacementNamed(context, '/')),
                  _bottomIcon(Icons.exit_to_app, 'Exit', () => _exitApp()),
                ],
              ),

            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomIcon(IconData icon, String label, VoidCallback onTap) {
    return Column(
      children: [
        IconButton(onPressed: onTap, icon: Icon(icon, size: 28)),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  void _exitApp() {
    // Close the app entirely (pop to device home / terminate the activity on Android)
    SystemNavigator.pop();
  }
}

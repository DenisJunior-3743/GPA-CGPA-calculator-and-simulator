import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  Future<void> _showRegister(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    String username = '';
    String password = '';
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    return showDialog(
      context: context,
      builder: (c) {
        bool obscure = true;
        return StatefulBuilder(builder: (ctx, setState) => AlertDialog(
              title: const Text('Register'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(decoration: const InputDecoration(labelText: 'Username'), onSaved: (v) => username = v ?? ''),
                    TextFormField(
                      decoration: InputDecoration(
                        labelText: 'Password',
                        suffixIcon: IconButton(
                          icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => obscure = !obscure),
                        ),
                      ),
                      obscureText: obscure,
                      onSaved: (v) => password = v ?? '',
                      keyboardType: TextInputType.visiblePassword,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {},
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(c).pop(), child: const Text('Cancel')),
                TextButton(
                    onPressed: () async {
                      formKey.currentState!.save();
                      final dialogNavigator = Navigator.of(c);
                      final ok = await auth.register(username, password);
                      dialogNavigator.pop();
                      if (ok) {
                        messenger.showSnackBar(const SnackBar(content: Text('Registration successful')));
                        navigator.pop();
                      } else {
                        messenger.showSnackBar(const SnackBar(content: Text('Registration failed (username may exist)')));
                      }
                    },
                    child: const Text('Register')),
              ],
            ));
      },
    );
  }

  Future<void> _showLogin(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    String username = '';
    String password = '';
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    return showDialog(
      context: context,
      builder: (c) {
        bool obscure = true;
        return StatefulBuilder(builder: (ctx, setState) => AlertDialog(
              title: const Text('Login'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(decoration: const InputDecoration(labelText: 'Username'), onSaved: (v) => username = v ?? ''),
                    TextFormField(
                      decoration: InputDecoration(
                        labelText: 'Password',
                        suffixIcon: IconButton(
                          icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => obscure = !obscure),
                        ),
                      ),
                      obscureText: obscure,
                      onSaved: (v) => password = v ?? '',
                      keyboardType: TextInputType.visiblePassword,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(c).pop(), child: const Text('Cancel')),
                TextButton(
                    onPressed: () async {
                      formKey.currentState!.save();
                      final dialogNavigator = Navigator.of(c);
                      final ok = await auth.login(username, password);
                      dialogNavigator.pop();
                      if (ok) {
                        messenger.showSnackBar(const SnackBar(content: Text('Login successful')));
                        navigator.pop();
                      } else {
                        messenger.showSnackBar(const SnackBar(content: Text('Login failed (check credentials)')));
                      }
                    },
                    child: const Text('Login')),
              ],
            ));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Login / Register')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Guest mode: All features available. Register to save history.', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: () => _showRegister(context), child: const Text('Register')),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: () => _showLogin(context), child: const Text('Login')),
            const Spacer(),
            if (auth.isLoggedIn) Text('Logged in as ${auth.username}', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/auth_service.dart';

class AppDrawer extends StatelessWidget {
  /// The route of the page that shows this drawer: '/home' or '/fav'.
  final String current;

  const AppDrawer({super.key, required this.current});

  void _goTo(BuildContext context, String route) {
    Navigator.of(context).pop(); // close the drawer
    if (current != route) context.go(route);
    // For Part C, Test 2, temporarily use: context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser ?? '';
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(user),
              subtitle: const Text('Logged in'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Home'),
              selected: current == '/home',
              onTap: () => _goTo(context, '/home'),
            ),
            ListTile(
              leading: const Icon(Icons.favorite),
              title: const Text('Favourites'),
              selected: current == '/fav',
              onTap: () => _goTo(context, '/fav'),
            ),
            const Spacer(),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Log out'),
              onTap: () {
                Navigator.of(context).pop();
                AuthService.instance.logout(); // router redirects to /login
              },
            ),
          ],
        ),
      ),
    );
  }
}

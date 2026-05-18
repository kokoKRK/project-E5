import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/auth_repository.dart';

class AuthGatePage extends ConsumerWidget {
  const AuthGatePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authSessionProvider);
    return authState.when(
      data: (state) {
        if (state.session != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            context.go('/');
          });
        } else {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            context.go('/sign-in');
          });
        }
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      },
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) =>
          Scaffold(body: Center(child: Text('Auth error: $error'))),
    );
  }
}

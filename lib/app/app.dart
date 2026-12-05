import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth/auth_bloc.dart';
import '../blocs/feedback_form/feedback_form_bloc.dart';
import '../core/locator.dart';
import '../ui/screens/login_screen.dart';
import '../ui/screens/user_details_screen.dart';
import 'theme.dart';

class FeedbacklyApp extends StatelessWidget {
  const FeedbacklyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => AuthBloc(
            auth: locator(),
            ownerStore: locator(),
            database: locator(),
          )..add(const AuthStarted()),
        ),
        BlocProvider(
          create: (_) => FeedbackFormBloc(
            repository: locator(),
            picker: locator(),
            deviceInfo: locator(),
          ),
        ),
      ],
      child: const _AppView(),
    );
  }
}

class _AppView extends StatefulWidget {
  const _AppView();

  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Feedbackly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      navigatorKey: _navigator,
      home: BlocConsumer<AuthBloc, AuthState>(
        listenWhen: (previous, current) =>
            (previous is Authenticated) != (current is Authenticated),
        listener: (context, state) {
          // Drop any pushed screen or sheet when the session changes.
          _navigator.currentState?.popUntil((route) => route.isFirst);
          context.read<FeedbackFormBloc>().add(const DraftStarted());
        },
        builder: (context, state) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          child: switch (state) {
            AuthChecking() => const Scaffold(
              backgroundColor: Brand.night,
              body: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
            Unauthenticated() => const LoginScreen(),
            Authenticated(:final owner) => UserDetailsScreen(owner: owner),
          },
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart' hide AppLogger;
import '../../../services/auth_service.dart';
import '../../../utils/logger.dart';
import '../../home/views/home_screen.dart';
import 'pin_auth_screen.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuthRequired();
  }

  Future<void> _checkAuthRequired() async {
    final authService = ref.read(authServiceProvider);
    try {
      final hasPin = await authService.hasPinCode();

      if (!mounted) return;
      if (hasPin) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const PinAuthScreen()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to check PIN status',
        e,
        stackTrace,
        'AUTH_SCREEN',
      );
      if (mounted) {
        context.go('/error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return const SafeAreaScaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

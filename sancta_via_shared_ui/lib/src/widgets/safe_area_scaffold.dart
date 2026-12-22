import 'package:material_ui/material_ui.dart';

/// A [Scaffold] whose body is always clear of the system intrusions.
///
/// [Scaffold] already removes from the body's [MediaQuery] whatever an
/// [appBar] or a [bottomNavigationBar] consumes, so the [SafeArea] below adds
/// only the edges nothing else covers. That is why no `top`/`bottom` flags are
/// needed here, and why a body that sets its own scroll `padding` is still
/// inset correctly: the padding replaces the scroll view's inset, and this
/// [SafeArea] restores it.
///
/// Set [safeArea] to false only for a screen whose background must paint under
/// the status bar, such as a full-screen gradient.
class SafeAreaScaffold extends StatelessWidget {
  const SafeAreaScaffold({
    super.key,
    this.appBar,
    this.body,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.backgroundColor,
    this.safeArea = true,
  });

  /// The app bar, passed straight through to [Scaffold].
  final PreferredSizeWidget? appBar;

  /// The primary content, wrapped in a [SafeArea] unless [safeArea] is false.
  final Widget? body;

  /// The bottom navigation bar, passed straight through to [Scaffold].
  final Widget? bottomNavigationBar;

  /// The floating action button, passed straight through to [Scaffold].
  final Widget? floatingActionButton;

  /// The scaffold background colour, passed straight through to [Scaffold].
  final Color? backgroundColor;

  /// Whether [body] avoids the system intrusions. Defaults to true.
  final bool safeArea;

  @override
  Widget build(BuildContext context) {
    final Widget? child = body;

    return Scaffold(
      appBar: appBar,
      body: safeArea && child != null ? SafeArea(child: child) : body,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      backgroundColor: backgroundColor,
    );
  }
}

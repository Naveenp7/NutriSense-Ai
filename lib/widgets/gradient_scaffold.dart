import 'package:flutter/material.dart';

class GradientScaffold extends StatelessWidget {
  final Widget body;
  final Color? primaryColor;
  final bool useSafeArea;
  final Widget? floatingActionButton;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final double gradientHeight;

  const GradientScaffold({
    super.key,
    required this.body,
    this.primaryColor,
    this.useSafeArea = true,
    this.floatingActionButton,
    this.appBar,
    this.bottomNavigationBar,
    this.gradientHeight = 0.4,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topColor = primaryColor ?? theme.primaryColor;
    
    Widget content = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            topColor.withOpacity(0.12),
            theme.scaffoldBackgroundColor,
          ],
          stops: [0.0, gradientHeight],
        ),
      ),
      child: useSafeArea ? SafeArea(child: body) : body,
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: appBar,
      body: content,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}

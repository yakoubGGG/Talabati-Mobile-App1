import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class LottieLoadingOverlay extends StatelessWidget {
  final bool isLoading;
  final Widget child;

  const LottieLoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Container(
            color: Colors.black.withValues(alpha: 0.5),
            child: Center(
              child: Lottie.network(
                'https://assets9.lottiefiles.com/packages/lf20_t1qwtgzo.json', // Pizza/Food loading animation URL placeholder
                width: 150,
                height: 150,
              ),
            ),
          ),
      ],
    );
  }
}

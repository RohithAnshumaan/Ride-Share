import 'package:flutter/material.dart';
import 'package:ride_share/common/utils/responsive_utils.dart';

class AuthCard extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final double? maxWidth;

  const AuthCard({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.all(24.0),
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardMaxWidth = maxWidth ?? ResponsiveUtils.getCardMaxWidth(context);
    final responsivePadding = screenWidth < 400
        ? const EdgeInsets.all(16.0)
        : padding;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: cardMaxWidth),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          color: Colors.white,
          margin: EdgeInsets.symmetric(horizontal: screenWidth < 400 ? 8 : 0),
          child: Padding(
            padding: responsivePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

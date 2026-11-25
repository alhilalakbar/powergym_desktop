import 'package:flutter/material.dart';

class AutoSizingTitle extends StatelessWidget {
  const AutoSizingTitle({required this.text, super.key, this.minFontSize = 18});

  final String text;
  final double minFontSize;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final baseStyle = Theme.of(context).textTheme.titleLarge!;
      final baseFontSize = baseStyle.fontSize ?? 22;
      var fontSize = baseFontSize;

      while (fontSize > minFontSize &&
          !_fits(context, text, baseStyle, fontSize, constraints.maxWidth)) {
        fontSize -= .5;
      }

      final fits = _fits(
        context,
        text,
        baseStyle,
        fontSize,
        constraints.maxWidth,
      );
      return Text(
        text,
        maxLines: 1,
        overflow: fits ? TextOverflow.clip : TextOverflow.ellipsis,
        style: baseStyle.copyWith(fontSize: fontSize),
      );
    },
  );

  bool _fits(
    BuildContext context,
    String value,
    TextStyle style,
    double fontSize,
    double maxWidth,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: style.copyWith(fontSize: fontSize),
      ),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: double.infinity);
    return painter.width <= maxWidth;
  }
}

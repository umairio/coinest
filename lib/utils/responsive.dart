import 'package:flutter/material.dart';

class Responsive {
  static double width(BuildContext context) =>
      MediaQuery.of(context).size.width;
  static double height(BuildContext context) =>
      MediaQuery.of(context).size.height;

  // Padding and margin
  static double padding(BuildContext context) => width(context) * 0.04;
  static double margin(BuildContext context) => width(context) * 0.02;

  // Font sizes
  static double h1(BuildContext context) => width(context) * 0.08;
  static double h2(BuildContext context) => width(context) * 0.06;
  static double h3(BuildContext context) => width(context) * 0.04;
  static double body(BuildContext context) => width(context) * 0.035;
  static double small(BuildContext context) => width(context) * 0.03;

  // Component sizes
  static double buttonHeight(BuildContext context) => height(context) * 0.06;
  static double iconSize(BuildContext context) => width(context) * 0.06;
  static double cardRadius(BuildContext context) => width(context) * 0.02;

  // Chart sizes
  static double chartHeight(BuildContext context) => height(context) * 0.3;
  static double chartWidth(BuildContext context) => width(context) * 0.9;

  // Spacing
  static double spacing(BuildContext context) => height(context) * 0.02;
  static double spacing2(BuildContext context) => height(context) * 0.04;
  static double smallSpacing(BuildContext context) => height(context) * 0.01;

  // Check if device is in landscape mode
  static bool isLandscape(BuildContext context) =>
      MediaQuery.of(context).orientation == Orientation.landscape;

  // Check if device is a tablet
  static bool isTablet(BuildContext context) => width(context) > 600;

  // Get appropriate chart dimensions based on device
  static double getChartDimensions(BuildContext context) {
    if (isLandscape(context)) {
      return height(context) * 0.8;
    }
    return isTablet(context) ? height(context) * 0.4 : height(context) * 0.3;
  }
}

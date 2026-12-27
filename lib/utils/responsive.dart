import 'package:flutter/material.dart';

/// The app's sizes. They are the same on every phone, so the layout does not
/// swell on a wide screen; text still follows the phone's font size setting.
class Responsive {
  /// Widest the page content grows on tablets and desktop.
  static const maxContentWidth = 560.0;

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;
  static double height(BuildContext context) =>
      MediaQuery.sizeOf(context).height;

  // Padding and margin
  static double padding(BuildContext context) => 18;
  static double margin(BuildContext context) => 8;

  // Font sizes
  static double h1(BuildContext context) => 32;
  static double h2(BuildContext context) => 20;
  static double h3(BuildContext context) => 16;
  static double body(BuildContext context) => 13;
  static double small(BuildContext context) => 11;

  // Component sizes
  static double buttonHeight(BuildContext context) => 48;
  static double iconSize(BuildContext context) => 22;
  static double cardRadius(BuildContext context) => 26;

  // Spacing
  static double spacing(BuildContext context) => 12;
  static double spacing2(BuildContext context) => 24;
  static double smallSpacing(BuildContext context) => 8;
}

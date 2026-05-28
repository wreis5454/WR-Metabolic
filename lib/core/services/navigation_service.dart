import 'package:flutter/material.dart';

import '../../pages/home_page.dart';

class NavigationService {
  static void openPage(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  static void replaceWith(BuildContext context, Widget page) {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => page));
  }

  static void replaceAllWith(BuildContext context, Widget page) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => page),
      (route) => false,
    );
  }

  static void openHomePage(BuildContext context) =>
      openPage(context, const HomePage());
}

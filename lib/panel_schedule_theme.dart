import 'package:flutter/material.dart';

// These routes sit above the dwelling page's local Theme in the Navigator.
// Give them their own dark surface even when the app/device uses light mode.
ThemeData panelScheduleTheme(BuildContext context) => ThemeData.dark().copyWith(
    scaffoldBackgroundColor: Colors.black,
    textTheme: ThemeData.dark()
        .textTheme
        .apply(fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily),
    appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF242426), foregroundColor: Colors.white),
    colorScheme: const ColorScheme.dark(
        primary: Color(0xFFE53935), secondary: Color(0xFFC0C0C0)));

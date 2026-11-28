import 'package:flutter/material.dart';

/// Early visual cues; the capacity violation is calculated separately.
Color boxFillStatusColor(double percent) => percent >= 90
    ? const Color(0xFFE53935)
    : percent >= 70 ? Colors.yellow : Colors.green;

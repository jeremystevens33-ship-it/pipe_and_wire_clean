import 'package:flutter/material.dart';

class DwellingResultCard extends StatelessWidget {
  const DwellingResultCard(
      {super.key,
      required this.title,
      required this.value,
      this.subtitle,
      this.large = false,
      this.color = Colors.white});
  final String title, value;
  final String? subtitle;
  final bool large;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
      constraints: BoxConstraints(minHeight: large ? 180 : 120),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF8A8A8A), width: 1.4),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1A1A1A),
                Color(0xFF101010),
                Color(0xFF151515)
              ])),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment:
              large ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            Text(title,
                textAlign: large ? TextAlign.center : TextAlign.start,
                style: const TextStyle(
                    color: Color(0xFFBDBDBD),
                    fontSize: 15,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            SizedBox(
                width: double.infinity,
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: large ? Alignment.center : Alignment.centerLeft,
                    child: Text(value,
                        maxLines: 1,
                        style: TextStyle(
                            color: color,
                            fontSize: large ? 46 : 28,
                            fontWeight: FontWeight.w900,
                            height: 1.1)))),
            if (subtitle != null) ...[
              const SizedBox(height: 10),
              Text(subtitle!,
                  textAlign: large ? TextAlign.center : TextAlign.start,
                  style: const TextStyle(
                      color: Color(0xFFB2B2B2), fontSize: 13, height: 1.35))
            ],
          ]));
}

class DwellingResultGrid extends StatelessWidget {
  const DwellingResultGrid({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final single = box.maxWidth < 330 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.4;
        return Column(children: [
          for (var i = 0; i < children.length; i += single ? 1 : 2)
            Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: single
                    ? children[i]
                    : IntrinsicHeight(
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                            Expanded(child: children[i]),
                            const SizedBox(width: 12),
                            Expanded(
                                child: i + 1 < children.length
                                    ? children[i + 1]
                                    : const SizedBox())
                          ]))),
        ]);
      });
}

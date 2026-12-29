import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  final _policy = rootBundle.loadString('website/site/privacy.txt');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff101012),
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        foregroundColor: Colors.white,
        backgroundColor: const Color(0xff222226),
      ),
      body: SafeArea(
        child: FutureBuilder<String>(
          future: _policy,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text('Could not load the privacy policy.',
                    style: TextStyle(color: Colors.white)),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            // The website uses the same file. A blank line separates blocks
            // and a heading occupies its own line above the paragraph.
            final blocks = snapshot.data!.trim().split(RegExp(r'\r?\n\r?\n'));
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 660),
                  child: SelectionArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (index, block) in blocks.indexed) ...[
                          _PolicyBlock(block, isTitle: index == 0),
                          const SizedBox(height: 18),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PolicyBlock extends StatelessWidget {
  const _PolicyBlock(this.block, {required this.isTitle});

  final String block;
  final bool isTitle;

  @override
  Widget build(BuildContext context) {
    final lines = block.split(RegExp(r'\r?\n'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isTitle || lines.length > 1)
          Semantics(
            header: true,
            child: Text(lines.first,
                style: TextStyle(
                    fontSize: isTitle ? 24 : 19,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
          ),
        if (lines.length > 1) const SizedBox(height: 6),
        if (!isTitle)
          Text(lines.length > 1 ? lines.skip(1).join(' ') : block,
              style: const TextStyle(
                  color: Color(0xffe0e0e4), fontSize: 16, height: 1.45)),
      ],
    );
  }
}

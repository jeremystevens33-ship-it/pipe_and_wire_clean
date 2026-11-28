import 'package:flutter/material.dart';
import 'swirling_help_button.dart';

class LoadInfoButton extends StatelessWidget {
  const LoadInfoButton({super.key});
  @override
  Widget build(BuildContext context) => SwirlingHelpButton(
      tooltip: 'About this calculator',
      child: const Icon(Icons.info_outline, color: Colors.white),
      onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
                  backgroundColor: const Color(0xFF2D2D31),
                  contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                  title: const Text('Dwelling Load • 2023 NEC'),
                  content: const SingleChildScrollView(
                      child: Text(
                          'Enter the home and equipment ratings, then review the worksheet and results.\n\n'
                          'Heating and cooling are compared as separate operating modes. A heat pump and its backup heat still count together when they can run together.\n\n'
                          'Enter motor/compressor current with the equipment. The app selects the largest entered motor and adds its allowance once.\n\n'
                          'The calculated load determines the proposed main breaker and hot-wire size. The app sizes the neutral from equipment connections and the planned circuit layout. Missing connection details keep the neutral full size.\n\n'
                          'The panel is a connected-load planning layout, separate from service demand. Missing equipment details must be completed before its totals are complete.\n\n'
                          'Tap NEC for code references. Use Show tips at the bottom for help with the current step.',
                          style: TextStyle(
                              fontSize: 18, height: 1.5, color: Colors.white))),
                  actions: [
                    OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('DONE'))
                  ])));
}

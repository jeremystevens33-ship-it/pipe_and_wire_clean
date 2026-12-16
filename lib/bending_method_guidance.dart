import 'bending_data.dart' show BendingMethod;

const notchBendingGuidance =
    'The app automatically converts each center-of-bend measurement to a mark '
    'you can line up with the 45° notch or teardrop on your hand bender. '
    'Bend to the angle shown in the results.';

const hookBendingGuidance =
    'The app automatically converts each center-of-bend measurement to a mark '
    'you can line up with the front edge of the hook on your machine bender. '
    'Bend to the angle shown in the results.';

const centerlineBendingGuidance =
    'Line up each conduit mark with the center-of-bend mark for that angle on '
    'your bender shoe. Use the factory mark or one you’ve marked yourself for '
    'that angle.';

String bendingMethodTip(BendingMethod method) => switch (method) {
      BendingMethod.notch => 'USE NOTCH\n$notchBendingGuidance',
      BendingMethod.hook => 'USE HOOK\n$hookBendingGuidance',
      BendingMethod.centerline => 'USE CENTERLINE\n$centerlineBendingGuidance',
    };

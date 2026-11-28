import 'collapsible_tips_bar.dart';

/// Compatibility name for existing screens; all rendering lives in the shared bar.
class JobBoardInfoBar extends CollapsibleTipsBar {
  const JobBoardInfoBar(
      {super.key,
      required String text,
      super.large,
      super.horizontalMargin,
      super.borderColor})
      : super(text: text);
}

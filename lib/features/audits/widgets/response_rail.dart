import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';

Color responseRailColor(String? response) {
  switch (response) {
    case 'comply':
      return AimsColors.comply;
    case 'non_comply':
      return AimsColors.nonComply;
    case 'not_applicable':
      return AimsColors.notApplicable;
    default:
      return AimsColors.border;
  }
}

class ResponseRail extends StatelessWidget {
  const ResponseRail({super.key, required this.response, this.pending = false});

  final String? response;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      color: pending ? AimsColors.pending : responseRailColor(response),
    );
  }
}

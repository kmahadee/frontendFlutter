import 'package:flutter/material.dart';
import 'package:vantedge/features/cards/data/models/card_enums.dart';

class CardStatusBadge extends StatelessWidget {
  final CardStatus? status;
  final double fontSize;
  final EdgeInsets padding;

  const CardStatusBadge({
    super.key,
    required this.status,
    this.fontSize = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Color backgroundColor;
    Color textColor;
    String label;

    switch (status) {
      case CardStatus.active:
        backgroundColor = Colors.green.shade600;
        textColor = Colors.white;
        label = 'ACTIVE';
        break;
      case CardStatus.blocked:
        backgroundColor = Colors.red.shade700;
        textColor = Colors.white;
        label = 'BLOCKED';
        break;
      case CardStatus.inactive:
        backgroundColor = Colors.orange.shade600;
        textColor = Colors.white;
        label = 'INACTIVE';
        break;
      case CardStatus.expired:
        backgroundColor = Colors.grey.shade600;
        textColor = Colors.white;
        label = 'EXPIRED';
        break;
      case CardStatus.cancelled:
        backgroundColor = Colors.grey.shade800;
        textColor = Colors.white;
        label = 'CANCELLED';
        break;
      default:
        backgroundColor = colorScheme.primaryContainer;
        textColor = colorScheme.onPrimaryContainer;
        label = 'UNKNOWN';
    }

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: backgroundColor.withOpacity(0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: textColor,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}


// import 'package:flutter/material.dart';
// import 'package:vantedge/features/cards/data/models/card_enums.dart';

// class CardStatusBadge extends StatelessWidget {
//   final CardStatus? status;
//   final double fontSize;
//   final EdgeInsets padding;

//   const CardStatusBadge({
//     super.key,
//     required this.status,
//     this.fontSize = 12,
//     this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//   });

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;

//     Color backgroundColor;
//     Color textColor;
//     String label;

//     switch (status) {
//       case CardStatus.active:
//         backgroundColor = Colors.green.shade600;
//         textColor = Colors.white;
//         label = 'ACTIVE';
//         break;
//       case CardStatus.blocked:
//         backgroundColor = Colors.red.shade700;
//         textColor = Colors.white;
//         label = 'BLOCKED';
//         break;
//       case CardStatus.inactive:
//         backgroundColor = Colors.orange.shade600;
//         textColor = Colors.white;
//         label = 'INACTIVE';
//         break;
//       case CardStatus.expired:
//         backgroundColor = Colors.grey.shade600;
//         textColor = Colors.white;
//         label = 'EXPIRED';
//         break;
//       case CardStatus.cancelled:
//         backgroundColor = Colors.grey.shade800;
//         textColor = Colors.white;
//         label = 'CANCELLED';
//         break;
//       default:
//         backgroundColor = colorScheme.primaryContainer;
//         textColor = colorScheme.onPrimaryContainer;
//         label = 'UNKNOWN';
//     }

//     return Container(
//       padding: padding,
//       decoration: BoxDecoration(
//         color: backgroundColor,
//         borderRadius: BorderRadius.circular(20),
//         boxShadow: [
//           BoxShadow(
//             color: backgroundColor.withOpacity(0.3),
//             blurRadius: 4,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Text(
//         label,
//         style: theme.textTheme.labelSmall?.copyWith(
//           color: textColor,
//           fontSize: fontSize,
//           fontWeight: FontWeight.bold,
//           letterSpacing: 0.5,
//         ),
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:vantedge/core/theme/app_text_styles.dart';
import 'package:vantedge/features/cards/data/models/card_enums.dart';
import 'package:vantedge/features/cards/data/models/card_list_item.dart';
import 'package:vantedge/features/cards/presentation/widgets/card_status_badge.dart';

class CardWidget extends StatelessWidget {
  final CardListItem card;
  final VoidCallback? onTap;
  final double width;
  final double height;

  const CardWidget({
    super.key,
    required this.card,
    this.onTap,
    this.width = double.infinity,
    this.height = 200,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gradient = _getCardGradient(card.cardType);
    final isBlocked = card.isBlocked;
    final isExpired = card.isExpired;
    final showOverlay = isBlocked || isExpired || !card.isActive;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: gradient,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _buildCardTypeChip(context),
                      const Spacer(),
                      _buildCardNetworkLogo(),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    card.maskedDisplay,
                    style: AppTextStyles.accountNumber.copyWith(
                      color: Colors.white,
                      fontSize: 18,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CARDHOLDER',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              card.cardHolderName?.toUpperCase() ?? '----',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'EXPIRES',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatExpiryDate(card.expiryDate),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: CardStatusBadge(status: card.status),
                  ),
                ],
              ),
            ),
            if (showOverlay)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Colors.black.withOpacity(0.4),
                  ),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isBlocked ? Icons.lock_outline : Icons.warning_amber,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isBlocked
                                ? 'BLOCKED'
                                : isExpired
                                    ? 'EXPIRED'
                                    : 'INACTIVE',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardTypeChip(BuildContext context) {
    final theme = Theme.of(context);
    String typeText = '';

    switch (card.cardType) {
      case CardType.creditCard:
        typeText = 'Credit';
        break;
      case CardType.debitCard:
        typeText = 'Debit';
        break;
      case CardType.prepaidCard:
        typeText = 'Prepaid';
        break;
      default:
        typeText = 'Card';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        typeText,
        style: theme.textTheme.labelSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildCardNetworkLogo() {
    return Container(
      width: 40,
      height: 24,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.3),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: Text(
          'VISA',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  String _formatExpiryDate(DateTime? date) {
    if (date == null) return '--/--';
    return '${date.month.toString().padLeft(2, '0')}/${date.year.toString().substring(2)}';
  }

  LinearGradient _getCardGradient(CardType? cardType) {
    switch (cardType) {
      case CardType.creditCard:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF7B1FA2),
            Color(0xFF9C27B0),
            Color(0xFFBA68C8),
          ],
        );
      case CardType.prepaidCard:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF00796B),
            Color(0xFF00897B),
            Color(0xFF009688),
          ],
        );
      case CardType.debitCard:
      default:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1A237E),
            Color(0xFF283593),
            Color(0xFF303F9F),
          ],
        );
    }
  }
}

// import 'package:flutter/material.dart';
// import 'package:vantedge/core/theme/app_colors.dart';
// import 'package:vantedge/core/theme/app_text_styles.dart';
// import 'package:vantedge/features/cards/data/models/card_enums.dart';
// import 'package:vantedge/features/cards/data/models/card_list_item.dart';
// import 'package:vantedge/features/cards/presentation/widgets/card_status_badge.dart';

// class CardWidget extends StatelessWidget {
//   final CardListItem card;
//   final VoidCallback? onTap;
//   final double width;
//   final double height;

//   const CardWidget({
//     super.key,
//     required this.card,
//     this.onTap,
//     this.width = double.infinity,
//     this.height = 200,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final gradient = _getCardGradient(card.cardType);
//     final isBlocked = card.isBlocked;
//     final isExpired = card.isExpired;
//     final showOverlay = isBlocked || isExpired || !card.isActive;

//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         width: width,
//         height: height,
//         decoration: BoxDecoration(
//           borderRadius: BorderRadius.circular(20),
//           gradient: gradient,
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(0.2),
//               blurRadius: 10,
//               offset: const Offset(0, 4),
//             ),
//           ],
//         ),
//         child: Stack(
//           children: [
//             // Card content
//             Padding(
//               padding: const EdgeInsets.all(20),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Top row: Card type and network logo
//                   Row(
//                     children: [
//                       _buildCardTypeChip(context),
//                       const Spacer(),
//                       _buildCardNetworkLogo(),
//                     ],
//                   ),
//                   const Spacer(),
//                   // Masked card number
//                   Text(
//                     card.maskedDisplay,
//                     style: AppTextStyles.accountNumber.copyWith(
//                       color: Colors.white,
//                       fontSize: 18,
//                       letterSpacing: 2,
//                     ),
//                   ),
//                   const SizedBox(height: 12),
//                   // Cardholder name and expiry
//                   Row(
//                     children: [
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               'CARDHOLDER',
//                               style: theme.textTheme.labelSmall?.copyWith(
//                                 color: Colors.white.withOpacity(0.7),
//                                 fontSize: 10,
//                               ),
//                             ),
//                             const SizedBox(height: 4),
//                             Text(
//                               card.cardHolderName?.toUpperCase() ?? '----',
//                               style: theme.textTheme.bodyMedium?.copyWith(
//                                 color: Colors.white,
//                                 fontWeight: FontWeight.w500,
//                               ),
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis,
//                             ),
//                           ],
//                         ),
//                       ),
//                       const SizedBox(width: 16),
//                       Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             'EXPIRES',
//                             style: theme.textTheme.labelSmall?.copyWith(
//                               color: Colors.white.withOpacity(0.7),
//                               fontSize: 10,
//                             ),
//                           ),
//                           const SizedBox(height: 4),
//                           Text(
//                             _formatExpiryDate(card.expiryDate),
//                             style: theme.textTheme.bodyMedium?.copyWith(
//                               color: Colors.white,
//                               fontWeight: FontWeight.w500,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 12),
//                   // Status badge
//                   Align(
//                     alignment: Alignment.centerRight,
//                     child: CardStatusBadge(status: card.status),
//                   ),
//                 ],
//               ),
//             ),
//             // Overlay for blocked/expired/inactive cards
//             if (showOverlay)
//               Positioned.fill(
//                 child: Container(
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(20),
//                     color: Colors.black.withOpacity(0.4),
//                   ),
//                   child: Center(
//                     child: Container(
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 16,
//                         vertical: 8,
//                       ),
//                       decoration: BoxDecoration(
//                         color: Colors.black.withOpacity(0.7),
//                         borderRadius: BorderRadius.circular(30),
//                       ),
//                       child: Row(
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           Icon(
//                             isBlocked ? Icons.lock_outline : Icons.warning_amber,
//                             color: Colors.white,
//                             size: 18,
//                           ),
//                           const SizedBox(width: 8),
//                           Text(
//                             isBlocked
//                                 ? 'BLOCKED'
//                                 : isExpired
//                                     ? 'EXPIRED'
//                                     : 'INACTIVE',
//                             style: theme.textTheme.labelSmall?.copyWith(
//                               color: Colors.white,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildCardTypeChip(BuildContext context) {
//     final theme = Theme.of(context);
//     String typeText = '';

//     switch (card.cardType) {
//       case CardType.creditCard:
//         typeText = 'Credit';
//         break;
//       case CardType.debitCard:
//         typeText = 'Debit';
//         break;
//       case CardType.prepaidCard:
//         typeText = 'Prepaid';
//         break;
//       default:
//         typeText = 'Card';
//     }

//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//       decoration: BoxDecoration(
//         color: Colors.white.withOpacity(0.2),
//         borderRadius: BorderRadius.circular(20),
//       ),
//       child: Text(
//         typeText,
//         style: theme.textTheme.labelSmall?.copyWith(
//           color: Colors.white,
//           fontWeight: FontWeight.w600,
//         ),
//       ),
//     );
//   }

//   Widget _buildCardNetworkLogo() {
//     // Placeholder for card network logo
//     // In a real app, you'd detect from card number or have a field
//     return Container(
//       width: 40,
//       height: 24,
//       decoration: BoxDecoration(
//         color: Colors.white.withOpacity(0.3),
//         borderRadius: BorderRadius.circular(4),
//       ),
//       child: Center(
//         child: Text(
//           'VISA',
//           style: const TextStyle(
//             color: Colors.white,
//             fontSize: 12,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//       ),
//     );
//   }

//   String _formatExpiryDate(DateTime? date) {
//     if (date == null) return '--/--';
//     return '${date.month.toString().padLeft(2, '0')}/${date.year.toString().substring(2)}';
//   }

//   LinearGradient _getCardGradient(CardType? cardType) {
//     switch (cardType) {
//       case CardType.creditCard:
//         return const LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [
//             Color(0xFF7B1FA2), // Deep Purple
//             Color(0xFF9C27B0), // Purple
//             Color(0xFFBA68C8), // Light Purple
//           ],
//         );
//       case CardType.prepaidCard:
//         return const LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [
//             Color(0xFF00796B), // Teal 800
//             Color(0xFF00897B), // Teal 700
//             Color(0xFF009688), // Teal 500
//           ],
//         );
//       case CardType.debitCard:
//       default:
//         return const LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [
//             Color(0xFF1A237E), // Indigo 900
//             Color(0xFF283593), // Indigo 800
//             Color(0xFF303F9F), // Indigo 700
//           ],
//         );
//     }
//   }
// }
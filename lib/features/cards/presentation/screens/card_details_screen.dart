import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vantedge/core/theme/app_text_styles.dart';
import 'package:vantedge/core/widgets/error_state.dart'; // ✅ CORRECT IMPORT
import 'package:vantedge/core/widgets/loading_indicator.dart';
// import 'package:vantedge/core/widgets/custom_button.dart';
import 'package:vantedge/features/auth/domain/entities/user_role.dart';
import 'package:vantedge/features/auth/presentation/providers/auth_provider.dart';
import 'package:vantedge/features/cards/data/models/card_enums.dart';
import 'package:vantedge/features/cards/data/models/card_model.dart';
import 'package:vantedge/features/cards/presentation/providers/card_provider.dart';
import 'package:vantedge/features/cards/presentation/widgets/card_status_badge.dart';
import 'package:vantedge/features/cards/presentation/widgets/card_flip_animation.dart';
import 'package:vantedge/shared/widgets/custom_button.dart';

// Extension for CardType display name
extension CardTypeExtension on CardType {
  String get displayName {
    switch (this) {
      case CardType.debitCard:
        return 'Debit Card';
      case CardType.creditCard:
        return 'Credit Card';
      case CardType.prepaidCard:
        return 'Prepaid Card';
    }
  }
}

class CardDetailsScreen extends StatefulWidget {
  final int cardId;

  const CardDetailsScreen({
    super.key,
    required this.cardId,
  });

  @override
  State<CardDetailsScreen> createState() => _CardDetailsScreenState();
}

class _CardDetailsScreenState extends State<CardDetailsScreen> {
  bool _isFlipped = false;
  bool _isCvvVisible = false;
  bool _isBlocking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CardProvider>().clearSelectedCard();
      context.read<CardProvider>().fetchCardById(widget.cardId);
    });
  }

  Future<void> _refreshCard() async {
    await context.read<CardProvider>().fetchCardById(widget.cardId);
  }

  Future<void> _handleBlockCard() async {
    final reasonController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block Card'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Are you sure you want to block this card? '
              'You will not be able to use it until it is unblocked.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason for blocking',
                hintText: 'e.g., Lost, Stolen, Suspicious activity',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (reasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please provide a reason'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }
              Navigator.pop(context, true);
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Block'),
          ),
        ],
      ),
    );

    if (result == true && mounted) {
      setState(() => _isBlocking = true);
      await context.read<CardProvider>().blockCard(
            widget.cardId,
            reasonController.text.trim(),
          );
      setState(() => _isBlocking = false);
      
      if (mounted && context.read<CardProvider>().errorMessage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Card blocked successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _handleUnblockCard() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unblock Card'),
        content: const Text(
          'Are you sure you want to unblock this card? '
          'It will become active again and can be used for transactions.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Unblock'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await context.read<CardProvider>().unblockCard(widget.cardId);
      
      if (mounted && context.read<CardProvider>().errorMessage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Card unblocked successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _handleActivateCard() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Activate Card'),
        content: const Text(
          'Are you sure you want to activate this card? '
          'It will become ready for use.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Activate'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await context.read<CardProvider>().activateCard(widget.cardId);
      
      if (mounted && context.read<CardProvider>().errorMessage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Card activated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  void _navigateToPinManagement() {
    Navigator.pushNamed(
      context,
      '/cards/pin',
      arguments: widget.cardId,
    );
  }

  void _navigateToCardControls() {
    Navigator.pushNamed(
      context,
      '/cards/controls',
      arguments: widget.cardId,
    );
  }

  bool _isStaffRole(UserRole? role) {
    return role == UserRole.admin ||
        role == UserRole.superAdmin ||
        role == UserRole.branchManager ||
        role == UserRole.cardOfficer;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userRole = authProvider.user?.role;
    final isStaff = _isStaffRole(userRole);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Card Details'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshCard,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Consumer<CardProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.selectedCard == null) {
            return const Center(
              child: LoadingIndicator(message: 'Loading card details...'),
            );
          }

          // ✅ FIXED: ErrorState is now properly imported
          if (provider.hasError && provider.selectedCard == null) {
            return Center(
              child: ErrorState(
                message: provider.errorMessage ?? 'Failed to load card details',
                onRetry: _refreshCard,
              ),
            );
          }

          final card = provider.selectedCard;
          if (card == null) {
            return const Center(
              child: Text('Card not found'),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshCard,
            color: colorScheme.primary,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: SizedBox(
                      width: double.infinity,
                      height: 220,
                      child: CardFlipAnimation(
                        isFlipped: _isFlipped,
                        onTap: () => setState(() => _isFlipped = !_isFlipped),
                        front: _buildCardFront(card, theme),
                        back: _buildCardBack(card, theme),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_isFlipped)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'CVV: ${_isCvvVisible ? card.cvvPlaceholder : '***'}',
                              style: AppTextStyles.accountNumber.copyWith(
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: Icon(
                                _isCvvVisible
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 20,
                              ),
                              onPressed: () {
                                // TODO: Add biometric authentication before revealing CVV
                                setState(() {
                                  _isCvvVisible = !_isCvvVisible;
                                });
                              },
                              tooltip: _isCvvVisible ? 'Hide CVV' : 'Show CVV',
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Card Type',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    // ✅ FIXED: Using extension method for displayName
                                    Text(
                                      card.cardType?.displayName ?? 'Unknown',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ],
                                ),
                              ),
                              CardStatusBadge(status: card.status),
                            ],
                          ),
                          const Divider(height: 24),
                          _buildInfoRow(
                            context,
                            'Issue Date',
                            card.issueDate != null
                                ? _formatDate(card.issueDate!)
                                : 'N/A',
                          ),
                          const SizedBox(height: 12),
                          _buildInfoRow(
                            context,
                            'Linked Account',
                            card.accountNumber ?? 'N/A',
                          ),
                          const SizedBox(height: 12),
                          if (card.customerName != null)
                            _buildInfoRow(
                              context,
                              'Cardholder',
                              card.customerName!,
                            ),
                          if (card.isCredit && card.creditLimit != null) ...[
                            const Divider(height: 24),
                            Text(
                              'Credit Details',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildCreditInfoRow(
                              context,
                              'Credit Limit',
                              card.creditLimit!,
                            ),
                            const SizedBox(height: 8),
                            _buildCreditInfoRow(
                              context,
                              'Available',
                              card.availableLimit ?? 0,
                            ),
                            const SizedBox(height: 8),
                            _buildCreditInfoRow(
                              context,
                              'Outstanding',
                              card.outstandingBalance ?? 0,
                              isNegative: true,
                            ),
                            const SizedBox(height: 12),
                            if (card.creditLimit! > 0)
                              _buildUsageBar(
                                context,
                                used: (card.outstandingBalance ?? 0) / card.creditLimit!,
                              ),
                          ],
                          const Divider(height: 24),
                          Text(
                            'Card Features',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildFeatureToggle(
                            context,
                            'International Usage',
                            card.isInternational ?? false,
                          ),
                          const SizedBox(height: 8),
                          _buildFeatureToggle(
                            context,
                            'Online Purchases',
                            card.isOnlinePurchaseEnabled ?? false,
                          ),
                          const SizedBox(height: 8),
                          _buildFeatureToggle(
                            context,
                            'Contactless Payments',
                            card.isContactless ?? false,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildActionButtons(
                    context,
                    card,
                    isStaff,
                    provider.isLoading || _isBlocking,
                  ),
                  const SizedBox(height: 8),
                  if (card.blockReason != null && card.blockReason!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: Colors.red.shade700,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Block Reason: ${card.blockReason}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: Colors.red.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCardFront(CardModel card, ThemeData theme) {
    final gradient = _getCardGradient(card.cardType);

    return Container(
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
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 30,
                  decoration: BoxDecoration(
                    color: Colors.amber.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const Spacer(),
                Text(
                  card.cardType == CardType.creditCard ? 'CREDIT' : 'DEBIT',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              card.maskedDisplay,
              style: AppTextStyles.accountNumber.copyWith(
                color: Colors.white,
                fontSize: 20,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CARD HOLDER',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white70,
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
                        color: Colors.white70,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      card.expiryDate != null
                          ? '${card.expiryDate!.month.toString().padLeft(2, '0')}/${card.expiryDate!.year.toString().substring(2)}'
                          : '--/--',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardBack(CardModel card, ThemeData theme) {
    final gradient = _getCardGradient(card.cardType);

    return Container(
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
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 40,
              margin: const EdgeInsets.only(top: 10),
              color: Colors.black.withOpacity(0.6),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 40,
                    color: Colors.white.withOpacity(0.9),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'AUTHORIZED SIGNATURE',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.black54,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 60,
                  height: 40,
                  color: Colors.grey.shade300,
                  alignment: Alignment.center,
                  child: Text(
                    card.cvvPlaceholder,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Icon(
                  Icons.security,
                  color: Colors.white70,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  'This card is protected by chip technology',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Center(
              child: Text(
                'Tap card to flip back',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white70,
                ),
              ),
            ),
          ],
        ),
      ),
    );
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

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildCreditInfoRow(
    BuildContext context,
    String label,
    double amount, {
    bool isNegative = false,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currencySymbol = '৳';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          '$currencySymbol ${amount.toStringAsFixed(2)}',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: isNegative
                ? (amount > 0 ? Colors.red : colorScheme.onSurface)
                : colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildUsageBar(BuildContext context, {required double used}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final usedPercent = used.clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Credit Usage',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              '${(usedPercent * 100).toStringAsFixed(1)}%',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: usedPercent,
          backgroundColor: colorScheme.surfaceContainerHighest,
          valueColor: AlwaysStoppedAnimation<Color>(
            usedPercent > 0.8
                ? Colors.red
                : usedPercent > 0.5
                    ? Colors.orange
                    : colorScheme.primary,
          ),
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }

  Widget _buildFeatureToggle(
    BuildContext context,
    String label,
    bool value,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium,
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: value ? colorScheme.primary : colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            value ? 'Enabled' : 'Disabled',
            style: theme.textTheme.labelSmall?.copyWith(
              color: value ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    CardModel card,
    bool isStaff,
    bool isLoading,
  ) {
    final theme = Theme.of(context);
    final List<Widget> buttons = [];

    if (card.status == CardStatus.active) {
      buttons.add(
        Expanded(
          child: CustomButton(
            text: 'Block Card',
            onPressed: isLoading ? null : _handleBlockCard,
            variant: ButtonVariant.outlined,
            icon: const Icon(Icons.block, size: 18),
          ),
        ),
      );
    } else if (card.status == CardStatus.blocked && isStaff) {
      buttons.add(
        Expanded(
          child: CustomButton(
            text: 'Unblock Card',
            onPressed: isLoading ? null : _handleUnblockCard,
            variant: ButtonVariant.primary,
            icon: const Icon(Icons.lock_open, size: 18),
          ),
        ),
      );
    } else if (card.status == CardStatus.inactive) {
      buttons.add(
        Expanded(
          child: CustomButton(
            text: 'Activate Card',
            onPressed: isLoading ? null : _handleActivateCard,
            variant: ButtonVariant.primary,
            icon: const Icon(Icons.check_circle_outline, size: 18),
          ),
        ),
      );
    }

    buttons.add(
      Expanded(
        child: CustomButton(
          text: 'Change PIN',
          onPressed: isLoading ? null : _navigateToPinManagement,
          variant: ButtonVariant.outlined,
          icon: const Icon(Icons.pin_outlined, size: 18),
        ),
      ),
    );

    buttons.add(
      Expanded(
        child: CustomButton(
          text: 'Controls',
          onPressed: isLoading ? null : _navigateToCardControls,
          variant: ButtonVariant.text,
          icon: const Icon(Icons.tune, size: 18),
        ),
      ),
    );

    return Row(
      children: buttons.map((button) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: button,
        );
      }).toList(),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

extension CardModelExtension on CardModel {
  String get cvvPlaceholder {
    return '***';
  }

  String get displayName {
    switch (cardType) {
      case CardType.debitCard:
        return 'Debit Card';
      case CardType.creditCard:
        return 'Credit Card';
      case CardType.prepaidCard:
        return 'Prepaid Card';
      default:
        return 'Card';
    }
  }
}


// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:vantedge/core/exceptions/api_exceptions.dart';
// import 'package:vantedge/core/theme/app_colors.dart';
// import 'package:vantedge/core/theme/app_text_styles.dart';
// import 'package:vantedge/core/widgets/error_state.dart';
// import 'package:vantedge/core/widgets/loading_indicator.dart';
// // import 'package:vantedge/core/widgets/custom_button.dart';
// import 'package:vantedge/features/auth/domain/entities/user_role.dart';
// import 'package:vantedge/features/auth/presentation/providers/auth_provider.dart';
// import 'package:vantedge/features/cards/data/models/card_enums.dart';
// import 'package:vantedge/features/cards/data/models/card_model.dart';
// import 'package:vantedge/features/cards/presentation/providers/card_provider.dart';
// import 'package:vantedge/features/cards/presentation/widgets/card_status_badge.dart';
// import 'package:vantedge/features/cards/presentation/widgets/card_flip_animation.dart';
// import 'package:vantedge/shared/widgets/custom_button.dart';

// class CardDetailsScreen extends StatefulWidget {
//   final int cardId;

//   const CardDetailsScreen({
//     super.key,
//     required this.cardId,
//   });

//   @override
//   State<CardDetailsScreen> createState() => _CardDetailsScreenState();
// }

// class _CardDetailsScreenState extends State<CardDetailsScreen> {
//   bool _isFlipped = false;
//   bool _isCvvVisible = false;
//   bool _isBlocking = false;

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       context.read<CardProvider>().clearSelectedCard();
//       context.read<CardProvider>().fetchCardById(widget.cardId);
//     });
//   }

//   Future<void> _refreshCard() async {
//     await context.read<CardProvider>().fetchCardById(widget.cardId);
//   }

//   Future<void> _handleBlockCard() async {
//     final reasonController = TextEditingController();
//     final result = await showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Block Card'),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             const Text(
//               'Are you sure you want to block this card? '
//               'You will not be able to use it until it is unblocked.',
//             ),
//             const SizedBox(height: 16),
//             TextField(
//               controller: reasonController,
//               decoration: const InputDecoration(
//                 labelText: 'Reason for blocking',
//                 hintText: 'e.g., Lost, Stolen, Suspicious activity',
//                 border: OutlineInputBorder(),
//               ),
//               maxLines: 2,
//             ),
//           ],
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context, false),
//             child: const Text('Cancel'),
//           ),
//           FilledButton(
//             onPressed: () {
//               if (reasonController.text.trim().isEmpty) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   const SnackBar(
//                     content: Text('Please provide a reason'),
//                     backgroundColor: Colors.orange,
//                   ),
//                 );
//                 return;
//               }
//               Navigator.pop(context, true);
//             },
//             style: FilledButton.styleFrom(
//               backgroundColor: Colors.red,
//             ),
//             child: const Text('Block'),
//           ),
//         ],
//       ),
//     );

//     if (result == true && mounted) {
//       setState(() => _isBlocking = true);
//       await context.read<CardProvider>().blockCard(
//             widget.cardId,
//             reasonController.text.trim(),
//           );
//       setState(() => _isBlocking = false);
      
//       if (mounted && context.read<CardProvider>().errorMessage == null) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('Card blocked successfully'),
//             backgroundColor: Colors.green,
//           ),
//         );
//       }
//     }
//   }

//   Future<void> _handleUnblockCard() async {
//     final confirm = await showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Unblock Card'),
//         content: const Text(
//           'Are you sure you want to unblock this card? '
//           'It will become active again and can be used for transactions.',
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context, false),
//             child: const Text('Cancel'),
//           ),
//           FilledButton(
//             onPressed: () => Navigator.pop(context, true),
//             child: const Text('Unblock'),
//           ),
//         ],
//       ),
//     );

//     if (confirm == true && mounted) {
//       await context.read<CardProvider>().unblockCard(widget.cardId);
      
//       if (mounted && context.read<CardProvider>().errorMessage == null) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('Card unblocked successfully'),
//             backgroundColor: Colors.green,
//           ),
//         );
//       }
//     }
//   }

//   Future<void> _handleActivateCard() async {
//     final confirm = await showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Activate Card'),
//         content: const Text(
//           'Are you sure you want to activate this card? '
//           'It will become ready for use.',
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context, false),
//             child: const Text('Cancel'),
//           ),
//           FilledButton(
//             onPressed: () => Navigator.pop(context, true),
//             child: const Text('Activate'),
//           ),
//         ],
//       ),
//     );

//     if (confirm == true && mounted) {
//       await context.read<CardProvider>().activateCard(widget.cardId);
      
//       if (mounted && context.read<CardProvider>().errorMessage == null) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('Card activated successfully'),
//             backgroundColor: Colors.green,
//           ),
//         );
//       }
//     }
//   }

//   void _navigateToPinManagement() {
//     // TODO: Implement PIN management screen navigation
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text('PIN management coming soon'),
//       ),
//     );
//   }

//   void _navigateToCardControls() {
//     // TODO: Implement card controls screen navigation
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text('Card controls coming soon'),
//       ),
//     );
//   }

//   bool _isStaffRole(UserRole? role) {
//     return role == UserRole.admin ||
//         role == UserRole.superAdmin ||
//         role == UserRole.branchManager ||
//         role == UserRole.cardOfficer;
//   }

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;
//     final authProvider = Provider.of<AuthProvider>(context, listen: false);
//     final userRole = authProvider.user?.role;
//     final isStaff = _isStaffRole(userRole);

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Card Details'),
//         centerTitle: true,
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.refresh),
//             onPressed: _refreshCard,
//             tooltip: 'Refresh',
//           ),
//         ],
//       ),
//       body: Consumer<CardProvider>(
//         builder: (context, provider, child) {
//           if (provider.isLoading && provider.selectedCard == null) {
//             return const Center(
//               child: LoadingIndicator(message: 'Loading card details...'),
//             );
//           }

//           if (provider.hasError && provider.selectedCard == null) {
//             return Center(
//               child: ErrorState(
//                 message: provider.errorMessage ?? 'Failed to load card details',
//                 onRetry: _refreshCard,
//               ),
//             );
//           }

//           final card = provider.selectedCard;
//           if (card == null) {
//             return const Center(
//               child: Text('Card not found'),
//             );
//           }

//           return RefreshIndicator(
//             onRefresh: _refreshCard,
//             color: colorScheme.primary,
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.all(16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Center(
//                     child: SizedBox(
//                       width: double.infinity,
//                       height: 220,
//                       child: CardFlipAnimation(
//                         isFlipped: _isFlipped,
//                         onTap: () => setState(() => _isFlipped = !_isFlipped),
//                         front: _buildCardFront(card, theme),
//                         back: _buildCardBack(card, theme),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 24),
//                   if (_isFlipped)
//                     Center(
//                       child: Padding(
//                         padding: const EdgeInsets.symmetric(vertical: 8),
//                         child: Row(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             Text(
//                               'CVV: ${_isCvvVisible ? card.cvvPlaceholder : '***'}',
//                               style: AppTextStyles.accountNumber.copyWith(
//                                 fontSize: 16,
//                               ),
//                             ),
//                             const SizedBox(width: 8),
//                             IconButton(
//                               icon: Icon(
//                                 _isCvvVisible
//                                     ? Icons.visibility_off_outlined
//                                     : Icons.visibility_outlined,
//                                 size: 20,
//                               ),
//                               onPressed: () {
//                                 // TODO: Add biometric authentication before revealing CVV
//                                 setState(() {
//                                   _isCvvVisible = !_isCvvVisible;
//                                 });
//                               },
//                               tooltip: _isCvvVisible ? 'Hide CVV' : 'Show CVV',
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   const SizedBox(height: 16),
//                   Card(
//                     child: Padding(
//                       padding: const EdgeInsets.all(16),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Row(
//                             children: [
//                               Expanded(
//                                 child: Column(
//                                   crossAxisAlignment: CrossAxisAlignment.start,
//                                   children: [
//                                     Text(
//                                       'Card Type',
//                                       style: theme.textTheme.bodySmall?.copyWith(
//                                         color: colorScheme.onSurfaceVariant,
//                                       ),
//                                     ),
//                                     const SizedBox(height: 4),
//                                     Text(
//                                       card.cardType?.displayName ?? 'Unknown',
//                                       style: theme.textTheme.titleMedium,
//                                     ),
//                                   ],
//                                 ),
//                               ),
//                               CardStatusBadge(status: card.status),
//                             ],
//                           ),
//                           const Divider(height: 24),
//                           _buildInfoRow(
//                             context,
//                             'Issue Date',
//                             card.issueDate != null
//                                 ? _formatDate(card.issueDate!)
//                                 : 'N/A',
//                           ),
//                           const SizedBox(height: 12),
//                           _buildInfoRow(
//                             context,
//                             'Linked Account',
//                             card.accountNumber ?? 'N/A',
//                           ),
//                           const SizedBox(height: 12),
//                           if (card.customerName != null)
//                             _buildInfoRow(
//                               context,
//                               'Cardholder',
//                               card.customerName!,
//                             ),
//                           if (card.isCredit && card.creditLimit != null) ...[
//                             const Divider(height: 24),
//                             Text(
//                               'Credit Details',
//                               style: theme.textTheme.titleSmall?.copyWith(
//                                 fontWeight: FontWeight.w600,
//                               ),
//                             ),
//                             const SizedBox(height: 12),
//                             _buildCreditInfoRow(
//                               context,
//                               'Credit Limit',
//                               card.creditLimit!,
//                             ),
//                             const SizedBox(height: 8),
//                             _buildCreditInfoRow(
//                               context,
//                               'Available',
//                               card.availableLimit ?? 0,
//                             ),
//                             const SizedBox(height: 8),
//                             _buildCreditInfoRow(
//                               context,
//                               'Outstanding',
//                               card.outstandingBalance ?? 0,
//                               isNegative: true,
//                             ),
//                             const SizedBox(height: 12),
//                             if (card.creditLimit! > 0)
//                               _buildUsageBar(
//                                 context,
//                                 used: (card.outstandingBalance ?? 0) / card.creditLimit!,
//                               ),
//                           ],
//                           const Divider(height: 24),
//                           Text(
//                             'Card Features',
//                             style: theme.textTheme.titleSmall?.copyWith(
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                           const SizedBox(height: 12),
//                           _buildFeatureToggle(
//                             context,
//                             'International Usage',
//                             card.isInternational ?? false,
//                           ),
//                           const SizedBox(height: 8),
//                           _buildFeatureToggle(
//                             context,
//                             'Online Purchases',
//                             card.isOnlinePurchaseEnabled ?? false,
//                           ),
//                           const SizedBox(height: 8),
//                           _buildFeatureToggle(
//                             context,
//                             'Contactless Payments',
//                             card.isContactless ?? false,
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 16),
//                   _buildActionButtons(
//                     context,
//                     card,
//                     isStaff,
//                     provider.isLoading || _isBlocking,
//                   ),
//                   const SizedBox(height: 8),
//                   if (card.blockReason != null && card.blockReason!.isNotEmpty)
//                     Padding(
//                       padding: const EdgeInsets.all(8),
//                       child: Container(
//                         padding: const EdgeInsets.all(12),
//                         decoration: BoxDecoration(
//                           color: Colors.red.shade50,
//                           borderRadius: BorderRadius.circular(8),
//                           border: Border.all(color: Colors.red.shade200),
//                         ),
//                         child: Row(
//                           children: [
//                             Icon(
//                               Icons.info_outline,
//                               color: Colors.red.shade700,
//                               size: 20,
//                             ),
//                             const SizedBox(width: 8),
//                             Expanded(
//                               child: Text(
//                                 'Block Reason: ${card.blockReason}',
//                                 style: theme.textTheme.bodyMedium?.copyWith(
//                                   color: Colors.red.shade700,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                 ],
//               ),
//             ),
//           );
//         },
//       ),
//     );
//   }

//   Widget _buildCardFront(CardModel card, ThemeData theme) {
//     final gradient = _getCardGradient(card.cardType);

//     return Container(
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(20),
//         gradient: gradient,
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.2),
//             blurRadius: 10,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: [
//                 Container(
//                   width: 40,
//                   height: 30,
//                   decoration: BoxDecoration(
//                     color: Colors.amber.shade300,
//                     borderRadius: BorderRadius.circular(4),
//                   ),
//                 ),
//                 const Spacer(),
//                 Text(
//                   card.cardType == CardType.creditCard ? 'CREDIT' : 'DEBIT',
//                   style: theme.textTheme.labelSmall?.copyWith(
//                     color: Colors.white70,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ],
//             ),
//             const Spacer(),
//             Text(
//               card.maskedDisplay,
//               style: AppTextStyles.accountNumber.copyWith(
//                 color: Colors.white,
//                 fontSize: 20,
//                 letterSpacing: 2,
//               ),
//             ),
//             const SizedBox(height: 16),
//             Row(
//               children: [
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         'CARD HOLDER',
//                         style: theme.textTheme.labelSmall?.copyWith(
//                           color: Colors.white70,
//                           fontSize: 10,
//                         ),
//                       ),
//                       const SizedBox(height: 4),
//                       Text(
//                         card.cardHolderName?.toUpperCase() ?? '----',
//                         style: theme.textTheme.bodyMedium?.copyWith(
//                           color: Colors.white,
//                           fontWeight: FontWeight.w500,
//                         ),
//                         maxLines: 1,
//                         overflow: TextOverflow.ellipsis,
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(width: 16),
//                 Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'EXPIRES',
//                       style: theme.textTheme.labelSmall?.copyWith(
//                         color: Colors.white70,
//                         fontSize: 10,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       card.expiryDate != null
//                           ? '${card.expiryDate!.month.toString().padLeft(2, '0')}/${card.expiryDate!.year.toString().substring(2)}'
//                           : '--/--',
//                       style: theme.textTheme.bodyMedium?.copyWith(
//                         color: Colors.white,
//                         fontWeight: FontWeight.w500,
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildCardBack(CardModel card, ThemeData theme) {
//     final gradient = _getCardGradient(card.cardType);

//     return Container(
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(20),
//         gradient: gradient,
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.2),
//             blurRadius: 10,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Container(
//               height: 40,
//               margin: const EdgeInsets.only(top: 10),
//               color: Colors.black.withOpacity(0.6),
//             ),
//             const SizedBox(height: 20),
//             Row(
//               children: [
//                 Expanded(
//                   child: Container(
//                     height: 40,
//                     color: Colors.white.withOpacity(0.9),
//                     padding: const EdgeInsets.symmetric(horizontal: 12),
//                     alignment: Alignment.centerLeft,
//                     child: Text(
//                       'AUTHORIZED SIGNATURE',
//                       style: theme.textTheme.labelSmall?.copyWith(
//                         color: Colors.black54,
//                         fontStyle: FontStyle.italic,
//                       ),
//                     ),
//                   ),
//                 ),
//                 Container(
//                   width: 60,
//                   height: 40,
//                   color: Colors.grey.shade300,
//                   alignment: Alignment.center,
//                   child: Text(
//                     card.cvvPlaceholder,
//                     style: const TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 20),
//             Row(
//               children: [
//                 const Icon(
//                   Icons.security,
//                   color: Colors.white70,
//                   size: 16,
//                 ),
//                 const SizedBox(width: 8),
//                 Text(
//                   'This card is protected by chip technology',
//                   style: theme.textTheme.bodySmall?.copyWith(
//                     color: Colors.white70,
//                   ),
//                 ),
//               ],
//             ),
//             const Spacer(),
//             Center(
//               child: Text(
//                 'Tap card to flip back',
//                 style: theme.textTheme.labelSmall?.copyWith(
//                   color: Colors.white70,
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   LinearGradient _getCardGradient(CardType? cardType) {
//     switch (cardType) {
//       case CardType.creditCard:
//         return const LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [
//             Color(0xFF7B1FA2),
//             Color(0xFF9C27B0),
//             Color(0xFFBA68C8),
//           ],
//         );
//       case CardType.prepaidCard:
//         return const LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [
//             Color(0xFF00796B),
//             Color(0xFF00897B),
//             Color(0xFF009688),
//           ],
//         );
//       case CardType.debitCard:
//       default:
//         return const LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [
//             Color(0xFF1A237E),
//             Color(0xFF283593),
//             Color(0xFF303F9F),
//           ],
//         );
//     }
//   }

//   Widget _buildInfoRow(BuildContext context, String label, String value) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;

//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Text(
//           label,
//           style: theme.textTheme.bodySmall?.copyWith(
//             color: colorScheme.onSurfaceVariant,
//           ),
//         ),
//         Text(
//           value,
//           style: theme.textTheme.bodyMedium?.copyWith(
//             fontWeight: FontWeight.w500,
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildCreditInfoRow(
//     BuildContext context,
//     String label,
//     double amount, {
//     bool isNegative = false,
//   }) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;
//     final currencySymbol = '৳';

//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Text(
//           label,
//           style: theme.textTheme.bodySmall?.copyWith(
//             color: colorScheme.onSurfaceVariant,
//           ),
//         ),
//         Text(
//           '$currencySymbol ${amount.toStringAsFixed(2)}',
//           style: theme.textTheme.bodyMedium?.copyWith(
//             fontWeight: FontWeight.w600,
//             color: isNegative
//                 ? (amount > 0 ? Colors.red : colorScheme.onSurface)
//                 : colorScheme.onSurface,
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildUsageBar(BuildContext context, {required double used}) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;
//     final usedPercent = used.clamp(0.0, 1.0);

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Row(
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             Text(
//               'Credit Usage',
//               style: theme.textTheme.bodySmall?.copyWith(
//                 color: colorScheme.onSurfaceVariant,
//               ),
//             ),
//             Text(
//               '${(usedPercent * 100).toStringAsFixed(1)}%',
//               style: theme.textTheme.bodySmall?.copyWith(
//                 fontWeight: FontWeight.w600,
//               ),
//             ),
//           ],
//         ),
//         const SizedBox(height: 4),
//         LinearProgressIndicator(
//           value: usedPercent,
//           backgroundColor: colorScheme.surfaceVariant,
//           valueColor: AlwaysStoppedAnimation<Color>(
//             usedPercent > 0.8
//                 ? Colors.red
//                 : usedPercent > 0.5
//                     ? Colors.orange
//                     : colorScheme.primary,
//           ),
//           minHeight: 8,
//           borderRadius: BorderRadius.circular(4),
//         ),
//       ],
//     );
//   }

//   Widget _buildFeatureToggle(
//     BuildContext context,
//     String label,
//     bool value,
//   ) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;

//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Text(
//           label,
//           style: theme.textTheme.bodyMedium,
//         ),
//         Container(
//           padding: const EdgeInsets.symmetric(
//             horizontal: 12,
//             vertical: 4,
//           ),
//           decoration: BoxDecoration(
//             color: value ? colorScheme.primary : colorScheme.surfaceVariant,
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: Text(
//             value ? 'Enabled' : 'Disabled',
//             style: theme.textTheme.labelSmall?.copyWith(
//               color: value ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildActionButtons(
//     BuildContext context,
//     CardModel card,
//     bool isStaff,
//     bool isLoading,
//   ) {
//     final theme = Theme.of(context);
//     final List<Widget> buttons = [];

//     if (card.status == CardStatus.active) {
//       buttons.add(
//         Expanded(
//           child: CustomButton(
//             text: 'Block Card',
//             onPressed: isLoading ? null : _handleBlockCard,
//             variant: ButtonVariant.outlined,
//             icon: const Icon(Icons.block, size: 18),
//           ),
//         ),
//       );
//     } else if (card.status == CardStatus.blocked && isStaff) {
//       buttons.add(
//         Expanded(
//           child: CustomButton(
//             text: 'Unblock Card',
//             onPressed: isLoading ? null : _handleUnblockCard,
//             variant: ButtonVariant.primary,
//             icon: const Icon(Icons.lock_open, size: 18),
//           ),
//         ),
//       );
//     } else if (card.status == CardStatus.inactive) {
//       buttons.add(
//         Expanded(
//           child: CustomButton(
//             text: 'Activate Card',
//             onPressed: isLoading ? null : _handleActivateCard,
//             variant: ButtonVariant.primary,
//             icon: const Icon(Icons.check_circle_outline, size: 18),
//           ),
//         ),
//       );
//     }

//     buttons.add(
//       Expanded(
//         child: CustomButton(
//           text: 'Change PIN',
//           onPressed: isLoading ? null : _navigateToPinManagement,
//           variant: ButtonVariant.outlined,
//           icon: const Icon(Icons.pin_outlined, size: 18),
//         ),
//       ),
//     );

//     buttons.add(
//       Expanded(
//         child: CustomButton(
//           text: 'Controls',
//           onPressed: isLoading ? null : _navigateToCardControls,
//           variant: ButtonVariant.text,
//           icon: const Icon(Icons.tune, size: 18),
//         ),
//       ),
//     );

//     return Row(
//       children: buttons.map((button) {
//         return Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 4),
//           child: button,
//         );
//       }).toList(),
//     );
//   }

//   String _formatDate(DateTime date) {
//     return '${date.day}/${date.month}/${date.year}';
//   }
// }

// extension CardModelExtension on CardModel {
//   String get cvvPlaceholder {
//     return '***';
//   }

//   String get displayName {
//     switch (cardType) {
//       case CardType.debitCard:
//         return 'Debit Card';
//       case CardType.creditCard:
//         return 'Credit Card';
//       case CardType.prepaidCard:
//         return 'Prepaid Card';
//       default:
//         return 'Card';
//     }
//   }
// }



// // import 'package:flutter/material.dart';
// // import 'package:provider/provider.dart';
// // import 'package:vantedge/core/exceptions/api_exceptions.dart';
// // import 'package:vantedge/core/theme/app_colors.dart';
// // import 'package:vantedge/core/theme/app_text_styles.dart';
// // import 'package:vantedge/core/widgets/error_state.dart';
// // import 'package:vantedge/core/widgets/loading_indicator.dart';
// // // import 'package:vantedge/core/widgets/custom_button.dart';
// // import 'package:vantedge/features/auth/domain/entities/user_role.dart';
// // import 'package:vantedge/features/auth/presentation/providers/auth_provider.dart';
// // import 'package:vantedge/features/cards/presentation/providers/card_provider.dart';
// // import 'package:vantedge/features/cards/presentation/widgets/card_status_badge.dart';
// // import 'package:vantedge/features/cards/presentation/widgets/card_flip_animation.dart';

// // class CardDetailsScreen extends StatefulWidget {
// //   final int cardId;

// //   const CardDetailsScreen({
// //     super.key,
// //     required this.cardId,
// //   });

// //   @override
// //   State<CardDetailsScreen> createState() => _CardDetailsScreenState();
// // }

// // class _CardDetailsScreenState extends State<CardDetailsScreen> {
// //   bool _isFlipped = false;
// //   bool _isCvvVisible = false;
// //   bool _isBlocking = false;

// //   @override
// //   void initState() {
// //     super.initState();
// //     WidgetsBinding.instance.addPostFrameCallback((_) {
// //       context.read<CardProvider>().clearSelectedCard();
// //       context.read<CardProvider>().fetchCardById(widget.cardId);
// //     });
// //   }

// //   Future<void> _refreshCard() async {
// //     await context.read<CardProvider>().fetchCardById(widget.cardId);
// //   }

// //   Future<void> _handleBlockCard() async {
// //     final reasonController = TextEditingController();
// //     final result = await showDialog<bool>(
// //       context: context,
// //       builder: (context) => AlertDialog(
// //         title: const Text('Block Card'),
// //         content: Column(
// //           mainAxisSize: MainAxisSize.min,
// //           children: [
// //             const Text(
// //               'Are you sure you want to block this card? '
// //               'You will not be able to use it until it is unblocked.',
// //             ),
// //             const SizedBox(height: 16),
// //             TextField(
// //               controller: reasonController,
// //               decoration: const InputDecoration(
// //                 labelText: 'Reason for blocking',
// //                 hintText: 'e.g., Lost, Stolen, Suspicious activity',
// //                 border: OutlineInputBorder(),
// //               ),
// //               maxLines: 2,
// //             ),
// //           ],
// //         ),
// //         actions: [
// //           TextButton(
// //             onPressed: () => Navigator.pop(context, false),
// //             child: const Text('Cancel'),
// //           ),
// //           FilledButton(
// //             onPressed: () {
// //               if (reasonController.text.trim().isEmpty) {
// //                 ScaffoldMessenger.of(context).showSnackBar(
// //                   const SnackBar(
// //                     content: Text('Please provide a reason'),
// //                     backgroundColor: Colors.orange,
// //                   ),
// //                 );
// //                 return;
// //               }
// //               Navigator.pop(context, true);
// //             },
// //             style: FilledButton.styleFrom(
// //               backgroundColor: Colors.red,
// //             ),
// //             child: const Text('Block'),
// //           ),
// //         ],
// //       ),
// //     );

// //     if (result == true && mounted) {
// //       setState(() => _isBlocking = true);
// //       await context.read<CardProvider>().blockCard(
// //             widget.cardId,
// //             reasonController.text.trim(),
// //           );
// //       setState(() => _isBlocking = false);
      
// //       if (mounted && context.read<CardProvider>().errorMessage == null) {
// //         ScaffoldMessenger.of(context).showSnackBar(
// //           const SnackBar(
// //             content: Text('Card blocked successfully'),
// //             backgroundColor: Colors.green,
// //           ),
// //         );
// //       }
// //     }
// //   }

// //   Future<void> _handleUnblockCard() async {
// //     final confirm = await showDialog<bool>(
// //       context: context,
// //       builder: (context) => AlertDialog(
// //         title: const Text('Unblock Card'),
// //         content: const Text(
// //           'Are you sure you want to unblock this card? '
// //           'It will become active again and can be used for transactions.',
// //         ),
// //         actions: [
// //           TextButton(
// //             onPressed: () => Navigator.pop(context, false),
// //             child: const Text('Cancel'),
// //           ),
// //           FilledButton(
// //             onPressed: () => Navigator.pop(context, true),
// //             child: const Text('Unblock'),
// //           ),
// //         ],
// //       ),
// //     );

// //     if (confirm == true && mounted) {
// //       await context.read<CardProvider>().unblockCard(widget.cardId);
      
// //       if (mounted && context.read<CardProvider>().errorMessage == null) {
// //         ScaffoldMessenger.of(context).showSnackBar(
// //           const SnackBar(
// //             content: Text('Card unblocked successfully'),
// //             backgroundColor: Colors.green,
// //           ),
// //         );
// //       }
// //     }
// //   }

// //   Future<void> _handleActivateCard() async {
// //     final confirm = await showDialog<bool>(
// //       context: context,
// //       builder: (context) => AlertDialog(
// //         title: const Text('Activate Card'),
// //         content: const Text(
// //           'Are you sure you want to activate this card? '
// //           'It will become ready for use.',
// //         ),
// //         actions: [
// //           TextButton(
// //             onPressed: () => Navigator.pop(context, false),
// //             child: const Text('Cancel'),
// //           ),
// //           FilledButton(
// //             onPressed: () => Navigator.pop(context, true),
// //             child: const Text('Activate'),
// //           ),
// //         ],
// //       ),
// //     );

// //     if (confirm == true && mounted) {
// //       await context.read<CardProvider>().activateCard(widget.cardId);
      
// //       if (mounted && context.read<CardProvider>().errorMessage == null) {
// //         ScaffoldMessenger.of(context).showSnackBar(
// //           const SnackBar(
// //             content: Text('Card activated successfully'),
// //             backgroundColor: Colors.green,
// //           ),
// //         );
// //       }
// //     }
// //   }

// //   void _navigateToPinManagement() {
// //     // TODO: Implement PIN management screen navigation
// //     ScaffoldMessenger.of(context).showSnackBar(
// //       const SnackBar(
// //         content: Text('PIN management coming soon'),
// //       ),
// //     );
// //   }

// //   void _navigateToCardControls() {
// //     // TODO: Implement card controls screen navigation
// //     ScaffoldMessenger.of(context).showSnackBar(
// //       const SnackBar(
// //         content: Text('Card controls coming soon'),
// //       ),
// //     );
// //   }

// //   bool _isStaffRole(UserRole? role) {
// //     return role == UserRole.admin ||
// //         role == UserRole.superAdmin ||
// //         role == UserRole.branchManager ||
// //         role == UserRole.cardOfficer;
// //   }

// //   @override
// //   Widget build(BuildContext context) {
// //     final theme = Theme.of(context);
// //     final colorScheme = theme.colorScheme;
// //     final authProvider = Provider.of<AuthProvider>(context, listen: false);
// //     final userRole = authProvider.user?.role;
// //     final isStaff = _isStaffRole(userRole);

// //     return Scaffold(
// //       appBar: AppBar(
// //         title: const Text('Card Details'),
// //         centerTitle: true,
// //         actions: [
// //           IconButton(
// //             icon: const Icon(Icons.refresh),
// //             onPressed: _refreshCard,
// //             tooltip: 'Refresh',
// //           ),
// //         ],
// //       ),
// //       body: Consumer<CardProvider>(
// //         builder: (context, provider, child) {
// //           if (provider.isLoading && provider.selectedCard == null) {
// //             return const Center(
// //               child: LoadingIndicator(message: 'Loading card details...'),
// //             );
// //           }

// //           if (provider.hasError && provider.selectedCard == null) {
// //             return Center(
// //               child: ErrorState(
// //                 message: provider.errorMessage ?? 'Failed to load card details',
// //                 onRetry: _refreshCard,
// //               ),
// //             );
// //           }

// //           final card = provider.selectedCard;
// //           if (card == null) {
// //             return const Center(
// //               child: Text('Card not found'),
// //             );
// //           }

// //           return RefreshIndicator(
// //             onRefresh: _refreshCard,
// //             color: colorScheme.primary,
// //             child: SingleChildScrollView(
// //               padding: const EdgeInsets.all(16),
// //               child: Column(
// //                 crossAxisAlignment: CrossAxisAlignment.start,
// //                 children: [
// //                   // Animated Card
// //                   Center(
// //                     child: SizedBox(
// //                       width: double.infinity,
// //                       height: 220,
// //                       child: CardFlipAnimation(
// //                         isFlipped: _isFlipped,
// //                         onTap: () => setState(() => _isFlipped = !_isFlipped),
// //                         front: _buildCardFront(card, theme),
// //                         back: _buildCardBack(card, theme),
// //                       ),
// //                     ),
// //                   ),

// //                   const SizedBox(height: 24),

// //                   // CVV Visibility Toggle (only when flipped)
// //                   if (_isFlipped)
// //                     Center(
// //                       child: Padding(
// //                         padding: const EdgeInsets.symmetric(vertical: 8),
// //                         child: Row(
// //                           mainAxisSize: MainAxisSize.min,
// //                           children: [
// //                             Text(
// //                               'CVV: ${_isCvvVisible ? card.cvvPlaceholder : '***'}',
// //                               style: AppTextStyles.accountNumber.copyWith(
// //                                 fontSize: 16,
// //                               ),
// //                             ),
// //                             const SizedBox(width: 8),
// //                             IconButton(
// //                               icon: Icon(
// //                                 _isCvvVisible
// //                                     ? Icons.visibility_off_outlined
// //                                     : Icons.visibility_outlined,
// //                                 size: 20,
// //                               ),
// //                               onPressed: () {
// //                                 // TODO: Add biometric authentication before revealing CVV
// //                                 setState(() {
// //                                   _isCvvVisible = !_isCvvVisible;
// //                                 });
// //                               },
// //                               tooltip: _isCvvVisible ? 'Hide CVV' : 'Show CVV',
// //                             ),
// //                           ],
// //                         ),
// //                       ),
// //                     ),

// //                   const SizedBox(height: 16),

// //                   // Card Info Section
// //                   Card(
// //                     child: Padding(
// //                       padding: const EdgeInsets.all(16),
// //                       child: Column(
// //                         crossAxisAlignment: CrossAxisAlignment.start,
// //                         children: [
// //                           // Type and Status
// //                           Row(
// //                             children: [
// //                               Expanded(
// //                                 child: Column(
// //                                   crossAxisAlignment: CrossAxisAlignment.start,
// //                                   children: [
// //                                     Text(
// //                                       'Card Type',
// //                                       style: theme.textTheme.bodySmall?.copyWith(
// //                                         color: colorScheme.onSurfaceVariant,
// //                                       ),
// //                                     ),
// //                                     const SizedBox(height: 4),
// //                                     Text(
// //                                       card.cardType?.displayName ?? 'Unknown',
// //                                       style: theme.textTheme.titleMedium,
// //                                     ),
// //                                   ],
// //                                 ),
// //                               ),
// //                               CardStatusBadge(status: card.status),
// //                             ],
// //                           ),

// //                           const Divider(height: 24),

// //                           // Issue Date
// //                           _buildInfoRow(
// //                             context,
// //                             'Issue Date',
// //                             card.issueDate != null
// //                                 ? _formatDate(card.issueDate!)
// //                                 : 'N/A',
// //                           ),

// //                           const SizedBox(height: 12),

// //                           // Linked Account
// //                           _buildInfoRow(
// //                             context,
// //                             'Linked Account',
// //                             card.accountNumber ?? 'N/A',
// //                           ),

// //                           const SizedBox(height: 12),

// //                           // Customer Name (if available)
// //                           if (card.customerName != null)
// //                             _buildInfoRow(
// //                               context,
// //                               'Cardholder',
// //                               card.customerName!,
// //                             ),

// //                           // Credit Card Details
// //                           if (card.isCredit && card.creditLimit != null) ...[
// //                             const Divider(height: 24),

// //                             Text(
// //                               'Credit Details',
// //                               style: theme.textTheme.titleSmall?.copyWith(
// //                                 fontWeight: FontWeight.w600,
// //                               ),
// //                             ),

// //                             const SizedBox(height: 12),

// //                             _buildCreditInfoRow(
// //                               context,
// //                               'Credit Limit',
// //                               card.creditLimit!,
// //                             ),

// //                             const SizedBox(height: 8),

// //                             _buildCreditInfoRow(
// //                               context,
// //                               'Available',
// //                               card.availableLimit ?? 0,
// //                             ),

// //                             const SizedBox(height: 8),

// //                             _buildCreditInfoRow(
// //                               context,
// //                               'Outstanding',
// //                               card.outstandingBalance ?? 0,
// //                               isNegative: true,
// //                             ),

// //                             const SizedBox(height: 12),

// //                             // Usage Bar
// //                             if (card.creditLimit! > 0)
// //                               _buildUsageBar(
// //                                 context,
// //                                 used: (card.outstandingBalance ?? 0) / card.creditLimit!,
// //                               ),
// //                           ],

// //                           const Divider(height: 24),

// //                           // Channel Toggles (read-only for customers)
// //                           Text(
// //                             'Card Features',
// //                             style: theme.textTheme.titleSmall?.copyWith(
// //                               fontWeight: FontWeight.w600,
// //                             ),
// //                           ),

// //                           const SizedBox(height: 12),

// //                           _buildFeatureToggle(
// //                             context,
// //                             'International Usage',
// //                             card.isInternational ?? false,
// //                           ),

// //                           const SizedBox(height: 8),

// //                           _buildFeatureToggle(
// //                             context,
// //                             'Online Purchases',
// //                             card.isOnlinePurchaseEnabled ?? false,
// //                           ),

// //                           const SizedBox(height: 8),

// //                           _buildFeatureToggle(
// //                             context,
// //                             'Contactless Payments',
// //                             card.isContactless ?? false,
// //                           ),
// //                         ],
// //                       ),
// //                     ),
// //                   ),

// //                   const SizedBox(height: 16),

// //                   // Action Buttons
// //                   _buildActionButtons(
// //                     context,
// //                     card,
// //                     isStaff,
// //                     provider.isLoading || _isBlocking,
// //                   ),

// //                   const SizedBox(height: 8),

// //                   // Block Reason (if any)
// //                   if (card.blockReason != null && card.blockReason!.isNotEmpty)
// //                     Padding(
// //                       padding: const EdgeInsets.all(8),
// //                       child: Container(
// //                         padding: const EdgeInsets.all(12),
// //                         decoration: BoxDecoration(
// //                           color: Colors.red.shade50,
// //                           borderRadius: BorderRadius.circular(8),
// //                           border: Border.all(color: Colors.red.shade200),
// //                         ),
// //                         child: Row(
// //                           children: [
// //                             Icon(
// //                               Icons.info_outline,
// //                               color: Colors.red.shade700,
// //                               size: 20,
// //                             ),
// //                             const SizedBox(width: 8),
// //                             Expanded(
// //                               child: Text(
// //                                 'Block Reason: ${card.blockReason}',
// //                                 style: theme.textTheme.bodyMedium?.copyWith(
// //                                   color: Colors.red.shade700,
// //                                 ),
// //                               ),
// //                             ),
// //                           ],
// //                         ),
// //                       ),
// //                     ),
// //                 ],
// //               ),
// //             ),
// //           );
// //         },
// //       ),
// //     );
// //   }

// //   Widget _buildCardFront(CardModel card, ThemeData theme) {
// //     final gradient = _getCardGradient(card.cardType);

// //     return Container(
// //       decoration: BoxDecoration(
// //         borderRadius: BorderRadius.circular(20),
// //         gradient: gradient,
// //         boxShadow: [
// //           BoxShadow(
// //             color: Colors.black.withOpacity(0.2),
// //             blurRadius: 10,
// //             offset: const Offset(0, 4),
// //           ),
// //         ],
// //       ),
// //       child: Padding(
// //         padding: const EdgeInsets.all(20),
// //         child: Column(
// //           crossAxisAlignment: CrossAxisAlignment.start,
// //           children: [
// //             // Chip and network
// //             Row(
// //               children: [
// //                 Container(
// //                   width: 40,
// //                   height: 30,
// //                   decoration: BoxDecoration(
// //                     color: Colors.amber.shade300,
// //                     borderRadius: BorderRadius.circular(4),
// //                   ),
// //                 ),
// //                 const Spacer(),
// //                 Text(
// //                   card.cardType == CardType.creditCard ? 'CREDIT' : 'DEBIT',
// //                   style: theme.textTheme.labelSmall?.copyWith(
// //                     color: Colors.white70,
// //                     fontWeight: FontWeight.w600,
// //                   ),
// //                 ),
// //               ],
// //             ),
// //             const Spacer(),
// //             // Masked number
// //             Text(
// //               card.maskedDisplay,
// //               style: AppTextStyles.accountNumber.copyWith(
// //                 color: Colors.white,
// //                 fontSize: 20,
// //                 letterSpacing: 2,
// //               ),
// //             ),
// //             const SizedBox(height: 16),
// //             // Cardholder and expiry
// //             Row(
// //               children: [
// //                 Expanded(
// //                   child: Column(
// //                     crossAxisAlignment: CrossAxisAlignment.start,
// //                     children: [
// //                       Text(
// //                         'CARD HOLDER',
// //                         style: theme.textTheme.labelSmall?.copyWith(
// //                           color: Colors.white70,
// //                           fontSize: 10,
// //                         ),
// //                       ),
// //                       const SizedBox(height: 4),
// //                       Text(
// //                         card.cardHolderName?.toUpperCase() ?? '----',
// //                         style: theme.textTheme.bodyMedium?.copyWith(
// //                           color: Colors.white,
// //                           fontWeight: FontWeight.w500,
// //                         ),
// //                         maxLines: 1,
// //                         overflow: TextOverflow.ellipsis,
// //                       ),
// //                     ],
// //                   ),
// //                 ),
// //                 const SizedBox(width: 16),
// //                 Column(
// //                   crossAxisAlignment: CrossAxisAlignment.start,
// //                   children: [
// //                     Text(
// //                       'EXPIRES',
// //                       style: theme.textTheme.labelSmall?.copyWith(
// //                         color: Colors.white70,
// //                         fontSize: 10,
// //                       ),
// //                     ),
// //                     const SizedBox(height: 4),
// //                     Text(
// //                       card.expiryDate != null
// //                           ? '${card.expiryDate!.month.toString().padLeft(2, '0')}/${card.expiryDate!.year.toString().substring(2)}'
// //                           : '--/--',
// //                       style: theme.textTheme.bodyMedium?.copyWith(
// //                         color: Colors.white,
// //                         fontWeight: FontWeight.w500,
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //               ],
// //             ),
// //           ],
// //         ),
// //       ),
// //     );
// //   }

// //   Widget _buildCardBack(CardModel card, ThemeData theme) {
// //     final gradient = _getCardGradient(card.cardType);

// //     return Container(
// //       decoration: BoxDecoration(
// //         borderRadius: BorderRadius.circular(20),
// //         gradient: gradient,
// //         boxShadow: [
// //           BoxShadow(
// //             color: Colors.black.withOpacity(0.2),
// //             blurRadius: 10,
// //             offset: const Offset(0, 4),
// //           ),
// //         ],
// //       ),
// //       child: Padding(
// //         padding: const EdgeInsets.all(20),
// //         child: Column(
// //           crossAxisAlignment: CrossAxisAlignment.start,
// //           children: [
// //             // Magnetic stripe
// //             Container(
// //               height: 40,
// //               margin: const EdgeInsets.only(top: 10),
// //               color: Colors.black.withOpacity(0.6),
// //             ),
// //             const SizedBox(height: 20),
// //             // Signature strip with CVV
// //             Row(
// //               children: [
// //                 Expanded(
// //                   child: Container(
// //                     height: 40,
// //                     color: Colors.white.withOpacity(0.9),
// //                     padding: const EdgeInsets.symmetric(horizontal: 12),
// //                     alignment: Alignment.centerLeft,
// //                     child: Text(
// //                       'AUTHORIZED SIGNATURE',
// //                       style: theme.textTheme.labelSmall?.copyWith(
// //                         color: Colors.black54,
// //                         fontStyle: FontStyle.italic,
// //                       ),
// //                     ),
// //                   ),
// //                 ),
// //                 Container(
// //                   width: 60,
// //                   height: 40,
// //                   color: Colors.grey.shade300,
// //                   alignment: Alignment.center,
// //                   child: Text(
// //                     card.cvvPlaceholder,
// //                     style: const TextStyle(
// //                       fontSize: 16,
// //                       fontWeight: FontWeight.bold,
// //                     ),
// //                   ),
// //                 ),
// //               ],
// //             ),
// //             const SizedBox(height: 20),
// //             // Card network info
// //             Row(
// //               children: [
// //                 const Icon(
// //                   Icons.security,
// //                   color: Colors.white70,
// //                   size: 16,
// //                 ),
// //                 const SizedBox(width: 8),
// //                 Text(
// //                   'This card is protected by chip technology',
// //                   style: theme.textTheme.bodySmall?.copyWith(
// //                     color: Colors.white70,
// //                   ),
// //                 ),
// //               ],
// //             ),
// //             const Spacer(),
// //             // Hint text
// //             Center(
// //               child: Text(
// //                 'Tap card to flip back',
// //                 style: theme.textTheme.labelSmall?.copyWith(
// //                   color: Colors.white70,
// //                 ),
// //               ),
// //             ),
// //           ],
// //         ),
// //       ),
// //     );
// //   }

// //   LinearGradient _getCardGradient(CardType? cardType) {
// //     switch (cardType) {
// //       case CardType.creditCard:
// //         return const LinearGradient(
// //           begin: Alignment.topLeft,
// //           end: Alignment.bottomRight,
// //           colors: [
// //             Color(0xFF7B1FA2), // Deep Purple
// //             Color(0xFF9C27B0), // Purple
// //             Color(0xFFBA68C8), // Light Purple
// //           ],
// //         );
// //       case CardType.prepaidCard:
// //         return const LinearGradient(
// //           begin: Alignment.topLeft,
// //           end: Alignment.bottomRight,
// //           colors: [
// //             Color(0xFF00796B), // Teal 800
// //             Color(0xFF00897B), // Teal 700
// //             Color(0xFF009688), // Teal 500
// //           ],
// //         );
// //       case CardType.debitCard:
// //       default:
// //         return const LinearGradient(
// //           begin: Alignment.topLeft,
// //           end: Alignment.bottomRight,
// //           colors: [
// //             Color(0xFF1A237E), // Indigo 900
// //             Color(0xFF283593), // Indigo 800
// //             Color(0xFF303F9F), // Indigo 700
// //           ],
// //         );
// //     }
// //   }

// //   Widget _buildInfoRow(BuildContext context, String label, String value) {
// //     final theme = Theme.of(context);
// //     final colorScheme = theme.colorScheme;

// //     return Row(
// //       mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //       children: [
// //         Text(
// //           label,
// //           style: theme.textTheme.bodySmall?.copyWith(
// //             color: colorScheme.onSurfaceVariant,
// //           ),
// //         ),
// //         Text(
// //           value,
// //           style: theme.textTheme.bodyMedium?.copyWith(
// //             fontWeight: FontWeight.w500,
// //           ),
// //         ),
// //       ],
// //     );
// //   }

// //   Widget _buildCreditInfoRow(
// //     BuildContext context,
// //     String label,
// //     double amount, {
// //     bool isNegative = false,
// //   }) {
// //     final theme = Theme.of(context);
// //     final colorScheme = theme.colorScheme;
// //     final currencySymbol = '৳';

// //     return Row(
// //       mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //       children: [
// //         Text(
// //           label,
// //           style: theme.textTheme.bodySmall?.copyWith(
// //             color: colorScheme.onSurfaceVariant,
// //           ),
// //         ),
// //         Text(
// //           '$currencySymbol ${amount.toStringAsFixed(2)}',
// //           style: theme.textTheme.bodyMedium?.copyWith(
// //             fontWeight: FontWeight.w600,
// //             color: isNegative
// //                 ? (amount > 0 ? Colors.red : colorScheme.onSurface)
// //                 : colorScheme.onSurface,
// //           ),
// //         ),
// //       ],
// //     );
// //   }

// //   Widget _buildUsageBar(BuildContext context, {required double used}) {
// //     final theme = Theme.of(context);
// //     final colorScheme = theme.colorScheme;
// //     final usedPercent = used.clamp(0.0, 1.0);

// //     return Column(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       children: [
// //         Row(
// //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //           children: [
// //             Text(
// //               'Credit Usage',
// //               style: theme.textTheme.bodySmall?.copyWith(
// //                 color: colorScheme.onSurfaceVariant,
// //               ),
// //             ),
// //             Text(
// //               '${(usedPercent * 100).toStringAsFixed(1)}%',
// //               style: theme.textTheme.bodySmall?.copyWith(
// //                 fontWeight: FontWeight.w600,
// //               ),
// //             ),
// //           ],
// //         ),
// //         const SizedBox(height: 4),
// //         LinearProgressIndicator(
// //           value: usedPercent,
// //           backgroundColor: colorScheme.surfaceVariant,
// //           valueColor: AlwaysStoppedAnimation<Color>(
// //             usedPercent > 0.8
// //                 ? Colors.red
// //                 : usedPercent > 0.5
// //                     ? Colors.orange
// //                     : colorScheme.primary,
// //           ),
// //           minHeight: 8,
// //           borderRadius: BorderRadius.circular(4),
// //         ),
// //       ],
// //     );
// //   }

// //   Widget _buildFeatureToggle(
// //     BuildContext context,
// //     String label,
// //     bool value,
// //   ) {
// //     final theme = Theme.of(context);
// //     final colorScheme = theme.colorScheme;

// //     return Row(
// //       mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //       children: [
// //         Text(
// //           label,
// //           style: theme.textTheme.bodyMedium,
// //         ),
// //         Container(
// //           padding: const EdgeInsets.symmetric(
// //             horizontal: 12,
// //             vertical: 4,
// //           ),
// //           decoration: BoxDecoration(
// //             color: value ? colorScheme.primary : colorScheme.surfaceVariant,
// //             borderRadius: BorderRadius.circular(12),
// //           ),
// //           child: Text(
// //             value ? 'Enabled' : 'Disabled',
// //             style: theme.textTheme.labelSmall?.copyWith(
// //               color: value ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
// //               fontWeight: FontWeight.w600,
// //             ),
// //           ),
// //         ),
// //       ],
// //     );
// //   }

// //   Widget _buildActionButtons(
// //     BuildContext context,
// //     CardModel card,
// //     bool isStaff,
// //     bool isLoading,
// //   ) {
// //     final theme = Theme.of(context);

// //     // Determine visible actions based on card status and user role
// //     final List<Widget> buttons = [];

// //     // Status-based actions
// //     if (card.status == CardStatus.active) {
// //       buttons.add(
// //         Expanded(
// //           child: CustomButton(
// //             text: 'Block Card',
// //             onPressed: isLoading ? null : _handleBlockCard,
// //             variant: ButtonVariant.outlined,
// //             icon: const Icon(Icons.block, size: 18),
// //           ),
// //         ),
// //       );
// //     } else if (card.status == CardStatus.blocked && isStaff) {
// //       buttons.add(
// //         Expanded(
// //           child: CustomButton(
// //             text: 'Unblock Card',
// //             onPressed: isLoading ? null : _handleUnblockCard,
// //             variant: ButtonVariant.primary,
// //             icon: const Icon(Icons.lock_open, size: 18),
// //           ),
// //         ),
// //       );
// //     } else if (card.status == CardStatus.inactive) {
// //       buttons.add(
// //         Expanded(
// //           child: CustomButton(
// //             text: 'Activate Card',
// //             onPressed: isLoading ? null : _handleActivateCard,
// //             variant: ButtonVariant.primary,
// //             icon: const Icon(Icons.check_circle_outline, size: 18),
// //           ),
// //         ),
// //       );
// //     }

// //     // Common actions
// //     buttons.add(
// //       Expanded(
// //         child: CustomButton(
// //           text: 'Change PIN',
// //           onPressed: isLoading ? null : _navigateToPinManagement,
// //           variant: ButtonVariant.outlined,
// //           icon: const Icon(Icons.pin_outlined, size: 18),
// //         ),
// //       ),
// //     );

// //     buttons.add(
// //       Expanded(
// //         child: CustomButton(
// //           text: 'Controls',
// //           onPressed: isLoading ? null : _navigateToCardControls,
// //           variant: ButtonVariant.text,
// //           icon: const Icon(Icons.tune, size: 18),
// //         ),
// //       ),
// //     );

// //     return Row(
// //       children: buttons.map((button) {
// //         return Padding(
// //           padding: const EdgeInsets.symmetric(horizontal: 4),
// //           child: button,
// //         );
// //       }).toList(),
// //     );
// //   }

// //   String _formatDate(DateTime date) {
// //     return '${date.day}/${date.month}/${date.year}';
// //   }
// // }

// // // Helper extension for CardModel
// // extension CardModelExtension on CardModel {
// //   String get cvvPlaceholder {
// //     // CVV is not stored in the model for security
// //     // This is just a placeholder for the UI
// //     return '***';
// //   }

// //   String get displayName {
// //     switch (cardType) {
// //       case CardType.debitCard:
// //         return 'Debit Card';
// //       case CardType.creditCard:
// //         return 'Credit Card';
// //       case CardType.prepaidCard:
// //         return 'Prepaid Card';
// //       default:
// //         return 'Card';
// //     }
// //   }
// // }
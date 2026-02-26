import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vantedge/core/theme/app_text_styles.dart';
// import 'package:vantedge/core/widgets/custom_button.dart';
// import 'package:vantedge/core/widgets/error_state.dart'; // ✅ CORRECT IMPORT
import 'package:vantedge/core/widgets/loading_indicator.dart';
import 'package:vantedge/features/auth/domain/entities/user_role.dart';
import 'package:vantedge/features/auth/presentation/providers/auth_provider.dart';
import 'package:vantedge/features/cards/data/models/card_enums.dart';
import 'package:vantedge/features/cards/data/models/card_requests.dart';
import 'package:vantedge/features/cards/presentation/providers/card_provider.dart';
import 'package:vantedge/features/cards/presentation/widgets/card_status_badge.dart';
import 'package:vantedge/features/cards/presentation/widgets/limit_slider.dart';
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

class CardControlsScreen extends StatefulWidget {
  final int cardId;

  const CardControlsScreen({super.key, required this.cardId});

  @override
  State<CardControlsScreen> createState() => _CardControlsScreenState();
}

class _CardControlsScreenState extends State<CardControlsScreen> {
  bool _isUpdatingLimit = false;
  bool _isCancelling = false;
  double _selectedLimit = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final card = context.read<CardProvider>().selectedCard;
      if (card == null || card.id != widget.cardId) {
        context.read<CardProvider>().fetchCardById(widget.cardId);
      } else {
        setState(() {
          _selectedLimit = card.creditLimit ?? 0;
        });
      }
    });
  }

  bool _isStaffRole(UserRole? role) {
    return role == UserRole.admin ||
        role == UserRole.superAdmin ||
        role == UserRole.branchManager ||
        role == UserRole.cardOfficer;
  }

  Future<void> _refreshCard() async {
    await context.read<CardProvider>().fetchCardById(widget.cardId);
    final card = context.read<CardProvider>().selectedCard;
    if (card != null) {
      setState(() {
        _selectedLimit = card.creditLimit ?? 0;
      });
    }
  }

  Future<void> _handleUpdateLimit() async {
    if (_selectedLimit <= 0 || _selectedLimit > 1000000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Credit limit must be between 1 and 1,000,000'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update Credit Limit'),
        content: Text(
          'Are you sure you want to update the credit limit to ৳${_selectedLimit.toStringAsFixed(0)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() => _isUpdatingLimit = true);

      try {
        final request = CardLimitUpdate(creditLimit: _selectedLimit);
        await context.read<CardProvider>().updateLimit(widget.cardId, request);

        if (mounted && context.read<CardProvider>().errorMessage == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Credit limit updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to update limit: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isUpdatingLimit = false);
      }
    }
  }

  Future<void> _handleCancelCard() async {
    final reasonController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Card'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Are you sure you want to cancel this card? This action cannot be undone.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              'Once cancelled, the card will be permanently deactivated '
              'and cannot be used for any transactions.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason for cancellation',
                hintText: 'e.g., Lost, Stolen, Replacement',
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
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Cancel Card'),
          ),
        ],
      ),
    );

    if (result == true && mounted) {
      setState(() => _isCancelling = true);

      try {
        await context.read<CardProvider>().cancelCard(
          widget.cardId,
          reasonController.text.trim(),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Card cancelled successfully'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to cancel card: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isCancelling = false);
      }
    }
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
        title: const Text('Card Controls'),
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
              child: _ErrorDisplay(
                message: provider.errorMessage ?? 'Failed to load card details',
                onRetry: _refreshCard,
              ),
            );
          }

          final card = provider.selectedCard;
          if (card == null || card.id != widget.cardId) {
            return const Center(child: Text('Card not found'));
          }

          final isCreditCard = card.isCredit;

          return RefreshIndicator(
            onRefresh: _refreshCard,
            color: colorScheme.primary,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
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
                                    card.cardHolderName?.toUpperCase() ??
                                        '----',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    card.maskedDisplay,
                                    style: AppTextStyles.accountNumber,
                                  ),
                                ],
                              ),
                            ),
                            CardStatusBadge(status: card.status),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Expires: ${card.expiryDate != null ? _formatExpiry(card.expiryDate!) : '--/--'}',
                          style: theme.textTheme.bodySmall,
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
                            Icon(
                              Icons.settings_remote,
                              size: 20,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Channel Settings',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'These settings control where and how your card can be used.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        SwitchListTile(
                          title: const Text('Online Purchases'),
                          subtitle: const Text(
                            'Enable transactions on websites and apps',
                          ),
                          value: card.isOnlinePurchaseEnabled ?? false,
                          onChanged: null,
                          secondary: Icon(
                            Icons.shopping_cart_outlined,
                            color: (card.isOnlinePurchaseEnabled ?? false)
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
                          activeThumbColor: colorScheme.primary,
                        ),
                        SwitchListTile(
                          title: const Text('International Usage'),
                          subtitle: const Text(
                            'Allow transactions outside your country',
                          ),
                          value: card.isInternational ?? false,
                          onChanged: null,
                          secondary: Icon(
                            Icons.public,
                            color: (card.isInternational ?? false)
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
                          activeThumbColor: colorScheme.primary,
                        ),
                        SwitchListTile(
                          title: const Text('Contactless Payments'),
                          subtitle: const Text('Tap to pay at terminals'),
                          value: card.isContactless ?? false,
                          onChanged: null,
                          secondary: Icon(
                            Icons.contactless,
                            color: (card.isContactless ?? false)
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
                          activeThumbColor: colorScheme.primary,
                        ),
                        const Divider(),
                        // ✅ FIXED: Replaced infoContainer with primaryContainer
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer.withOpacity(
                              0.5,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 20,
                                // ✅ FIXED: Replaced onInfoContainer with onPrimaryContainer
                                color: colorScheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isStaff
                                      ? 'To change channel settings, use the status update endpoint or contact your system administrator.'
                                      : 'To change these settings, please contact your branch or customer support.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    // ✅ FIXED: Replaced onInfoContainer with onPrimaryContainer
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (isStaff && isCreditCard) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.trending_up,
                                size: 20,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Credit Limit Management',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Current Limit',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '৳ ${(card.creditLimit ?? 0).toStringAsFixed(0)}',
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Available',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '৳ ${(card.availableLimit ?? 0).toStringAsFixed(0)}',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(color: Colors.green),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if ((card.outstandingBalance ?? 0) > 0)
                            Container(
                              padding: const EdgeInsets.all(8),
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.amber.shade200,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.warning_amber,
                                    color: Colors.amber.shade800,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Outstanding balance: ৳${(card.outstandingBalance ?? 0).toStringAsFixed(2)}. New limit cannot be less than this amount.',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: Colors.amber.shade800,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          LimitSlider(
                            value: _selectedLimit,
                            min: (card.outstandingBalance ?? 0).clamp(
                              0,
                              1000000,
                            ),
                            max: 1000000,
                            label: 'Adjust Credit Limit',
                            onChanged: (value) {
                              setState(() {
                                _selectedLimit = value;
                              });
                            },
                            enabled:
                                !_isUpdatingLimit &&
                                card.status == CardStatus.active,
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _buildPresetChip(50000, '50k'),
                              _buildPresetChip(100000, '100k'),
                              _buildPresetChip(250000, '250k'),
                              _buildPresetChip(500000, '500k'),
                              _buildPresetChip(750000, '750k'),
                              _buildPresetChip(1000000, '1M'),
                            ],
                          ),
                          const SizedBox(height: 16),
                          CustomButton(
                            text: 'Update Credit Limit',
                            onPressed: _handleUpdateLimit,
                            isLoading: _isUpdatingLimit,
                            variant: ButtonVariant.primary,
                            icon: const Icon(Icons.save),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (isStaff && card.status != CardStatus.cancelled) ...[
                  Card(
                    color: Colors.red.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.warning, color: Colors.red.shade700),
                              const SizedBox(width: 8),
                              Text(
                                'Danger Zone',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: Colors.red.shade700,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Once you cancel a card, it will be permanently deactivated and cannot be used again.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.red.shade700,
                            ),
                          ),
                          const SizedBox(height: 16),
                          CustomButton(
                            text: 'Cancel Card',
                            onPressed: card.status == CardStatus.cancelled
                                ? null
                                : _handleCancelCard,
                            isLoading: _isCancelling,
                            variant: ButtonVariant.outlined,
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (card.status == CardStatus.cancelled)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.cancel_outlined,
                          size: 48,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'This card has been cancelled',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.grey.shade700,
                          ),
                        ),
                        if (card.blockReason != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Reason: ${card.blockReason}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey.shade600,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPresetChip(double value, String label) {
    return LimitPresetChip(
      value: value,
      label: label,
      isSelected: _selectedLimit == value,
      onTap: () {
        setState(() {
          _selectedLimit = value;
        });
      },
    );
  }

  String _formatExpiry(DateTime date) {
    return '${date.month.toString().padLeft(2, '0')}/${date.year.toString().substring(2)}';
  }
}


// Add this at the bottom of the file or in a separate file
class _ErrorDisplay extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorDisplay({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load card details',
              style: theme.textTheme.titleLarge?.copyWith(
                color: colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:vantedge/core/constants/app_constants.dart';
// import 'package:vantedge/core/exceptions/api_exceptions.dart';
// import 'package:vantedge/core/theme/app_colors.dart';
// import 'package:vantedge/core/theme/app_text_styles.dart';
// import 'package:vantedge/features/cards/data/models/card_enums.dart';
// import 'package:vantedge/features/cards/data/models/card_requests.dart';
// import 'package:vantedge/shared/widgets/custom_button.dart';
// import 'package:vantedge/core/widgets/error_state.dart';
// import 'package:vantedge/core/widgets/loading_indicator.dart';
// import 'package:vantedge/features/auth/domain/entities/user_role.dart';
// import 'package:vantedge/features/auth/presentation/providers/auth_provider.dart';
// import 'package:vantedge/features/cards/presentation/providers/card_provider.dart';
// import 'package:vantedge/features/cards/presentation/widgets/card_status_badge.dart';
// import 'package:vantedge/features/cards/presentation/widgets/limit_slider.dart';

// class CardControlsScreen extends StatefulWidget {
//   final int cardId;

//   const CardControlsScreen({
//     super.key,
//     required this.cardId,
//   });

//   @override
//   State<CardControlsScreen> createState() => _CardControlsScreenState();
// }

// class _CardControlsScreenState extends State<CardControlsScreen> {
//   bool _isUpdatingLimit = false;
//   bool _isCancelling = false;
//   double _selectedLimit = 0;

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       final card = context.read<CardProvider>().selectedCard;
//       if (card == null || card.id != widget.cardId) {
//         context.read<CardProvider>().fetchCardById(widget.cardId);
//       } else {
//         setState(() {
//           _selectedLimit = card.creditLimit ?? 0;
//         });
//       }
//     });
//   }

//   bool _isStaffRole(UserRole? role) {
//     return role == UserRole.admin ||
//         role == UserRole.superAdmin ||
//         role == UserRole.branchManager ||
//         role == UserRole.cardOfficer;
//   }

//   Future<void> _refreshCard() async {
//     await context.read<CardProvider>().fetchCardById(widget.cardId);
//     final card = context.read<CardProvider>().selectedCard;
//     if (card != null) {
//       setState(() {
//         _selectedLimit = card.creditLimit ?? 0;
//       });
//     }
//   }

//   Future<void> _handleUpdateLimit() async {
//     if (_selectedLimit <= 0 || _selectedLimit > 1000000) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Credit limit must be between 1 and 1,000,000'),
//           backgroundColor: Colors.orange,
//         ),
//       );
//       return;
//     }

//     final confirm = await showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Update Credit Limit'),
//         content: Text(
//           'Are you sure you want to update the credit limit to ৳${_selectedLimit.toStringAsFixed(0)}?',
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context, false),
//             child: const Text('Cancel'),
//           ),
//           FilledButton(
//             onPressed: () => Navigator.pop(context, true),
//             child: const Text('Update'),
//           ),
//         ],
//       ),
//     );

//     if (confirm == true && mounted) {
//       setState(() => _isUpdatingLimit = true);

//       try {
//         final request = CardLimitUpdate(creditLimit: _selectedLimit);
//         await context.read<CardProvider>().updateLimit(widget.cardId, request);

//         if (mounted && context.read<CardProvider>().errorMessage == null) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(
//               content: Text('Credit limit updated successfully'),
//               backgroundColor: Colors.green,
//             ),
//           );
//         }
//       } catch (e) {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text('Failed to update limit: ${e.toString()}'),
//               backgroundColor: Colors.red,
//             ),
//           );
//         }
//       } finally {
//         if (mounted) setState(() => _isUpdatingLimit = false);
//       }
//     }
//   }

//   Future<void> _handleCancelCard() async {
//     final reasonController = TextEditingController();

//     final result = await showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Cancel Card'),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             const Text(
//               'Are you sure you want to cancel this card? This action cannot be undone.',
//               style: TextStyle(fontWeight: FontWeight.bold),
//             ),
//             const SizedBox(height: 16),
//             const Text(
//               'Once cancelled, the card will be permanently deactivated '
//               'and cannot be used for any transactions.',
//             ),
//             const SizedBox(height: 16),
//             TextField(
//               controller: reasonController,
//               decoration: const InputDecoration(
//                 labelText: 'Reason for cancellation',
//                 hintText: 'e.g., Lost, Stolen, Replacement',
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
//             child: const Text('Cancel Card'),
//           ),
//         ],
//       ),
//     );

//     if (result == true && mounted) {
//       setState(() => _isCancelling = true);

//       try {
//         await context.read<CardProvider>().cancelCard(
//               widget.cardId,
//               reasonController.text.trim(),
//             );

//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(
//               content: Text('Card cancelled successfully'),
//               backgroundColor: Colors.green,
//             ),
//           );
//           Navigator.pop(context);
//         }
//       } catch (e) {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text('Failed to cancel card: ${e.toString()}'),
//               backgroundColor: Colors.red,
//             ),
//           );
//         }
//       } finally {
//         if (mounted) setState(() => _isCancelling = false);
//       }
//     }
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
//         title: const Text('Card Controls'),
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
//           if (card == null || card.id != widget.cardId) {
//             return const Center(
//               child: Text('Card not found'),
//             );
//           }

//           final isCreditCard = card.isCredit;

//           return RefreshIndicator(
//             onRefresh: _refreshCard,
//             color: colorScheme.primary,
//             child: ListView(
//               padding: const EdgeInsets.all(16),
//               children: [
//                 Card(
//                   child: Padding(
//                     padding: const EdgeInsets.all(16),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           children: [
//                             Expanded(
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     card.cardHolderName?.toUpperCase() ?? '----',
//                                     style: theme.textTheme.titleMedium,
//                                   ),
//                                   const SizedBox(height: 4),
//                                   Text(
//                                     card.maskedDisplay,
//                                     style: AppTextStyles.accountNumber,
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             CardStatusBadge(status: card.status),
//                           ],
//                         ),
//                         const SizedBox(height: 8),
//                         Text(
//                           'Expires: ${card.expiryDate != null ? _formatExpiry(card.expiryDate!) : '--/--'}',
//                           style: theme.textTheme.bodySmall,
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 Card(
//                   child: Padding(
//                     padding: const EdgeInsets.all(16),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           children: [
//                             Icon(
//                               Icons.settings_remote,
//                               size: 20,
//                               color: colorScheme.primary,
//                             ),
//                             const SizedBox(width: 8),
//                             Text(
//                               'Channel Settings',
//                               style: theme.textTheme.titleSmall?.copyWith(
//                                 fontWeight: FontWeight.w600,
//                               ),
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 8),
//                         const Text(
//                           'These settings control where and how your card can be used.',
//                           style: TextStyle(
//                             fontSize: 12,
//                             color: Colors.grey,
//                           ),
//                         ),
//                         const SizedBox(height: 16),
//                         SwitchListTile(
//                           title: const Text('Online Purchases'),
//                           subtitle: const Text('Enable transactions on websites and apps'),
//                           value: card.isOnlinePurchaseEnabled ?? false,
//                           onChanged: null,
//                           secondary: Icon(
//                             Icons.shopping_cart_outlined,
//                             color: (card.isOnlinePurchaseEnabled ?? false)
//                                 ? colorScheme.primary
//                                 : colorScheme.onSurfaceVariant,
//                           ),
//                           activeColor: colorScheme.primary,
//                         ),
//                         SwitchListTile(
//                           title: const Text('International Usage'),
//                           subtitle: const Text('Allow transactions outside your country'),
//                           value: card.isInternational ?? false,
//                           onChanged: null,
//                           secondary: Icon(
//                             Icons.public,
//                             color: (card.isInternational ?? false)
//                                 ? colorScheme.primary
//                                 : colorScheme.onSurfaceVariant,
//                           ),
//                           activeColor: colorScheme.primary,
//                         ),
//                         SwitchListTile(
//                           title: const Text('Contactless Payments'),
//                           subtitle: const Text('Tap to pay at terminals'),
//                           value: card.isContactless ?? false,
//                           onChanged: null,
//                           secondary: Icon(
//                             Icons.contactless,
//                             color: (card.isContactless ?? false)
//                                 ? colorScheme.primary
//                                 : colorScheme.onSurfaceVariant,
//                           ),
//                           activeColor: colorScheme.primary,
//                         ),
//                         const Divider(),
//                         Container(
//                           padding: const EdgeInsets.all(12),
//                           decoration: BoxDecoration(
//                             color: colorScheme.infoContainer,
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           child: Row(
//                             children: [
//                               Icon(
//                                 Icons.info_outline,
//                                 size: 20,
//                                 color: colorScheme.onInfoContainer,
//                               ),
//                               const SizedBox(width: 8),
//                               Expanded(
//                                 child: Text(
//                                   isStaff
//                                       ? 'To change channel settings, use the status update endpoint or contact your system administrator.'
//                                       : 'To change these settings, please contact your branch or customer support.',
//                                   style: theme.textTheme.bodySmall?.copyWith(
//                                     color: colorScheme.onInfoContainer,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 if (isStaff && isCreditCard) ...[
//                   Card(
//                     child: Padding(
//                       padding: const EdgeInsets.all(16),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Row(
//                             children: [
//                               Icon(
//                                 Icons.trending_up,
//                                 size: 20,
//                                 color: colorScheme.primary,
//                               ),
//                               const SizedBox(width: 8),
//                               Text(
//                                 'Credit Limit Management',
//                                 style: theme.textTheme.titleSmall?.copyWith(
//                                   fontWeight: FontWeight.w600,
//                                 ),
//                               ),
//                             ],
//                           ),
//                           const SizedBox(height: 16),
//                           Row(
//                             children: [
//                               Expanded(
//                                 child: Column(
//                                   crossAxisAlignment: CrossAxisAlignment.start,
//                                   children: [
//                                     Text(
//                                       'Current Limit',
//                                       style: theme.textTheme.bodySmall,
//                                     ),
//                                     const SizedBox(height: 4),
//                                     Text(
//                                       '৳ ${(card.creditLimit ?? 0).toStringAsFixed(0)}',
//                                       style: theme.textTheme.titleLarge?.copyWith(
//                                         fontWeight: FontWeight.bold,
//                                       ),
//                                     ),
//                                   ],
//                                 ),
//                               ),
//                               Expanded(
//                                 child: Column(
//                                   crossAxisAlignment: CrossAxisAlignment.start,
//                                   children: [
//                                     Text(
//                                       'Available',
//                                       style: theme.textTheme.bodySmall,
//                                     ),
//                                     const SizedBox(height: 4),
//                                     Text(
//                                       '৳ ${(card.availableLimit ?? 0).toStringAsFixed(0)}',
//                                       style: theme.textTheme.titleMedium?.copyWith(
//                                         color: Colors.green,
//                                       ),
//                                     ),
//                                   ],
//                                 ),
//                               ),
//                             ],
//                           ),
//                           const SizedBox(height: 16),
//                           if ((card.outstandingBalance ?? 0) > 0)
//                             Container(
//                               padding: const EdgeInsets.all(8),
//                               margin: const EdgeInsets.only(bottom: 16),
//                               decoration: BoxDecoration(
//                                 color: Colors.amber.shade50,
//                                 borderRadius: BorderRadius.circular(8),
//                                 border: Border.all(color: Colors.amber.shade200),
//                               ),
//                               child: Row(
//                                 children: [
//                                   Icon(
//                                     Icons.warning_amber,
//                                     color: Colors.amber.shade800,
//                                     size: 20,
//                                   ),
//                                   const SizedBox(width: 8),
//                                   Expanded(
//                                     child: Text(
//                                       'Outstanding balance: ৳${(card.outstandingBalance ?? 0).toStringAsFixed(2)}. New limit cannot be less than this amount.',
//                                       style: theme.textTheme.bodySmall?.copyWith(
//                                         color: Colors.amber.shade800,
//                                       ),
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           LimitSlider(
//                             value: _selectedLimit,
//                             min: (card.outstandingBalance ?? 0).clamp(0, 1000000),
//                             max: 1000000,
//                             label: 'Adjust Credit Limit',
//                             onChanged: (value) {
//                               setState(() {
//                                 _selectedLimit = value;
//                               });
//                             },
//                             enabled: !_isUpdatingLimit && card.status == CardStatus.active,
//                           ),
//                           const SizedBox(height: 16),
//                           Wrap(
//                             spacing: 8,
//                             runSpacing: 8,
//                             children: [
//                               _buildPresetChip(50000, '50k'),
//                               _buildPresetChip(100000, '100k'),
//                               _buildPresetChip(250000, '250k'),
//                               _buildPresetChip(500000, '500k'),
//                               _buildPresetChip(750000, '750k'),
//                               _buildPresetChip(1000000, '1M'),
//                             ],
//                           ),
//                           const SizedBox(height: 16),
//                           CustomButton(
//                             text: 'Update Credit Limit',
//                             onPressed: _handleUpdateLimit,
//                             isLoading: _isUpdatingLimit,
//                             variant: ButtonVariant.primary,
//                             icon: const Icon(Icons.save),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 16),
//                 ],
//                 if (isStaff && card.status != CardStatus.cancelled) ...[
//                   Card(
//                     color: Colors.red.shade50,
//                     child: Padding(
//                       padding: const EdgeInsets.all(16),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Row(
//                             children: [
//                               Icon(
//                                 Icons.warning,
//                                 color: Colors.red.shade700,
//                               ),
//                               const SizedBox(width: 8),
//                               Text(
//                                 'Danger Zone',
//                                 style: theme.textTheme.titleSmall?.copyWith(
//                                   color: Colors.red.shade700,
//                                   fontWeight: FontWeight.w600,
//                                 ),
//                               ),
//                             ],
//                           ),
//                           const SizedBox(height: 8),
//                           Text(
//                             'Once you cancel a card, it will be permanently deactivated and cannot be used again.',
//                             style: theme.textTheme.bodySmall?.copyWith(
//                               color: Colors.red.shade700,
//                             ),
//                           ),
//                           const SizedBox(height: 16),
//                           CustomButton(
//                             text: 'Cancel Card',
//                             onPressed: card.status == CardStatus.cancelled
//                                 ? null
//                                 : _handleCancelCard,
//                             isLoading: _isCancelling,
//                             variant: ButtonVariant.outlined,
//                             icon: const Icon(Icons.delete_outline),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ],
//                 if (card.status == CardStatus.cancelled)
//                   Container(
//                     padding: const EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       color: Colors.grey.shade100,
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Column(
//                       children: [
//                         Icon(
//                           Icons.cancel_outlined,
//                           size: 48,
//                           color: Colors.grey.shade600,
//                         ),
//                         const SizedBox(height: 8),
//                         Text(
//                           'This card has been cancelled',
//                           style: theme.textTheme.titleMedium?.copyWith(
//                             color: Colors.grey.shade700,
//                           ),
//                         ),
//                         if (card.blockReason != null) ...[
//                           const SizedBox(height: 4),
//                           Text(
//                             'Reason: ${card.blockReason}',
//                             style: theme.textTheme.bodySmall?.copyWith(
//                               color: Colors.grey.shade600,
//                               fontStyle: FontStyle.italic,
//                             ),
//                           ),
//                         ],
//                       ],
//                     ),
//                   ),
//               ],
//             ),
//           );
//         },
//       ),
//     );
//   }

//   Widget _buildPresetChip(double value, String label) {
//     return LimitPresetChip(
//       value: value,
//       label: label,
//       isSelected: _selectedLimit == value,
//       onTap: () {
//         setState(() {
//           _selectedLimit = value;
//         });
//       },
//     );
//   }

//   String _formatExpiry(DateTime date) {
//     return '${date.month.toString().padLeft(2, '0')}/${date.year.toString().substring(2)}';
//   }
// }


// // import 'package:flutter/material.dart';
// // import 'package:provider/provider.dart';
// // import 'package:vantedge/core/constants/app_constants.dart';
// // import 'package:vantedge/core/exceptions/api_exceptions.dart';
// // import 'package:vantedge/core/theme/app_colors.dart';
// // import 'package:vantedge/core/widgets/custom_button.dart';
// // import 'package:vantedge/core/widgets/error_state.dart';
// // import 'package:vantedge/core/widgets/loading_indicator.dart';
// // import 'package:vantedge/features/auth/domain/entities/user_role.dart';
// // import 'package:vantedge/features/auth/presentation/providers/auth_provider.dart';
// // import 'package:vantedge/features/cards/presentation/providers/card_provider.dart';
// // import 'package:vantedge/features/cards/presentation/widgets/card_status_badge.dart';
// // import 'package:vantedge/features/cards/presentation/widgets/limit_slider.dart';

// // class CardControlsScreen extends StatefulWidget {
// //   final int cardId;

// //   const CardControlsScreen({
// //     super.key,
// //     required this.cardId,
// //   });

// //   @override
// //   State<CardControlsScreen> createState() => _CardControlsScreenState();
// // }

// // class _CardControlsScreenState extends State<CardControlsScreen> {
// //   bool _isUpdatingLimit = false;
// //   bool _isCancelling = false;
// //   double _selectedLimit = 0;

// //   @override
// //   void initState() {
// //     super.initState();
// //     WidgetsBinding.instance.addPostFrameCallback((_) {
// //       final card = context.read<CardProvider>().selectedCard;
// //       if (card == null || card.id != widget.cardId) {
// //         context.read<CardProvider>().fetchCardById(widget.cardId);
// //       } else {
// //         // Initialize slider with current credit limit
// //         setState(() {
// //           _selectedLimit = card.creditLimit ?? 0;
// //         });
// //       }
// //     });
// //   }

// //   bool _isStaffRole(UserRole? role) {
// //     return role == UserRole.admin ||
// //         role == UserRole.superAdmin ||
// //         role == UserRole.branchManager ||
// //         role == UserRole.cardOfficer;
// //   }

// //   Future<void> _refreshCard() async {
// //     await context.read<CardProvider>().fetchCardById(widget.cardId);
// //     final card = context.read<CardProvider>().selectedCard;
// //     if (card != null) {
// //       setState(() {
// //         _selectedLimit = card.creditLimit ?? 0;
// //       });
// //     }
// //   }

// //   Future<void> _handleUpdateLimit() async {
// //     if (_selectedLimit <= 0 || _selectedLimit > 1000000) {
// //       ScaffoldMessenger.of(context).showSnackBar(
// //         const SnackBar(
// //           content: Text('Credit limit must be between 1 and 1,000,000'),
// //           backgroundColor: Colors.orange,
// //         ),
// //       );
// //       return;
// //     }

// //     final confirm = await showDialog<bool>(
// //       context: context,
// //       builder: (context) => AlertDialog(
// //         title: const Text('Update Credit Limit'),
// //         content: Text(
// //           'Are you sure you want to update the credit limit to ৳${_selectedLimit.toStringAsFixed(0)}?',
// //         ),
// //         actions: [
// //           TextButton(
// //             onPressed: () => Navigator.pop(context, false),
// //             child: const Text('Cancel'),
// //           ),
// //           FilledButton(
// //             onPressed: () => Navigator.pop(context, true),
// //             child: const Text('Update'),
// //           ),
// //         ],
// //       ),
// //     );

// //     if (confirm == true && mounted) {
// //       setState(() => _isUpdatingLimit = true);

// //       try {
// //         final request = CardLimitUpdate(creditLimit: _selectedLimit);
// //         await context.read<CardProvider>().updateLimit(widget.cardId, request);

// //         if (mounted && context.read<CardProvider>().errorMessage == null) {
// //           ScaffoldMessenger.of(context).showSnackBar(
// //             const SnackBar(
// //               content: Text('Credit limit updated successfully'),
// //               backgroundColor: Colors.green,
// //             ),
// //           );
// //         }
// //       } catch (e) {
// //         if (mounted) {
// //           ScaffoldMessenger.of(context).showSnackBar(
// //             SnackBar(
// //               content: Text('Failed to update limit: ${e.toString()}'),
// //               backgroundColor: Colors.red,
// //             ),
// //           );
// //         }
// //       } finally {
// //         if (mounted) {
// //           setState(() => _isUpdatingLimit = false);
// //         }
// //       }
// //     }
// //   }

// //   Future<void> _handleCancelCard() async {
// //     final reasonController = TextEditingController();

// //     final result = await showDialog<bool>(
// //       context: context,
// //       builder: (context) => AlertDialog(
// //         title: const Text('Cancel Card'),
// //         content: Column(
// //           mainAxisSize: MainAxisSize.min,
// //           children: [
// //             const Text(
// //               'Are you sure you want to cancel this card? This action cannot be undone.',
// //               style: TextStyle(fontWeight: FontWeight.bold),
// //             ),
// //             const SizedBox(height: 16),
// //             const Text(
// //               'Once cancelled, the card will be permanently deactivated '
// //               'and cannot be used for any transactions.',
// //             ),
// //             const SizedBox(height: 16),
// //             TextField(
// //               controller: reasonController,
// //               decoration: const InputDecoration(
// //                 labelText: 'Reason for cancellation',
// //                 hintText: 'e.g., Lost, Stolen, Replacement',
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
// //             child: const Text('Cancel Card'),
// //           ),
// //         ],
// //       ),
// //     );

// //     if (result == true && mounted) {
// //       setState(() => _isCancelling = true);

// //       try {
// //         await context.read<CardProvider>().cancelCard(
// //               widget.cardId,
// //               reasonController.text.trim(),
// //             );

// //         if (mounted) {
// //           ScaffoldMessenger.of(context).showSnackBar(
// //             const SnackBar(
// //               content: Text('Card cancelled successfully'),
// //               backgroundColor: Colors.green,
// //             ),
// //           );
// //           Navigator.pop(context); // Return to card list after cancellation
// //         }
// //       } catch (e) {
// //         if (mounted) {
// //           ScaffoldMessenger.of(context).showSnackBar(
// //             SnackBar(
// //               content: Text('Failed to cancel card: ${e.toString()}'),
// //               backgroundColor: Colors.red,
// //             ),
// //           );
// //         }
// //       } finally {
// //         if (mounted) {
// //           setState(() => _isCancelling = false);
// //         }
// //       }
// //     }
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
// //         title: const Text('Card Controls'),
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
// //           if (card == null || card.id != widget.cardId) {
// //             return const Center(
// //               child: Text('Card not found'),
// //             );
// //           }

// //           final isCreditCard = card.isCredit;

// //           return RefreshIndicator(
// //             onRefresh: _refreshCard,
// //             color: colorScheme.primary,
// //             child: ListView(
// //               padding: const EdgeInsets.all(16),
// //               children: [
// //                 // Card summary
// //                 Card(
// //                   child: Padding(
// //                     padding: const EdgeInsets.all(16),
// //                     child: Column(
// //                       crossAxisAlignment: CrossAxisAlignment.start,
// //                       children: [
// //                         Row(
// //                           children: [
// //                             Expanded(
// //                               child: Column(
// //                                 crossAxisAlignment: CrossAxisAlignment.start,
// //                                 children: [
// //                                   Text(
// //                                     card.cardHolderName?.toUpperCase() ?? '----',
// //                                     style: theme.textTheme.titleMedium,
// //                                   ),
// //                                   const SizedBox(height: 4),
// //                                   Text(
// //                                     card.maskedDisplay,
// //                                     style: AppTextStyles.accountNumber,
// //                                   ),
// //                                 ],
// //                               ),
// //                             ),
// //                             CardStatusBadge(status: card.status),
// //                           ],
// //                         ),
// //                         const SizedBox(height: 8),
// //                         Text(
// //                           'Expires: ${card.expiryDate != null ? _formatExpiry(card.expiryDate!) : '--/--'}',
// //                           style: theme.textTheme.bodySmall,
// //                         ),
// //                       ],
// //                     ),
// //                   ),
// //                 ),

// //                 const SizedBox(height: 16),

// //                 // Section 1: Channel Settings (display-only for customers)
// //                 Card(
// //                   child: Padding(
// //                     padding: const EdgeInsets.all(16),
// //                     child: Column(
// //                       crossAxisAlignment: CrossAxisAlignment.start,
// //                       children: [
// //                         Row(
// //                           children: [
// //                             Icon(
// //                               Icons.settings_remote,
// //                               size: 20,
// //                               color: colorScheme.primary,
// //                             ),
// //                             const SizedBox(width: 8),
// //                             Text(
// //                               'Channel Settings',
// //                               style: theme.textTheme.titleSmall?.copyWith(
// //                                 fontWeight: FontWeight.w600,
// //                               ),
// //                             ),
// //                           ],
// //                         ),
// //                         const SizedBox(height: 8),
// //                         const Text(
// //                           'These settings control where and how your card can be used.',
// //                           style: TextStyle(
// //                             fontSize: 12,
// //                             color: Colors.grey,
// //                           ),
// //                         ),
// //                         const SizedBox(height: 16),

// //                         // Online Purchase Toggle
// //                         SwitchListTile(
// //                           title: const Text('Online Purchases'),
// //                           subtitle: const Text('Enable transactions on websites and apps'),
// //                           value: card.isOnlinePurchaseEnabled ?? false,
// //                           onChanged: null, // Disabled for all users
// //                           secondary: Icon(
// //                             Icons.shopping_cart_outlined,
// //                             color: (card.isOnlinePurchaseEnabled ?? false)
// //                                 ? colorScheme.primary
// //                                 : colorScheme.onSurfaceVariant,
// //                           ),
// //                           activeColor: colorScheme.primary,
// //                         ),

// //                         // International Toggle
// //                         SwitchListTile(
// //                           title: const Text('International Usage'),
// //                           subtitle: const Text('Allow transactions outside your country'),
// //                           value: card.isInternational ?? false,
// //                           onChanged: null, // Disabled for all users
// //                           secondary: Icon(
// //                             Icons.public,
// //                             color: (card.isInternational ?? false)
// //                                 ? colorScheme.primary
// //                                 : colorScheme.onSurfaceVariant,
// //                           ),
// //                           activeColor: colorScheme.primary,
// //                         ),

// //                         // Contactless Toggle
// //                         SwitchListTile(
// //                           title: const Text('Contactless Payments'),
// //                           subtitle: const Text('Tap to pay at terminals'),
// //                           value: card.isContactless ?? false,
// //                           onChanged: null, // Disabled for all users
// //                           secondary: Icon(
// //                             Icons.contactless,
// //                             color: (card.isContactless ?? false)
// //                                 ? colorScheme.primary
// //                                 : colorScheme.onSurfaceVariant,
// //                           ),
// //                           activeColor: colorScheme.primary,
// //                         ),

// //                         const Divider(),

// //                         // Note for customers
// //                         Container(
// //                           padding: const EdgeInsets.all(12),
// //                           decoration: BoxDecoration(
// //                             color: colorScheme.infoContainer,
// //                             borderRadius: BorderRadius.circular(8),
// //                           ),
// //                           child: Row(
// //                             children: [
// //                               Icon(
// //                                 Icons.info_outline,
// //                                 size: 20,
// //                                 color: colorScheme.onInfoContainer,
// //                               ),
// //                               const SizedBox(width: 8),
// //                               Expanded(
// //                                 child: Text(
// //                                   isStaff
// //                                       ? 'To change channel settings, use the status update endpoint or contact your system administrator.'
// //                                       : 'To change these settings, please contact your branch or customer support.',
// //                                   style: theme.textTheme.bodySmall?.copyWith(
// //                                     color: colorScheme.onInfoContainer,
// //                                   ),
// //                                 ),
// //                               ),
// //                             ],
// //                           ),
// //                         ),
// //                       ],
// //                     ),
// //                   ),
// //                 ),

// //                 const SizedBox(height: 16),

// //                 // Section 2: Credit Limit (staff only, credit cards only)
// //                 if (isStaff && isCreditCard) ...[
// //                   Card(
// //                     child: Padding(
// //                       padding: const EdgeInsets.all(16),
// //                       child: Column(
// //                         crossAxisAlignment: CrossAxisAlignment.start,
// //                         children: [
// //                           Row(
// //                             children: [
// //                               Icon(
// //                                 Icons.trending_up,
// //                                 size: 20,
// //                                 color: colorScheme.primary,
// //                               ),
// //                               const SizedBox(width: 8),
// //                               Text(
// //                                 'Credit Limit Management',
// //                                 style: theme.textTheme.titleSmall?.copyWith(
// //                                   fontWeight: FontWeight.w600,
// //                                 ),
// //                               ),
// //                             ],
// //                           ),
// //                           const SizedBox(height: 16),

// //                           // Current credit info
// //                           Row(
// //                             children: [
// //                               Expanded(
// //                                 child: Column(
// //                                   crossAxisAlignment: CrossAxisAlignment.start,
// //                                   children: [
// //                                     Text(
// //                                       'Current Limit',
// //                                       style: theme.textTheme.bodySmall,
// //                                     ),
// //                                     const SizedBox(height: 4),
// //                                     Text(
// //                                       '৳ ${(card.creditLimit ?? 0).toStringAsFixed(0)}',
// //                                       style: theme.textTheme.titleLarge?.copyWith(
// //                                         fontWeight: FontWeight.bold,
// //                                       ),
// //                                     ),
// //                                   ],
// //                                 ),
// //                               ),
// //                               Expanded(
// //                                 child: Column(
// //                                   crossAxisAlignment: CrossAxisAlignment.start,
// //                                   children: [
// //                                     Text(
// //                                       'Available',
// //                                       style: theme.textTheme.bodySmall,
// //                                     ),
// //                                     const SizedBox(height: 4),
// //                                     Text(
// //                                       '৳ ${(card.availableLimit ?? 0).toStringAsFixed(0)}',
// //                                       style: theme.textTheme.titleMedium?.copyWith(
// //                                         color: Colors.green,
// //                                       ),
// //                                     ),
// //                                   ],
// //                                 ),
// //                               ),
// //                             ],
// //                           ),

// //                           const SizedBox(height: 16),

// //                           // Outstanding balance warning
// //                           if ((card.outstandingBalance ?? 0) > 0)
// //                             Container(
// //                               padding: const EdgeInsets.all(8),
// //                               margin: const EdgeInsets.only(bottom: 16),
// //                               decoration: BoxDecoration(
// //                                 color: Colors.amber.shade50,
// //                                 borderRadius: BorderRadius.circular(8),
// //                                 border: Border.all(color: Colors.amber.shade200),
// //                               ),
// //                               child: Row(
// //                                 children: [
// //                                   Icon(
// //                                     Icons.warning_amber,
// //                                     color: Colors.amber.shade800,
// //                                     size: 20,
// //                                   ),
// //                                   const SizedBox(width: 8),
// //                                   Expanded(
// //                                     child: Text(
// //                                       'Outstanding balance: ৳${(card.outstandingBalance ?? 0).toStringAsFixed(2)}. New limit cannot be less than this amount.',
// //                                       style: theme.textTheme.bodySmall?.copyWith(
// //                                         color: Colors.amber.shade800,
// //                                       ),
// //                                     ),
// //                                   ),
// //                                 ],
// //                               ),
// //                             ),

// //                           // Limit slider
// //                           LimitSlider(
// //                             value: _selectedLimit,
// //                             min: (card.outstandingBalance ?? 0).clamp(0, 1000000),
// //                             max: 1000000,
// //                             label: 'Adjust Credit Limit',
// //                             onChanged: (value) {
// //                               setState(() {
// //                                 _selectedLimit = value;
// //                               });
// //                             },
// //                             enabled: !_isUpdatingLimit && card.status == CardStatus.active,
// //                           ),

// //                           const SizedBox(height: 16),

// //                           // Preset chips for quick selection
// //                           Wrap(
// //                             spacing: 8,
// //                             runSpacing: 8,
// //                             children: [
// //                               _buildPresetChip(50000, '50k'),
// //                               _buildPresetChip(100000, '100k'),
// //                               _buildPresetChip(250000, '250k'),
// //                               _buildPresetChip(500000, '500k'),
// //                               _buildPresetChip(750000, '750k'),
// //                               _buildPresetChip(1000000, '1M'),
// //                             ],
// //                           ),

// //                           const SizedBox(height: 16),

// //                           // Update button
// //                           CustomButton(
// //                             text: 'Update Credit Limit',
// //                             onPressed: _handleUpdateLimit,
// //                             isLoading: _isUpdatingLimit,
// //                             variant: ButtonVariant.primary,
// //                             icon: const Icon(Icons.save),
// //                           ),
// //                         ],
// //                       ),
// //                     ),
// //                   ),

// //                   const SizedBox(height: 16),
// //                 ],

// //                 // Section 3: Danger Zone (staff only)
// //                 if (isStaff && card.status != CardStatus.cancelled) ...[
// //                   Card(
// //                     color: Colors.red.shade50,
// //                     child: Padding(
// //                       padding: const EdgeInsets.all(16),
// //                       child: Column(
// //                         crossAxisAlignment: CrossAxisAlignment.start,
// //                         children: [
// //                           Row(
// //                             children: [
// //                               Icon(
// //                                 Icons.warning,
// //                                 color: Colors.red.shade700,
// //                               ),
// //                               const SizedBox(width: 8),
// //                               Text(
// //                                 'Danger Zone',
// //                                 style: theme.textTheme.titleSmall?.copyWith(
// //                                   color: Colors.red.shade700,
// //                                   fontWeight: FontWeight.w600,
// //                                 ),
// //                               ),
// //                             ],
// //                           ),
// //                           const SizedBox(height: 8),
// //                           Text(
// //                             'Once you cancel a card, it will be permanently deactivated and cannot be used again.',
// //                             style: theme.textTheme.bodySmall?.copyWith(
// //                               color: Colors.red.shade700,
// //                             ),
// //                           ),
// //                           const SizedBox(height: 16),
// //                           CustomButton(
// //                             text: 'Cancel Card',
// //                             onPressed: card.status == CardStatus.cancelled
// //                                 ? null
// //                                 : _handleCancelCard,
// //                             isLoading: _isCancelling,
// //                             variant: ButtonVariant.outlined,
// //                             icon: const Icon(Icons.delete_outline),
// //                           ),
// //                         ],
// //                       ),
// //                     ),
// //                   ),
// //                 ],

// //                 // If card is already cancelled
// //                 if (card.status == CardStatus.cancelled)
// //                   Container(
// //                     padding: const EdgeInsets.all(16),
// //                     decoration: BoxDecoration(
// //                       color: Colors.grey.shade100,
// //                       borderRadius: BorderRadius.circular(8),
// //                     ),
// //                     child: Column(
// //                       children: [
// //                         Icon(
// //                           Icons.cancel_outlined,
// //                           size: 48,
// //                           color: Colors.grey.shade600,
// //                         ),
// //                         const SizedBox(height: 8),
// //                         Text(
// //                           'This card has been cancelled',
// //                           style: theme.textTheme.titleMedium?.copyWith(
// //                             color: Colors.grey.shade700,
// //                           ),
// //                         ),
// //                         if (card.blockReason != null) ...[
// //                           const SizedBox(height: 4),
// //                           Text(
// //                             'Reason: ${card.blockReason}',
// //                             style: theme.textTheme.bodySmall?.copyWith(
// //                               color: Colors.grey.shade600,
// //                               fontStyle: FontStyle.italic,
// //                             ),
// //                           ),
// //                         ],
// //                       ],
// //                     ),
// //                   ),
// //               ],
// //             ),
// //           );
// //         },
// //       ),
// //     );
// //   }

// //   Widget _buildPresetChip(double value, String label) {
// //     return LimitPresetChip(
// //       value: value,
// //       label: label,
// //       isSelected: _selectedLimit == value,
// //       onTap: () {
// //         setState(() {
// //           _selectedLimit = value;
// //         });
// //       },
// //     );
// //   }

// //   String _formatExpiry(DateTime date) {
// //     return '${date.month.toString().padLeft(2, '0')}/${date.year.toString().substring(2)}';
// //   }
// // }
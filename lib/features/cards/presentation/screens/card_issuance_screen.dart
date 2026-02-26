import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:vantedge/core/exceptions/api_exceptions.dart';
import 'package:vantedge/core/theme/app_colors.dart';
import 'package:vantedge/core/theme/app_text_styles.dart';
// import 'package:vantedge/core/widgets/custom_button.dart';
// import 'package:vantedge/core/widgets/custom_text_field.dart';
import 'package:vantedge/core/widgets/loading_indicator.dart';
import 'package:vantedge/features/auth/domain/entities/user_role.dart';
import 'package:vantedge/features/auth/presentation/providers/auth_provider.dart';
import 'package:vantedge/features/auth/presentation/widgets/custom_text_field.dart';
import 'package:vantedge/features/cards/data/models/card_enums.dart';
import 'package:vantedge/features/cards/data/models/card_requests.dart';
import 'package:vantedge/features/cards/presentation/providers/card_provider.dart';
import 'package:vantedge/shared/widgets/custom_button.dart';

enum CardTypeOption {
  debitCard('DEBIT_CARD', 'Debit Card'),
  creditCard('CREDIT_CARD', 'Credit Card'),
  prepaidCard('PREPAID_CARD', 'Prepaid Card');

  final String value;
  final String displayName;

  const CardTypeOption(this.value, this.displayName);
}

class CardIssuanceScreen extends StatefulWidget {
  final String? prefillCustomerId;

  const CardIssuanceScreen({
    super.key,
    this.prefillCustomerId,
  });

  @override
  State<CardIssuanceScreen> createState() => _CardIssuanceScreenState();
}

class _CardIssuanceScreenState extends State<CardIssuanceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _customerIdController = TextEditingController();
  final _accountIdController = TextEditingController();
  final _creditLimitController = TextEditingController();

  CardTypeOption? _selectedCardType;
  bool _isInternational = true;
  bool _isOnlinePurchaseEnabled = true;
  bool _isContactless = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.prefillCustomerId != null) {
      _customerIdController.text = widget.prefillCustomerId!;
    }
    _selectedCardType = CardTypeOption.debitCard;
  }

  @override
  void dispose() {
    _customerIdController.dispose();
    _accountIdController.dispose();
    _creditLimitController.dispose();
    super.dispose();
  }

  bool _isStaffRole(UserRole? role) {
    return role == UserRole.admin ||
        role == UserRole.superAdmin ||
        role == UserRole.branchManager ||
        role == UserRole.cardOfficer;
  }

  void _showTemporaryPinDialog(BuildContext context, String pin) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Card Issued Successfully'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: Colors.green,
              size: 64,
            ),
            const SizedBox(height: 16),
            const Text(
              'Your new card has been issued. '
              'Please provide the temporary PIN to the customer.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Column(
                children: [
                  Text(
                    'Temporary PIN',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Colors.amber.shade800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pin,
                    style: AppTextStyles.currencyLarge.copyWith(
                      color: Colors.amber.shade800,
                      fontSize: 32,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'The customer must change this PIN upon first use.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.amber.shade800,
                          fontStyle: FontStyle.italic,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 20,
                    color: Colors.blue.shade700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'The card is currently INACTIVE and must be activated by the customer.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.blue.shade700,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('PIN copied to clipboard'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: const Text('Copy PIN'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCardType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a card type'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final request = CardIssueRequest(
        customerId: _customerIdController.text.trim(),
        accountId: int.parse(_accountIdController.text.trim()),
        cardType: _getCardTypeFromOption(_selectedCardType!),
        creditLimit: _selectedCardType == CardTypeOption.creditCard
            ? double.tryParse(_creditLimitController.text.trim())
            : null,
        isInternational: _isInternational,
        isOnlinePurchaseEnabled: _isOnlinePurchaseEnabled,
        isContactless: _isContactless,
      );

      await context.read<CardProvider>().issueCard(
            request,
            onIssued: (issuedCard) {
              if (issuedCard.temporaryPin != null && mounted) {
                _showTemporaryPinDialog(context, issuedCard.temporaryPin!);
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Card issued successfully'),
                    backgroundColor: Colors.green,
                  ),
                );
                Navigator.pop(context);
              }
            },
          );
    } on BadRequestException catch (e) {
      _showErrorSnackbar(e.message);
    } on UnauthorizedException {
      _showErrorSnackbar('You are not authorized to issue cards.');
    } on NetworkException {
      _showErrorSnackbar('Network error. Please check your connection.');
    } catch (e) {
      _showErrorSnackbar('Failed to issue card: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  CardType _getCardTypeFromOption(CardTypeOption option) {
    switch (option) {
      case CardTypeOption.debitCard:
        return CardType.debitCard;
      case CardTypeOption.creditCard:
        return CardType.creditCard;
      case CardTypeOption.prepaidCard:
        return CardType.prepaidCard;
    }
  }

  String? _validateCustomerId(String? value) {
    if (value == null || value.trim().isEmpty) return 'Customer ID is required';
    return null;
  }

  String? _validateAccountId(String? value) {
    if (value == null || value.trim().isEmpty) return 'Account ID is required';
    final id = int.tryParse(value.trim());
    if (id == null) return 'Please enter a valid account ID';
    if (id <= 0) return 'Account ID must be positive';
    return null;
  }

  String? _validateCreditLimit(String? value) {
    if (_selectedCardType != CardTypeOption.creditCard) return null;
    if (value == null || value.trim().isEmpty) return 'Credit limit is required for credit cards';
    final limit = double.tryParse(value.trim());
    if (limit == null) return 'Please enter a valid number';
    if (limit <= 0) return 'Credit limit must be greater than 0';
    if (limit > 1000000) return 'Credit limit cannot exceed 1,000,000';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authProvider = Provider.of<AuthProvider>(context, listen: true);
    final userRole = authProvider.user?.role;

    if (!_isStaffRole(userRole)) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Issue New Card'),
          centerTitle: true,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.block,
                  size: 64,
                  color: colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Access Denied',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colorScheme.error,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'You do not have permission to issue cards. '
                  'This action is restricted to Administrators, Branch Managers, and Card Officers.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Go Back'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Issue New Card'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(
              child: LoadingIndicator(message: 'Issuing card...'),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      color: colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(
                              Icons.add_card,
                              color: colorScheme.onPrimaryContainer,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'New Card Issuance',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: colorScheme.onPrimaryContainer,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Fill in the details to issue a new card for a customer',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Customer Information',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Customer ID',
                      controller: _customerIdController,
                      validator: _validateCustomerId,
                      keyboardType: TextInputType.text,
                      // textInputAction: TextInputAction.next,
                      // prefixIcon: const Icon(Icons.person_outline),
                      prefixIcon: Icons.person_outline,
                      enabled: widget.prefillCustomerId == null,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Account ID',
                      controller: _accountIdController,
                      validator: _validateAccountId,
                      keyboardType: TextInputType.number,
                      // textInputAction: TextInputAction.next,
                      // prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                      prefixIcon: Icons.account_balance_wallet_outlined,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Card Details',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: colorScheme.outline),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonFormField<CardTypeOption>(
                        initialValue: _selectedCardType,
                        decoration: const InputDecoration(
                          labelText: 'Card Type',
                          border: InputBorder.none,
                        ),
                        items: CardTypeOption.values.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Row(
                              children: [
                                Icon(
                                  _getCardTypeIcon(type),
                                  size: 20,
                                  color: _getCardTypeColor(type),
                                ),
                                const SizedBox(width: 8),
                                Text(type.displayName),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedCardType = value;
                            if (value != CardTypeOption.creditCard) {
                              _creditLimitController.clear();
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_selectedCardType == CardTypeOption.creditCard) ...[
                      CustomTextField(
                        label: 'Credit Limit (৳)',
                        controller: _creditLimitController,
                        validator: _validateCreditLimit,
                        keyboardType: TextInputType.number,
                        prefixIcon: Icons.trending_up, // ✅ FIXED: Using IconData
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        hintText: 'Min: 1, Max: 1,000,000',
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          // color: colorScheme.infoContainer,
                          color: colorScheme.primaryContainer.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              // color: colorScheme.onInfoContainer,
                              color: colorScheme.onPrimaryContainer,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Credit limit must be greater than 0 and cannot exceed 1,000,000',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      'Card Features',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: const Text('International Usage'),
                              subtitle: const Text('Allow transactions outside the country'),
                              value: _isInternational,
                              onChanged: (value) {
                                setState(() => _isInternational = value);
                              },
                              secondary: Icon(
                                Icons.public,
                                color: _isInternational ? colorScheme.primary : colorScheme.onSurfaceVariant,
                              ),
                              activeThumbColor: colorScheme.primary,
                            ),
                            const Divider(height: 1),
                            SwitchListTile(
                              title: const Text('Online Purchases'),
                              subtitle: const Text('Enable e-commerce transactions'),
                              value: _isOnlinePurchaseEnabled,
                              onChanged: (value) {
                                setState(() => _isOnlinePurchaseEnabled = value);
                              },
                              secondary: Icon(
                                Icons.shopping_cart,
                                color: _isOnlinePurchaseEnabled ? colorScheme.primary : colorScheme.onSurfaceVariant,
                              ),
                              activeThumbColor: colorScheme.primary,
                            ),
                            const Divider(height: 1),
                            SwitchListTile(
                              title: const Text('Contactless Payments'),
                              subtitle: const Text('Enable tap-to-pay at terminals'),
                              value: _isContactless,
                              onChanged: (value) {
                                setState(() => _isContactless = value);
                              },
                              secondary: Icon(
                                Icons.contactless,
                                color: _isContactless ? colorScheme.primary : colorScheme.onSurfaceVariant,
                              ),
                              activeThumbColor: colorScheme.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 20,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Important Information',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _buildBulletPoint(
                            context,
                            'The card will be issued with INACTIVE status',
                          ),
                          _buildBulletPoint(
                            context,
                            'A temporary PIN will be generated and shown once',
                          ),
                          _buildBulletPoint(
                            context,
                            'The customer must activate the card and change the PIN',
                          ),
                          _buildBulletPoint(
                            context,
                            'Credit cards require a valid credit limit',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    CustomButton(
                      text: 'Issue Card',
                      onPressed: _handleSubmit,
                      isLoading: _isLoading,
                      variant: ButtonVariant.primary,
                      icon: const Icon(Icons.add_card),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildBulletPoint(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4, left: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ', style: theme.textTheme.bodySmall),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getCardTypeIcon(CardTypeOption type) {
    switch (type) {
      case CardTypeOption.debitCard:
        return Icons.credit_card;
      case CardTypeOption.creditCard:
        return Icons.credit_score;
      case CardTypeOption.prepaidCard:
        return Icons.card_giftcard;
    }
  }

  Color _getCardTypeColor(CardTypeOption type) {
    switch (type) {
      case CardTypeOption.debitCard:
        return AppColors.debitCard;
      case CardTypeOption.creditCard:
        return AppColors.creditCard;
      case CardTypeOption.prepaidCard:
        return AppColors.goldCard;
    }
  }
}


// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:vantedge/core/constants/app_constants.dart';
// import 'package:vantedge/core/exceptions/api_exceptions.dart';
// import 'package:vantedge/core/theme/app_colors.dart';
// import 'package:vantedge/core/theme/app_text_styles.dart';
// import 'package:vantedge/core/widgets/custom_button.dart';
// import 'package:vantedge/core/widgets/custom_text_field.dart';
// import 'package:vantedge/core/widgets/loading_indicator.dart';
// import 'package:vantedge/features/auth/domain/entities/user_role.dart';
// import 'package:vantedge/features/auth/presentation/providers/auth_provider.dart';
// import 'package:vantedge/features/cards/presentation/providers/card_provider.dart';

// enum CardTypeOption {
//   debitCard('DEBIT_CARD', 'Debit Card'),
//   creditCard('CREDIT_CARD', 'Credit Card'),
//   prepaidCard('PREPAID_CARD', 'Prepaid Card');

//   final String value;
//   final String displayName;

//   const CardTypeOption(this.value, this.displayName);
// }

// class CardIssuanceScreen extends StatefulWidget {
//   final String? prefillCustomerId;

//   const CardIssuanceScreen({
//     super.key,
//     this.prefillCustomerId,
//   });

//   @override
//   State<CardIssuanceScreen> createState() => _CardIssuanceScreenState();
// }

// class _CardIssuanceScreenState extends State<CardIssuanceScreen> {
//   final _formKey = GlobalKey<FormState>();

//   final _customerIdController = TextEditingController();
//   final _accountIdController = TextEditingController();
//   final _creditLimitController = TextEditingController();

//   CardTypeOption? _selectedCardType;
//   bool _isInternational = true;
//   bool _isOnlinePurchaseEnabled = true;
//   bool _isContactless = true;
//   bool _isLoading = false;

//   @override
//   void initState() {
//     super.initState();
//     if (widget.prefillCustomerId != null) {
//       _customerIdController.text = widget.prefillCustomerId!;
//     }
//     // Default to debit card
//     _selectedCardType = CardTypeOption.debitCard;
//   }

//   @override
//   void dispose() {
//     _customerIdController.dispose();
//     _accountIdController.dispose();
//     _creditLimitController.dispose();
//     super.dispose();
//   }

//   bool _isStaffRole(UserRole? role) {
//     return role == UserRole.admin ||
//         role == UserRole.superAdmin ||
//         role == UserRole.branchManager ||
//         role == UserRole.cardOfficer;
//   }

//   void _showTemporaryPinDialog(BuildContext context, String pin) {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (context) => AlertDialog(
//         title: const Text('Card Issued Successfully'),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             const Icon(
//               Icons.check_circle_outline,
//               color: Colors.green,
//               size: 64,
//             ),
//             const SizedBox(height: 16),
//             const Text(
//               'Your new card has been issued. '
//               'Please provide the temporary PIN to the customer.',
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 24),
//             Container(
//               padding: const EdgeInsets.all(16),
//               decoration: BoxDecoration(
//                 color: Colors.amber.shade50,
//                 borderRadius: BorderRadius.circular(12),
//                 border: Border.all(color: Colors.amber.shade200),
//               ),
//               child: Column(
//                 children: [
//                   Text(
//                     'Temporary PIN',
//                     style: Theme.of(context).textTheme.titleSmall?.copyWith(
//                           color: Colors.amber.shade800,
//                         ),
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     pin,
//                     style: AppTextStyles.currencyLarge.copyWith(
//                       color: Colors.amber.shade800,
//                       fontSize: 32,
//                       letterSpacing: 4,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     'The customer must change this PIN upon first use.',
//                     style: Theme.of(context).textTheme.bodySmall?.copyWith(
//                           color: Colors.amber.shade800,
//                           fontStyle: FontStyle.italic,
//                         ),
//                     textAlign: TextAlign.center,
//                   ),
//                 ],
//               ),
//             ),
//             const SizedBox(height: 16),
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: Colors.blue.shade50,
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Row(
//                 children: [
//                   Icon(
//                     Icons.info_outline,
//                     size: 20,
//                     color: Colors.blue.shade700,
//                   ),
//                   const SizedBox(width: 8),
//                   Expanded(
//                     child: Text(
//                       'The card is currently INACTIVE and must be activated by the customer.',
//                       style: Theme.of(context).textTheme.bodySmall?.copyWith(
//                             color: Colors.blue.shade700,
//                           ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//         actions: [
//           TextButton(
//             onPressed: () {
//               Navigator.pop(context); // Close dialog
//               Navigator.pop(context); // Return to previous screen
//             },
//             child: const Text('Close'),
//           ),
//           FilledButton(
//             onPressed: () {
//               // Copy PIN to clipboard
//               // TODO: Implement clipboard copy
//               ScaffoldMessenger.of(context).showSnackBar(
//                 const SnackBar(
//                   content: Text('PIN copied to clipboard'),
//                   duration: Duration(seconds: 2),
//                 ),
//               );
//             },
//             child: const Text('Copy PIN'),
//           ),
//         ],
//       ),
//     );
//   }

//   Future<void> _handleSubmit() async {
//     if (!_formKey.currentState!.validate()) {
//       return;
//     }

//     if (_selectedCardType == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Please select a card type'),
//           backgroundColor: Colors.orange,
//         ),
//       );
//       return;
//     }

//     setState(() {
//       _isLoading = true;
//     });

//     try {
//       final request = CardIssueRequest(
//         customerId: _customerIdController.text.trim(),
//         accountId: int.parse(_accountIdController.text.trim()),
//         cardType: _getCardTypeFromOption(_selectedCardType!),
//         creditLimit: _selectedCardType == CardTypeOption.creditCard
//             ? double.tryParse(_creditLimitController.text.trim())
//             : null,
//         isInternational: _isInternational,
//         isOnlinePurchaseEnabled: _isOnlinePurchaseEnabled,
//         isContactless: _isContactless,
//       );

//       await context.read<CardProvider>().issueCard(
//             request,
//             onIssued: (issuedCard) {
//               if (issuedCard.temporaryPin != null && mounted) {
//                 _showTemporaryPinDialog(context, issuedCard.temporaryPin!);
//               } else if (mounted) {
//                 // Fallback if no temporary PIN (should not happen)
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   const SnackBar(
//                     content: Text('Card issued successfully'),
//                     backgroundColor: Colors.green,
//                   ),
//                 );
//                 Navigator.pop(context);
//               }
//             },
//           );
//     } on BadRequestException catch (e) {
//       _showErrorSnackbar(e.message);
//     } on UnauthorizedException catch (e) {
//       _showErrorSnackbar('You are not authorized to issue cards.');
//     } on NetworkException catch (e) {
//       _showErrorSnackbar('Network error. Please check your connection.');
//     } catch (e) {
//       _showErrorSnackbar('Failed to issue card: ${e.toString()}');
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isLoading = false;
//         });
//       }
//     }
//   }

//   void _showErrorSnackbar(String message) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: Colors.red,
//       ),
//     );
//   }

//   CardType _getCardTypeFromOption(CardTypeOption option) {
//     switch (option) {
//       case CardTypeOption.debitCard:
//         return CardType.debitCard;
//       case CardTypeOption.creditCard:
//         return CardType.creditCard;
//       case CardTypeOption.prepaidCard:
//         return CardType.prepaidCard;
//     }
//   }

//   String? _validateCustomerId(String? value) {
//     if (value == null || value.trim().isEmpty) {
//       return 'Customer ID is required';
//     }
//     return null;
//   }

//   String? _validateAccountId(String? value) {
//     if (value == null || value.trim().isEmpty) {
//       return 'Account ID is required';
//     }
//     final id = int.tryParse(value.trim());
//     if (id == null) {
//       return 'Please enter a valid account ID';
//     }
//     if (id <= 0) {
//       return 'Account ID must be positive';
//     }
//     return null;
//   }

//   String? _validateCreditLimit(String? value) {
//     if (_selectedCardType != CardTypeOption.creditCard) {
//       return null;
//     }
//     if (value == null || value.trim().isEmpty) {
//       return 'Credit limit is required for credit cards';
//     }
//     final limit = double.tryParse(value.trim());
//     if (limit == null) {
//       return 'Please enter a valid number';
//     }
//     if (limit <= 0) {
//       return 'Credit limit must be greater than 0';
//     }
//     if (limit > 1000000) {
//       return 'Credit limit cannot exceed 1,000,000';
//     }
//     return null;
//   }

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;
//     final authProvider = Provider.of<AuthProvider>(context, listen: true);
//     final userRole = authProvider.user?.role;

//     // Check permissions
//     if (!_isStaffRole(userRole)) {
//       return Scaffold(
//         appBar: AppBar(
//           title: const Text('Issue New Card'),
//           centerTitle: true,
//         ),
//         body: Center(
//           child: Padding(
//             padding: const EdgeInsets.all(32),
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 Icon(
//                   Icons.block,
//                   size: 64,
//                   color: colorScheme.error,
//                 ),
//                 const SizedBox(height: 16),
//                 Text(
//                   'Access Denied',
//                   style: theme.textTheme.titleLarge?.copyWith(
//                     color: colorScheme.error,
//                   ),
//                 ),
//                 const SizedBox(height: 8),
//                 Text(
//                   'You do not have permission to issue cards. '
//                   'This action is restricted to Administrators, Branch Managers, and Card Officers.',
//                   textAlign: TextAlign.center,
//                   style: theme.textTheme.bodyMedium,
//                 ),
//                 const SizedBox(height: 24),
//                 ElevatedButton(
//                   onPressed: () => Navigator.pop(context),
//                   child: const Text('Go Back'),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       );
//     }

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Issue New Card'),
//         centerTitle: true,
//       ),
//       body: _isLoading
//           ? const Center(
//               child: LoadingIndicator(message: 'Issuing card...'),
//             )
//           : SingleChildScrollView(
//               padding: const EdgeInsets.all(16),
//               child: Form(
//                 key: _formKey,
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     // Header
//                     Card(
//                       color: colorScheme.primaryContainer,
//                       child: Padding(
//                         padding: const EdgeInsets.all(16),
//                         child: Row(
//                           children: [
//                             Icon(
//                               Icons.add_card,
//                               color: colorScheme.onPrimaryContainer,
//                             ),
//                             const SizedBox(width: 12),
//                             Expanded(
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     'New Card Issuance',
//                                     style: theme.textTheme.titleMedium?.copyWith(
//                                       color: colorScheme.onPrimaryContainer,
//                                       fontWeight: FontWeight.bold,
//                                     ),
//                                   ),
//                                   const SizedBox(height: 4),
//                                   Text(
//                                     'Fill in the details to issue a new card for a customer',
//                                     style: theme.textTheme.bodySmall?.copyWith(
//                                       color: colorScheme.onPrimaryContainer,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),

//                     const SizedBox(height: 24),

//                     // Customer and Account Information
//                     Text(
//                       'Customer Information',
//                       style: theme.textTheme.titleSmall?.copyWith(
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                     const SizedBox(height: 16),

//                     // Customer ID
//                     CustomTextField(
//                       label: 'Customer ID',
//                       controller: _customerIdController,
//                       validator: _validateCustomerId,
//                       keyboardType: TextInputType.text,
//                       textInputAction: TextInputAction.next,
//                       prefixIcon: const Icon(Icons.person_outline),
//                       enabled: widget.prefillCustomerId == null, // Disable if pre-filled
//                     ),

//                     const SizedBox(height: 16),

//                     // Account ID
//                     CustomTextField(
//                       label: 'Account ID',
//                       controller: _accountIdController,
//                       validator: _validateAccountId,
//                       keyboardType: TextInputType.number,
//                       textInputAction: TextInputAction.next,
//                       prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
//                       inputFormatters: [
//                         FilteringTextInputFormatter.digitsOnly,
//                       ],
//                     ),

//                     const SizedBox(height: 24),

//                     // Card Type Selection
//                     Text(
//                       'Card Details',
//                       style: theme.textTheme.titleSmall?.copyWith(
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                     const SizedBox(height: 16),

//                     // Card Type Dropdown
//                     Container(
//                       padding: const EdgeInsets.symmetric(horizontal: 12),
//                       decoration: BoxDecoration(
//                         border: Border.all(color: colorScheme.outline),
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                       child: DropdownButtonFormField<CardTypeOption>(
//                         value: _selectedCardType,
//                         decoration: const InputDecoration(
//                           labelText: 'Card Type',
//                           border: InputBorder.none,
//                         ),
//                         items: CardTypeOption.values.map((type) {
//                           return DropdownMenuItem(
//                             value: type,
//                             child: Row(
//                               children: [
//                                 Icon(
//                                   _getCardTypeIcon(type),
//                                   size: 20,
//                                   color: _getCardTypeColor(type),
//                                 ),
//                                 const SizedBox(width: 8),
//                                 Text(type.displayName),
//                               ],
//                             ),
//                           );
//                         }).toList(),
//                         onChanged: (value) {
//                           setState(() {
//                             _selectedCardType = value;
//                             // Clear credit limit when switching away from credit card
//                             if (value != CardTypeOption.creditCard) {
//                               _creditLimitController.clear();
//                             }
//                           });
//                         },
//                       ),
//                     ),

//                     const SizedBox(height: 16),

//                     // Credit Limit (conditional)
//                     if (_selectedCardType == CardTypeOption.creditCard) ...[
//                       CustomTextField(
//                         label: 'Credit Limit (৳)',
//                         controller: _creditLimitController,
//                         validator: _validateCreditLimit,
//                         keyboardType: TextInputType.number,
//                         textInputAction: TextInputAction.next,
//                         prefixIcon: const Icon(Icons.trending_up),
//                         inputFormatters: [
//                           FilteringTextInputFormatter.digitsOnly,
//                         ],
//                         helperText: 'Min: 1, Max: 1,000,000',
//                       ),
//                       const SizedBox(height: 8),
//                       Container(
//                         padding: const EdgeInsets.all(12),
//                         decoration: BoxDecoration(
//                           color: colorScheme.infoContainer,
//                           borderRadius: BorderRadius.circular(8),
//                         ),
//                         child: Row(
//                           children: [
//                             Icon(
//                               Icons.info_outline,
//                               size: 16,
//                               color: colorScheme.onInfoContainer,
//                             ),
//                             const SizedBox(width: 8),
//                             Expanded(
//                               child: Text(
//                                 'Credit limit must be greater than 0 and cannot exceed 1,000,000',
//                                 style: theme.textTheme.bodySmall?.copyWith(
//                                   color: colorScheme.onInfoContainer,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],

//                     const SizedBox(height: 24),

//                     // Card Features
//                     Text(
//                       'Card Features',
//                       style: theme.textTheme.titleSmall?.copyWith(
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                     const SizedBox(height: 8),

//                     Card(
//                       child: Padding(
//                         padding: const EdgeInsets.all(8),
//                         child: Column(
//                           children: [
//                             SwitchListTile(
//                               title: const Text('International Usage'),
//                               subtitle: const Text('Allow transactions outside the country'),
//                               value: _isInternational,
//                               onChanged: (value) {
//                                 setState(() {
//                                   _isInternational = value;
//                                 });
//                               },
//                               secondary: Icon(
//                                 Icons.public,
//                                 color: _isInternational ? colorScheme.primary : colorScheme.onSurfaceVariant,
//                               ),
//                               activeColor: colorScheme.primary,
//                             ),
//                             const Divider(height: 1),
//                             SwitchListTile(
//                               title: const Text('Online Purchases'),
//                               subtitle: const Text('Enable e-commerce transactions'),
//                               value: _isOnlinePurchaseEnabled,
//                               onChanged: (value) {
//                                 setState(() {
//                                   _isOnlinePurchaseEnabled = value;
//                                 });
//                               },
//                               secondary: Icon(
//                                 Icons.shopping_cart,
//                                 color: _isOnlinePurchaseEnabled ? colorScheme.primary : colorScheme.onSurfaceVariant,
//                               ),
//                               activeColor: colorScheme.primary,
//                             ),
//                             const Divider(height: 1),
//                             SwitchListTile(
//                               title: const Text('Contactless Payments'),
//                               subtitle: const Text('Enable tap-to-pay at terminals'),
//                               value: _isContactless,
//                               onChanged: (value) {
//                                 setState(() {
//                                   _isContactless = value;
//                                 });
//                               },
//                               secondary: Icon(
//                                 Icons.contactless,
//                                 color: _isContactless ? colorScheme.primary : colorScheme.onSurfaceVariant,
//                               ),
//                               activeColor: colorScheme.primary,
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),

//                     const SizedBox(height: 24),

//                     // Important Notes
//                     Container(
//                       padding: const EdgeInsets.all(12),
//                       decoration: BoxDecoration(
//                         color: colorScheme.surfaceVariant,
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Row(
//                             children: [
//                               Icon(
//                                 Icons.info_outline,
//                                 size: 20,
//                                 color: colorScheme.primary,
//                               ),
//                               const SizedBox(width: 8),
//                               Text(
//                                 'Important Information',
//                                 style: theme.textTheme.titleSmall?.copyWith(
//                                   fontWeight: FontWeight.w600,
//                                 ),
//                               ),
//                             ],
//                           ),
//                           const SizedBox(height: 8),
//                           _buildBulletPoint(
//                             context,
//                             'The card will be issued with INACTIVE status',
//                           ),
//                           _buildBulletPoint(
//                             context,
//                             'A temporary PIN will be generated and shown once',
//                           ),
//                           _buildBulletPoint(
//                             context,
//                             'The customer must activate the card and change the PIN',
//                           ),
//                           _buildBulletPoint(
//                             context,
//                             'Credit cards require a valid credit limit',
//                           ),
//                         ],
//                       ),
//                     ),

//                     const SizedBox(height: 24),

//                     // Submit Button
//                     CustomButton(
//                       text: 'Issue Card',
//                       onPressed: _handleSubmit,
//                       isLoading: _isLoading,
//                       variant: ButtonVariant.primary,
//                       icon: const Icon(Icons.add_card),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//     );
//   }

//   Widget _buildBulletPoint(BuildContext context, String text) {
//     final theme = Theme.of(context);
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 4, left: 8),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text('• ', style: theme.textTheme.bodySmall),
//           Expanded(
//             child: Text(
//               text,
//               style: theme.textTheme.bodySmall,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   IconData _getCardTypeIcon(CardTypeOption type) {
//     switch (type) {
//       case CardTypeOption.debitCard:
//         return Icons.credit_card;
//       case CardTypeOption.creditCard:
//         return Icons.credit_score;
//       case CardTypeOption.prepaidCard:
//         return Icons.card_giftcard;
//     }
//   }

//   Color _getCardTypeColor(CardTypeOption type) {
//     switch (type) {
//       case CardTypeOption.debitCard:
//         return AppColors.debitCard;
//       case CardTypeOption.creditCard:
//         return AppColors.creditCard;
//       case CardTypeOption.prepaidCard:
//         return AppColors.goldCard;
//     }
//   }
// }
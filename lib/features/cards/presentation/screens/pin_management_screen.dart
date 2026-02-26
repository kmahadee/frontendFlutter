import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:vantedge/core/theme/app_text_styles.dart';
// import 'package:vantedge/core/widgets/custom_button.dart';
// import 'package:vantedge/core/widgets/custom_text_field.dart';
import 'package:vantedge/core/widgets/error_state.dart';
import 'package:vantedge/core/widgets/loading_indicator.dart';
import 'package:vantedge/features/auth/presentation/widgets/custom_text_field.dart';
import 'package:vantedge/features/cards/data/models/card_enums.dart';
import 'package:vantedge/features/cards/data/models/card_requests.dart';
import 'package:vantedge/features/cards/presentation/providers/card_provider.dart';
import 'package:vantedge/shared/widgets/custom_button.dart';

class PinManagementScreen extends StatefulWidget {
  final int cardId;

  const PinManagementScreen({
    super.key,
    required this.cardId,
  });

  @override
  State<PinManagementScreen> createState() => _PinManagementScreenState();
}

class _PinManagementScreenState extends State<PinManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _currentPinController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  
  bool _isLoading = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String? _errorMessage;

  // Focus nodes for keyboard navigation
  final FocusNode _currentPinFocusNode = FocusNode();
  final FocusNode _newPinFocusNode = FocusNode();
  final FocusNode _confirmPinFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final card = context.read<CardProvider>().selectedCard;
      if (card == null || card.id != widget.cardId) {
        context.read<CardProvider>().fetchCardById(widget.cardId);
      }
    });
  }

  @override
  void dispose() {
    _currentPinController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    _currentPinFocusNode.dispose();
    _newPinFocusNode.dispose();
    _confirmPinFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handlePinChange() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final request = CardPinUpdate(
      oldPin: _currentPinController.text.trim(),
      newPin: _newPinController.text.trim(),
    );

    try {
      await context.read<CardProvider>().updatePin(widget.cardId, request);

      if (mounted) {
        final error = context.read<CardProvider>().errorMessage;
        if (error == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PIN changed successfully'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        } else {
          setState(() => _errorMessage = error);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Handle keyboard "next" and "done" actions
  void _onCurrentPinSubmitted(String value) {
    FocusScope.of(context).requestFocus(_newPinFocusNode);
  }

  void _onNewPinSubmitted(String value) {
    FocusScope.of(context).requestFocus(_confirmPinFocusNode);
  }

  void _onConfirmPinSubmitted(String value) {
    _handlePinChange();
  }

  String? _validateCurrentPin(String? value) {
    if (value == null || value.isEmpty) return 'Current PIN is required';
    if (value.length != 4) return 'PIN must be exactly 4 digits';
    if (!RegExp(r'^\d{4}$').hasMatch(value)) return 'PIN must contain only digits';
    return null;
  }

  String? _validateNewPin(String? value) {
    if (value == null || value.isEmpty) return 'New PIN is required';
    if (value.length != 4) return 'PIN must be exactly 4 digits';
    if (!RegExp(r'^\d{4}$').hasMatch(value)) return 'PIN must contain only digits';
    if (value == _currentPinController.text) return 'New PIN must be different from current PIN';
    return null;
  }

  String? _validateConfirmPin(String? value) {
    if (value == null || value.isEmpty) return 'Please confirm your new PIN';
    if (value != _newPinController.text) return 'PINs do not match';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Change PIN'),
        centerTitle: true,
      ),
      body: Consumer<CardProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.selectedCard == null) {
            return const Center(
              child: LoadingIndicator(message: 'Loading card details...'),
            );
          }

          if (provider.hasError && provider.selectedCard == null) {
            return Center(
              child: ErrorState(
                message: provider.errorMessage ?? 'Failed to load card details',
                onRetry: () => provider.fetchCardById(widget.cardId),
              ),
            );
          }

          final card = provider.selectedCard;
          if (card == null || card.id != widget.cardId) {
            return const Center(
              child: Text('Card not found'),
            );
          }

          if (card.status == CardStatus.blocked) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 64,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Cannot Change PIN',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This card is blocked. Unblock it first to change the PIN.',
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
            );
          }

          if (card.status == CardStatus.cancelled) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.cancel_outlined,
                    size: 64,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Card Cancelled',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This card has been cancelled and cannot be used.',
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
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.credit_card,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                card.cardHolderName?.toUpperCase() ?? '----',
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                card.maskedDisplay,
                                style: AppTextStyles.accountNumber,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getStatusColor(card.status).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            card.status?.toJson() ?? 'UNKNOWN',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: _getStatusColor(card.status),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.security,
                        size: 20,
                        color: colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'For security, your PIN is hashed and not stored in plaintext.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Change PIN',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // ✅ FIXED: Removed textInputAction, added onChanged for keyboard navigation
                          CustomTextField(
                            label: 'Current PIN',
                            controller: _currentPinController,
                            validator: _validateCurrentPin,
                            keyboardType: TextInputType.number,
                            maxLength: 4,
                            obscureText: _obscureCurrent,
                            focusNode: _currentPinFocusNode,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureCurrent
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureCurrent = !_obscureCurrent;
                                });
                              },
                            ),
                            // Use onChanged to detect when user finishes typing
                            onChanged: (value) {
                              if (value.length == 4) {
                                FocusScope.of(context).requestFocus(_newPinFocusNode);
                              }
                            },
                          ),
                          const SizedBox(height: 8),

                          // ✅ FIXED: Removed textInputAction
                          CustomTextField(
                            label: 'New PIN',
                            controller: _newPinController,
                            validator: _validateNewPin,
                            keyboardType: TextInputType.number,
                            maxLength: 4,
                            obscureText: _obscureNew,
                            focusNode: _newPinFocusNode,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureNew
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureNew = !_obscureNew;
                                });
                              },
                            ),
                            onChanged: (value) {
                              if (value.length == 4) {
                                FocusScope.of(context).requestFocus(_confirmPinFocusNode);
                              }
                            },
                          ),
                          const SizedBox(height: 8),

                          // ✅ FIXED: Removed textInputAction and onFieldSubmitted
                          CustomTextField(
                            label: 'Confirm New PIN',
                            controller: _confirmPinController,
                            validator: _validateConfirmPin,
                            keyboardType: TextInputType.number,
                            maxLength: 4,
                            obscureText: _obscureConfirm,
                            focusNode: _confirmPinFocusNode,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureConfirm = !_obscureConfirm;
                                });
                              },
                            ),
                            onChanged: (value) {
                              if (value.length == 4) {
                                _handlePinChange();
                              }
                            },
                          ),

                          if (_errorMessage != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: colorScheme.errorContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.error_outline,
                                    color: colorScheme.onErrorContainer,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onErrorContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          CustomButton(
                            text: 'Change PIN',
                            onPressed: _handlePinChange,
                            isLoading: _isLoading,
                            variant: ButtonVariant.primary,
                            icon: const Icon(Icons.lock_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  color: colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.tips_and_updates,
                              size: 20,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'PIN Security Tips',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildTip(
                          context,
                          Icons.lock_outline,
                          'Never share your PIN with anyone, including bank staff',
                        ),
                        _buildTip(
                          context,
                          Icons.repeat,
                          'Avoid using repeated digits (e.g., 1111) or sequential numbers (e.g., 1234)',
                        ),
                        _buildTip(
                          context,
                          Icons.calendar_today,
                          'Change your PIN regularly for better security',
                        ),
                        _buildTip(
                          context,
                          Icons.credit_card_off,
                          'Do not write down your PIN or store it on your phone',
                        ),
                        _buildTip(
                          context,
                          Icons.phone_android,
                          'Memorize your PIN - never share it in calls or messages',
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 16,
                                color: colorScheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'If you suspect your PIN has been compromised, change it immediately.',
                                  style: theme.textTheme.bodySmall?.copyWith(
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
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTip(BuildContext context, IconData icon, String text) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 16,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 8),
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

  Color _getStatusColor(CardStatus? status) {
    switch (status) {
      case CardStatus.active:
        return Colors.green;
      case CardStatus.blocked:
        return Colors.red;
      case CardStatus.inactive:
        return Colors.orange;
      case CardStatus.expired:
        return Colors.grey;
      case CardStatus.cancelled:
        return Colors.grey.shade700;
      default:
        return Colors.grey;
    }
  }
}


// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:provider/provider.dart';
// import 'package:vantedge/core/theme/app_colors.dart';
// import 'package:vantedge/core/theme/app_text_styles.dart';
// // import 'package:vantedge/core/widgets/custom_button.dart';
// // import 'package:vantedge/core/widgets/custom_text_field.dart';
// import 'package:vantedge/core/widgets/error_state.dart';
// import 'package:vantedge/core/widgets/loading_indicator.dart';
// import 'package:vantedge/features/auth/presentation/widgets/custom_text_field.dart';
// import 'package:vantedge/features/cards/data/models/card_enums.dart';
// import 'package:vantedge/features/cards/data/models/card_requests.dart';
// import 'package:vantedge/features/cards/presentation/providers/card_provider.dart';
// import 'package:vantedge/shared/widgets/custom_button.dart';

// class PinManagementScreen extends StatefulWidget {
//   final int cardId;

//   const PinManagementScreen({
//     super.key,
//     required this.cardId,
//   });

//   @override
//   State<PinManagementScreen> createState() => _PinManagementScreenState();
// }

// class _PinManagementScreenState extends State<PinManagementScreen> {
//   final _formKey = GlobalKey<FormState>();
  
//   final _currentPinController = TextEditingController();
//   final _newPinController = TextEditingController();
//   final _confirmPinController = TextEditingController();
  
//   bool _isLoading = false;
//   bool _obscureCurrent = true;
//   bool _obscureNew = true;
//   bool _obscureConfirm = true;
//   String? _errorMessage;

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       final card = context.read<CardProvider>().selectedCard;
//       if (card == null || card.id != widget.cardId) {
//         context.read<CardProvider>().fetchCardById(widget.cardId);
//       }
//     });
//   }

//   @override
//   void dispose() {
//     _currentPinController.dispose();
//     _newPinController.dispose();
//     _confirmPinController.dispose();
//     super.dispose();
//   }

//   Future<void> _handlePinChange() async {
//     if (!_formKey.currentState!.validate()) return;

//     setState(() {
//       _isLoading = true;
//       _errorMessage = null;
//     });

//     final request = CardPinUpdate(
//       oldPin: _currentPinController.text.trim(),
//       newPin: _newPinController.text.trim(),
//     );

//     try {
//       await context.read<CardProvider>().updatePin(widget.cardId, request);

//       if (mounted) {
//         final error = context.read<CardProvider>().errorMessage;
//         if (error == null) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(
//               content: Text('PIN changed successfully'),
//               backgroundColor: Colors.green,
//             ),
//           );
//           Navigator.pop(context);
//         } else {
//           setState(() => _errorMessage = error);
//         }
//       }
//     } catch (e) {
//       if (mounted) setState(() => _errorMessage = e.toString());
//     } finally {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }

//   String? _validateCurrentPin(String? value) {
//     if (value == null || value.isEmpty) return 'Current PIN is required';
//     if (value.length != 4) return 'PIN must be exactly 4 digits';
//     if (!RegExp(r'^\d{4}$').hasMatch(value)) return 'PIN must contain only digits';
//     return null;
//   }

//   String? _validateNewPin(String? value) {
//     if (value == null || value.isEmpty) return 'New PIN is required';
//     if (value.length != 4) return 'PIN must be exactly 4 digits';
//     if (!RegExp(r'^\d{4}$').hasMatch(value)) return 'PIN must contain only digits';
//     if (value == _currentPinController.text) return 'New PIN must be different from current PIN';
//     return null;
//   }

//   String? _validateConfirmPin(String? value) {
//     if (value == null || value.isEmpty) return 'Please confirm your new PIN';
//     if (value != _newPinController.text) return 'PINs do not match';
//     return null;
//   }

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Change PIN'),
//         centerTitle: true,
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
//                 onRetry: () => provider.fetchCardById(widget.cardId),
//               ),
//             );
//           }

//           final card = provider.selectedCard;
//           if (card == null || card.id != widget.cardId) {
//             return const Center(
//               child: Text('Card not found'),
//             );
//           }

//           if (card.status == CardStatus.blocked) {
//             return Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Icon(
//                     Icons.lock_outline,
//                     size: 64,
//                     color: colorScheme.error,
//                   ),
//                   const SizedBox(height: 16),
//                   Text(
//                     'Cannot Change PIN',
//                     style: theme.textTheme.titleLarge?.copyWith(
//                       color: colorScheme.error,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     'This card is blocked. Unblock it first to change the PIN.',
//                     textAlign: TextAlign.center,
//                     style: theme.textTheme.bodyMedium,
//                   ),
//                   const SizedBox(height: 24),
//                   ElevatedButton(
//                     onPressed: () => Navigator.pop(context),
//                     child: const Text('Go Back'),
//                   ),
//                 ],
//               ),
//             );
//           }

//           if (card.status == CardStatus.cancelled) {
//             return Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Icon(
//                     Icons.cancel_outlined,
//                     size: 64,
//                     color: colorScheme.error,
//                   ),
//                   const SizedBox(height: 16),
//                   Text(
//                     'Card Cancelled',
//                     style: theme.textTheme.titleLarge?.copyWith(
//                       color: colorScheme.error,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     'This card has been cancelled and cannot be used.',
//                     textAlign: TextAlign.center,
//                     style: theme.textTheme.bodyMedium,
//                   ),
//                   const SizedBox(height: 24),
//                   ElevatedButton(
//                     onPressed: () => Navigator.pop(context),
//                     child: const Text('Go Back'),
//                   ),
//                 ],
//               ),
//             );
//           }

//           return SingleChildScrollView(
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Card(
//                   child: Padding(
//                     padding: const EdgeInsets.all(16),
//                     child: Row(
//                       children: [
//                         Container(
//                           width: 48,
//                           height: 48,
//                           decoration: BoxDecoration(
//                             color: colorScheme.primaryContainer,
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: Icon(
//                             Icons.credit_card,
//                             color: colorScheme.onPrimaryContainer,
//                           ),
//                         ),
//                         const SizedBox(width: 12),
//                         Expanded(
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Text(
//                                 card.cardHolderName?.toUpperCase() ?? '----',
//                                 style: theme.textTheme.titleSmall,
//                               ),
//                               const SizedBox(height: 4),
//                               Text(
//                                 card.maskedDisplay,
//                                 style: AppTextStyles.accountNumber,
//                               ),
//                             ],
//                           ),
//                         ),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 8,
//                             vertical: 4,
//                           ),
//                           decoration: BoxDecoration(
//                             color: _getStatusColor(card.status).withOpacity(0.1),
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: Text(
//                             card.status?.toJson() ?? 'UNKNOWN',
//                             style: theme.textTheme.labelSmall?.copyWith(
//                               color: _getStatusColor(card.status),
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: colorScheme.onPrimaryContainer,
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Row(
//                     children: [
//                       Icon(
//                         Icons.security,
//                         size: 20,
//                         color: colorScheme.onPrimaryContainer,
//                       ),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: Text(
//                           'For security, your PIN is hashed and not stored in plaintext.',
//                           style: theme.textTheme.bodySmall?.copyWith(
//                             color: colorScheme.onPrimaryContainer,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(height: 24),
//                 Card(
//                   child: Padding(
//                     padding: const EdgeInsets.all(16),
//                     child: Form(
//                       key: _formKey,
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             'Change PIN',
//                             style: theme.textTheme.titleMedium?.copyWith(
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                           const SizedBox(height: 16),
//                           CustomTextField(
//                             label: 'Current PIN',
//                             controller: _currentPinController,
//                             validator: _validateCurrentPin,
//                             keyboardType: TextInputType.number,
//                             maxLength: 4,
//                             obscureText: _obscureCurrent,
//                             textInputAction: TextInputAction.next,
//                             inputFormatters: [
//                               FilteringTextInputFormatter.digitsOnly,
//                             ],
//                             suffixIcon: IconButton(
//                               icon: Icon(
//                                 _obscureCurrent
//                                     ? Icons.visibility_outlined
//                                     : Icons.visibility_off_outlined,
//                               ),
//                               onPressed: () {
//                                 setState(() {
//                                   _obscureCurrent = !_obscureCurrent;
//                                 });
//                               },
//                             ),
//                           ),
//                           const SizedBox(height: 8),
//                           CustomTextField(
//                             label: 'New PIN',
//                             controller: _newPinController,
//                             validator: _validateNewPin,
//                             keyboardType: TextInputType.number,
//                             maxLength: 4,
//                             obscureText: _obscureNew,
//                             textInputAction: TextInputAction.next,
//                             inputFormatters: [
//                               FilteringTextInputFormatter.digitsOnly,
//                             ],
//                             suffixIcon: IconButton(
//                               icon: Icon(
//                                 _obscureNew
//                                     ? Icons.visibility_outlined
//                                     : Icons.visibility_off_outlined,
//                               ),
//                               onPressed: () {
//                                 setState(() {
//                                   _obscureNew = !_obscureNew;
//                                 });
//                               },
//                             ),
//                           ),
//                           const SizedBox(height: 8),
//                           CustomTextField(
//                             label: 'Confirm New PIN',
//                             controller: _confirmPinController,
//                             validator: _validateConfirmPin,
//                             keyboardType: TextInputType.number,
//                             maxLength: 4,
//                             obscureText: _obscureConfirm,
//                             textInputAction: TextInputAction.done,
//                             onFieldSubmitted: (_) => _handlePinChange(),
//                             inputFormatters: [
//                               FilteringTextInputFormatter.digitsOnly,
//                             ],
//                             suffixIcon: IconButton(
//                               icon: Icon(
//                                 _obscureConfirm
//                                     ? Icons.visibility_outlined
//                                     : Icons.visibility_off_outlined,
//                               ),
//                               onPressed: () {
//                                 setState(() {
//                                   _obscureConfirm = !_obscureConfirm;
//                                 });
//                               },
//                             ),
//                           ),
//                           if (_errorMessage != null) ...[
//                             const SizedBox(height: 16),
//                             Container(
//                               padding: const EdgeInsets.all(12),
//                               decoration: BoxDecoration(
//                                 color: colorScheme.errorContainer,
//                                 borderRadius: BorderRadius.circular(8),
//                               ),
//                               child: Row(
//                                 children: [
//                                   Icon(
//                                     Icons.error_outline,
//                                     color: colorScheme.onErrorContainer,
//                                     size: 20,
//                                   ),
//                                   const SizedBox(width: 8),
//                                   Expanded(
//                                     child: Text(
//                                       _errorMessage!,
//                                       style: theme.textTheme.bodySmall?.copyWith(
//                                         color: colorScheme.onErrorContainer,
//                                       ),
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                           const SizedBox(height: 24),
//                           CustomButton(
//                             text: 'Change PIN',
//                             onPressed: _handlePinChange,
//                             isLoading: _isLoading,
//                             variant: ButtonVariant.primary,
//                             icon: const Icon(Icons.lock_outline),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 Card(
//                   color: colorScheme.surfaceVariant,
//                   child: Padding(
//                     padding: const EdgeInsets.all(16),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           children: [
//                             Icon(
//                               Icons.tips_and_updates,
//                               size: 20,
//                               color: colorScheme.primary,
//                             ),
//                             const SizedBox(width: 8),
//                             Text(
//                               'PIN Security Tips',
//                               style: theme.textTheme.titleSmall?.copyWith(
//                                 fontWeight: FontWeight.w600,
//                               ),
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 12),
//                         _buildTip(
//                           context,
//                           Icons.lock_outline,
//                           'Never share your PIN with anyone, including bank staff',
//                         ),
//                         _buildTip(
//                           context,
//                           Icons.repeat,
//                           'Avoid using repeated digits (e.g., 1111) or sequential numbers (e.g., 1234)',
//                         ),
//                         _buildTip(
//                           context,
//                           Icons.calendar_today,
//                           'Change your PIN regularly for better security',
//                         ),
//                         _buildTip(
//                           context,
//                           Icons.credit_card_off,
//                           'Do not write down your PIN or store it on your phone',
//                         ),
//                         _buildTip(
//                           context,
//                           Icons.phone_android,
//                           'Memorize your PIN - never share it in calls or messages',
//                         ),
//                         const SizedBox(height: 8),
//                         Container(
//                           padding: const EdgeInsets.all(8),
//                           decoration: BoxDecoration(
//                             color: colorScheme.onPrimaryContainer,
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           child: Row(
//                             children: [
//                               Icon(
//                                 Icons.info_outline,
//                                 size: 16,
//                                 color: colorScheme.onPrimaryContainer,
//                               ),
//                               const SizedBox(width: 8),
//                               Expanded(
//                                 child: Text(
//                                   'If you suspect your PIN has been compromised, change it immediately.',
//                                   style: theme.textTheme.bodySmall?.copyWith(
//                                     color: colorScheme.onPrimaryContainer,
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
//               ],
//             ),
//           );
//         },
//       ),
//     );
//   }

//   Widget _buildTip(BuildContext context, IconData icon, String text) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;

//     return Padding(
//       padding: const EdgeInsets.only(bottom: 8),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Icon(
//             icon,
//             size: 16,
//             color: colorScheme.primary,
//           ),
//           const SizedBox(width: 8),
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

//   Color _getStatusColor(CardStatus? status) {
//     switch (status) {
//       case CardStatus.active:
//         return Colors.green;
//       case CardStatus.blocked:
//         return Colors.red;
//       case CardStatus.inactive:
//         return Colors.orange;
//       case CardStatus.expired:
//         return Colors.grey;
//       case CardStatus.cancelled:
//         return Colors.grey.shade700;
//       default:
//         return Colors.grey;
//     }
//   }
// }



// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:vantedge/core/theme/app_colors.dart';
// import 'package:vantedge/core/theme/app_text_styles.dart';
// import 'package:vantedge/core/widgets/custom_button.dart';
// import 'package:vantedge/core/widgets/custom_text_field.dart';
// import 'package:vantedge/core/widgets/error_state.dart';
// import 'package:vantedge/core/widgets/loading_indicator.dart';
// import 'package:vantedge/features/cards/presentation/providers/card_provider.dart';

// class PinManagementScreen extends StatefulWidget {
//   final int cardId;

//   const PinManagementScreen({
//     super.key,
//     required this.cardId,
//   });

//   @override
//   State<PinManagementScreen> createState() => _PinManagementScreenState();
// }

// class _PinManagementScreenState extends State<PinManagementScreen> {
//   final _formKey = GlobalKey<FormState>();
  
//   final _currentPinController = TextEditingController();
//   final _newPinController = TextEditingController();
//   final _confirmPinController = TextEditingController();
  
//   bool _isLoading = false;
//   bool _obscureCurrent = true;
//   bool _obscureNew = true;
//   bool _obscureConfirm = true;
//   String? _errorMessage;

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       final card = context.read<CardProvider>().selectedCard;
//       if (card == null || card.id != widget.cardId) {
//         context.read<CardProvider>().fetchCardById(widget.cardId);
//       }
//     });
//   }

//   @override
//   void dispose() {
//     _currentPinController.dispose();
//     _newPinController.dispose();
//     _confirmPinController.dispose();
//     super.dispose();
//   }

//   Future<void> _handlePinChange() async {
//     if (!_formKey.currentState!.validate()) {
//       return;
//     }

//     setState(() {
//       _isLoading = true;
//       _errorMessage = null;
//     });

//     final request = CardPinUpdate(
//       oldPin: _currentPinController.text.trim(),
//       newPin: _newPinController.text.trim(),
//     );

//     try {
//       await context.read<CardProvider>().updatePin(widget.cardId, request);

//       if (mounted) {
//         final error = context.read<CardProvider>().errorMessage;
//         if (error == null) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(
//               content: Text('PIN changed successfully'),
//               backgroundColor: Colors.green,
//             ),
//           );
//           Navigator.pop(context);
//         } else {
//           setState(() {
//             _errorMessage = error;
//           });
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _errorMessage = e.toString();
//         });
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isLoading = false;
//         });
//       }
//     }
//   }

//   String? _validateCurrentPin(String? value) {
//     if (value == null || value.isEmpty) {
//       return 'Current PIN is required';
//     }
//     if (value.length != 4) {
//       return 'PIN must be exactly 4 digits';
//     }
//     if (!RegExp(r'^\d{4}$').hasMatch(value)) {
//       return 'PIN must contain only digits';
//     }
//     return null;
//   }

//   String? _validateNewPin(String? value) {
//     if (value == null || value.isEmpty) {
//       return 'New PIN is required';
//     }
//     if (value.length != 4) {
//       return 'PIN must be exactly 4 digits';
//     }
//     if (!RegExp(r'^\d{4}$').hasMatch(value)) {
//       return 'PIN must contain only digits';
//     }
//     if (value == _currentPinController.text) {
//       return 'New PIN must be different from current PIN';
//     }
//     return null;
//   }

//   String? _validateConfirmPin(String? value) {
//     if (value == null || value.isEmpty) {
//       return 'Please confirm your new PIN';
//     }
//     if (value != _newPinController.text) {
//       return 'PINs do not match';
//     }
//     return null;
//   }

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Change PIN'),
//         centerTitle: true,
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
//                 onRetry: () => provider.fetchCardById(widget.cardId),
//               ),
//             );
//           }

//           final card = provider.selectedCard;
//           if (card == null || card.id != widget.cardId) {
//             return const Center(
//               child: Text('Card not found'),
//             );
//           }

//           // Check if card is in a state where PIN can be changed
//           if (card.status == CardStatus.blocked) {
//             return Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Icon(
//                     Icons.lock_outline,
//                     size: 64,
//                     color: colorScheme.error,
//                   ),
//                   const SizedBox(height: 16),
//                   Text(
//                     'Cannot Change PIN',
//                     style: theme.textTheme.titleLarge?.copyWith(
//                       color: colorScheme.error,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     'This card is blocked. Unblock it first to change the PIN.',
//                     textAlign: TextAlign.center,
//                     style: theme.textTheme.bodyMedium,
//                   ),
//                   const SizedBox(height: 24),
//                   ElevatedButton(
//                     onPressed: () => Navigator.pop(context),
//                     child: const Text('Go Back'),
//                   ),
//                 ],
//               ),
//             );
//           }

//           if (card.status == CardStatus.cancelled) {
//             return Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Icon(
//                     Icons.cancel_outlined,
//                     size: 64,
//                     color: colorScheme.error,
//                   ),
//                   const SizedBox(height: 16),
//                   Text(
//                     'Card Cancelled',
//                     style: theme.textTheme.titleLarge?.copyWith(
//                       color: colorScheme.error,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     'This card has been cancelled and cannot be used.',
//                     textAlign: TextAlign.center,
//                     style: theme.textTheme.bodyMedium,
//                   ),
//                   const SizedBox(height: 24),
//                   ElevatedButton(
//                     onPressed: () => Navigator.pop(context),
//                     child: const Text('Go Back'),
//                   ),
//                 ],
//               ),
//             );
//           }

//           return SingleChildScrollView(
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Card info summary
//                 Card(
//                   child: Padding(
//                     padding: const EdgeInsets.all(16),
//                     child: Row(
//                       children: [
//                         Container(
//                           width: 48,
//                           height: 48,
//                           decoration: BoxDecoration(
//                             color: colorScheme.primaryContainer,
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: Icon(
//                             Icons.credit_card,
//                             color: colorScheme.onPrimaryContainer,
//                           ),
//                         ),
//                         const SizedBox(width: 12),
//                         Expanded(
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Text(
//                                 card.cardHolderName?.toUpperCase() ?? '----',
//                                 style: theme.textTheme.titleSmall,
//                               ),
//                               const SizedBox(height: 4),
//                               Text(
//                                 card.maskedDisplay,
//                                 style: AppTextStyles.accountNumber,
//                               ),
//                             ],
//                           ),
//                         ),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 8,
//                             vertical: 4,
//                           ),
//                           decoration: BoxDecoration(
//                             color: _getStatusColor(card.status).withOpacity(0.1),
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: Text(
//                             card.status?.toJson() ?? 'UNKNOWN',
//                             style: theme.textTheme.labelSmall?.copyWith(
//                               color: _getStatusColor(card.status),
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),

//                 const SizedBox(height: 16),

//                 // Security note
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: colorScheme.infoContainer,
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Row(
//                     children: [
//                       Icon(
//                         Icons.security,
//                         size: 20,
//                         color: colorScheme.onInfoContainer,
//                       ),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: Text(
//                           'For security, your PIN is hashed and not stored in plaintext.',
//                           style: theme.textTheme.bodySmall?.copyWith(
//                             color: colorScheme.onInfoContainer,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),

//                 const SizedBox(height: 24),

//                 // Change PIN Form
//                 Card(
//                   child: Padding(
//                     padding: const EdgeInsets.all(16),
//                     child: Form(
//                       key: _formKey,
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             'Change PIN',
//                             style: theme.textTheme.titleMedium?.copyWith(
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                           const SizedBox(height: 16),

//                           // Current PIN
//                           CustomTextField(
//                             label: 'Current PIN',
//                             controller: _currentPinController,
//                             validator: _validateCurrentPin,
//                             keyboardType: TextInputType.number,
//                             maxLength: 4,
//                             obscureText: _obscureCurrent,
//                             textInputAction: TextInputAction.next,
//                             inputFormatters: [
//                               FilteringTextInputFormatter.digitsOnly,
//                             ],
//                             suffixIcon: IconButton(
//                               icon: Icon(
//                                 _obscureCurrent
//                                     ? Icons.visibility_outlined
//                                     : Icons.visibility_off_outlined,
//                               ),
//                               onPressed: () {
//                                 setState(() {
//                                   _obscureCurrent = !_obscureCurrent;
//                                 });
//                               },
//                             ),
//                           ),

//                           const SizedBox(height: 8),

//                           // New PIN
//                           CustomTextField(
//                             label: 'New PIN',
//                             controller: _newPinController,
//                             validator: _validateNewPin,
//                             keyboardType: TextInputType.number,
//                             maxLength: 4,
//                             obscureText: _obscureNew,
//                             textInputAction: TextInputAction.next,
//                             inputFormatters: [
//                               FilteringTextInputFormatter.digitsOnly,
//                             ],
//                             suffixIcon: IconButton(
//                               icon: Icon(
//                                 _obscureNew
//                                     ? Icons.visibility_outlined
//                                     : Icons.visibility_off_outlined,
//                               ),
//                               onPressed: () {
//                                 setState(() {
//                                   _obscureNew = !_obscureNew;
//                                 });
//                               },
//                             ),
//                           ),

//                           const SizedBox(height: 8),

//                           // Confirm New PIN
//                           CustomTextField(
//                             label: 'Confirm New PIN',
//                             controller: _confirmPinController,
//                             validator: _validateConfirmPin,
//                             keyboardType: TextInputType.number,
//                             maxLength: 4,
//                             obscureText: _obscureConfirm,
//                             textInputAction: TextInputAction.done,
//                             onFieldSubmitted: (_) => _handlePinChange(),
//                             inputFormatters: [
//                               FilteringTextInputFormatter.digitsOnly,
//                             ],
//                             suffixIcon: IconButton(
//                               icon: Icon(
//                                 _obscureConfirm
//                                     ? Icons.visibility_outlined
//                                     : Icons.visibility_off_outlined,
//                               ),
//                               onPressed: () {
//                                 setState(() {
//                                   _obscureConfirm = !_obscureConfirm;
//                                 });
//                               },
//                             ),
//                           ),

//                           // Error message from provider
//                           if (_errorMessage != null) ...[
//                             const SizedBox(height: 16),
//                             Container(
//                               padding: const EdgeInsets.all(12),
//                               decoration: BoxDecoration(
//                                 color: colorScheme.errorContainer,
//                                 borderRadius: BorderRadius.circular(8),
//                               ),
//                               child: Row(
//                                 children: [
//                                   Icon(
//                                     Icons.error_outline,
//                                     color: colorScheme.onErrorContainer,
//                                     size: 20,
//                                   ),
//                                   const SizedBox(width: 8),
//                                   Expanded(
//                                     child: Text(
//                                       _errorMessage!,
//                                       style: theme.textTheme.bodySmall?.copyWith(
//                                         color: colorScheme.onErrorContainer,
//                                       ),
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],

//                           const SizedBox(height: 24),

//                           // Submit button
//                           CustomButton(
//                             text: 'Change PIN',
//                             onPressed: _handlePinChange,
//                             isLoading: _isLoading,
//                             variant: ButtonVariant.primary,
//                             icon: const Icon(Icons.lock_outline),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ),

//                 const SizedBox(height: 16),

//                 // PIN Security Tips
//                 Card(
//                   color: colorScheme.surfaceVariant,
//                   child: Padding(
//                     padding: const EdgeInsets.all(16),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           children: [
//                             Icon(
//                               Icons.tips_and_updates,
//                               size: 20,
//                               color: colorScheme.primary,
//                             ),
//                             const SizedBox(width: 8),
//                             Text(
//                               'PIN Security Tips',
//                               style: theme.textTheme.titleSmall?.copyWith(
//                                 fontWeight: FontWeight.w600,
//                               ),
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 12),
//                         _buildTip(
//                           context,
//                           Icons.lock_outline,
//                           'Never share your PIN with anyone, including bank staff',
//                         ),
//                         _buildTip(
//                           context,
//                           Icons.repeat,
//                           'Avoid using repeated digits (e.g., 1111) or sequential numbers (e.g., 1234)',
//                         ),
//                         _buildTip(
//                           context,
//                           Icons.calendar_today,
//                           'Change your PIN regularly for better security',
//                         ),
//                         _buildTip(
//                           context,
//                           Icons.credit_card_off,
//                           'Do not write down your PIN or store it on your phone',
//                         ),
//                         _buildTip(
//                           context,
//                           Icons.phone_android,
//                           'Memorize your PIN - never share it in calls or messages',
//                         ),
//                         const SizedBox(height: 8),
//                         Container(
//                           padding: const EdgeInsets.all(8),
//                           decoration: BoxDecoration(
//                             color: colorScheme.infoContainer,
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           child: Row(
//                             children: [
//                               Icon(
//                                 Icons.info_outline,
//                                 size: 16,
//                                 color: colorScheme.onInfoContainer,
//                               ),
//                               const SizedBox(width: 8),
//                               Expanded(
//                                 child: Text(
//                                   'If you suspect your PIN has been compromised, change it immediately.',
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
//               ],
//             ),
//           );
//         },
//       ),
//     );
//   }

//   Widget _buildTip(BuildContext context, IconData icon, String text) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;

//     return Padding(
//       padding: const EdgeInsets.only(bottom: 8),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Icon(
//             icon,
//             size: 16,
//             color: colorScheme.primary,
//           ),
//           const SizedBox(width: 8),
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

//   Color _getStatusColor(CardStatus? status) {
//     switch (status) {
//       case CardStatus.active:
//         return Colors.green;
//       case CardStatus.blocked:
//         return Colors.red;
//       case CardStatus.inactive:
//         return Colors.orange;
//       case CardStatus.expired:
//         return Colors.grey;
//       case CardStatus.cancelled:
//         return Colors.grey.shade700;
//       default:
//         return Colors.grey;
//     }
//   }
// }
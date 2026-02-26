import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vantedge/core/routes/app_routes.dart';
import 'package:vantedge/core/widgets/error_state.dart' hide EmptyState;
import 'package:vantedge/core/widgets/shimmer_loader.dart';
import 'package:vantedge/core/widgets/empty_state.dart';
import 'package:vantedge/features/auth/domain/entities/user_role.dart';
import 'package:vantedge/features/auth/presentation/providers/auth_provider.dart';
import '../providers/card_provider.dart';
import '../widgets/card_widget.dart';

class CardListScreen extends StatefulWidget {
  const CardListScreen({super.key});

  @override
  State<CardListScreen> createState() => _CardListScreenState();
}

class _CardListScreenState extends State<CardListScreen> {
  final _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CardProvider>().fetchMyCards();
    });
  }

  Future<void> _refreshCards() async {
    await context.read<CardProvider>().fetchMyCards();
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
    final canIssueCard = _isStaffRole(userRole);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Cards'),
        centerTitle: true,
        elevation: 0,
        actions: [
          if (canIssueCard)
            IconButton(
              icon: const Icon(Icons.add_card_outlined),
              onPressed: () {
                // TODO: Navigate to card issuance flow
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Card issuance flow coming soon'),
                  ),
                );
              },
              tooltip: 'Issue New Card',
            ),
        ],
      ),
      body: Consumer<CardProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.cards.isEmpty) {
            return _buildLoadingShimmer();
          }

          if (provider.hasError && provider.cards.isEmpty) {
            return Center(
              child: ErrorState(
                message: provider.errorMessage ?? 'Failed to load cards',
                onRetry: () => provider.fetchMyCards(),
              ),
            );
          }

          if (provider.cards.isEmpty) {
            return EmptyState.noCards(
              onApplyCard: canIssueCard
                  ? () {
                      Navigator.pushNamed(context, AppRoutes.cardIssuance);
                    }
                  : null,
            );
          }

          return RefreshIndicator(
            key: _refreshIndicatorKey,
            onRefresh: _refreshCards,
            color: colorScheme.primary,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.cards.length,
              itemBuilder: (context, index) {
                final card = provider.cards[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: CardWidget(
                    card: card,
                    onTap: () {
                      provider.clearSelectedCard();
                      Navigator.pushNamed(
                        context,
                        AppRoutes.cardDetails,
                        arguments: card.id,
                      );
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: canIssueCard
          ? FloatingActionButton.extended(
              onPressed: () {
                // TODO: Navigate to card issuance flow
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Card issuance flow coming soon'),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Issue Card'),
              elevation: 2,
            )
          : null,
    );
  }

  Widget _buildLoadingShimmer() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      itemBuilder: (context, index) {
        return const Padding(
          padding: EdgeInsets.only(bottom: 16),
          child: ShimmerCard(height: 180),
        );
      },
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:vantedge/core/navigation/route_guard.dart';
// import 'package:vantedge/core/routes/app_routes.dart';
// import 'package:vantedge/core/widgets/error_state.dart';
// import 'package:vantedge/core/widgets/loading_indicator.dart';
// import 'package:vantedge/core/widgets/shimmer_loader.dart';
// import 'package:vantedge/core/widgets/empty_state.dart';
// import 'package:vantedge/features/auth/domain/entities/user_role.dart';
// import 'package:vantedge/features/auth/presentation/providers/auth_provider.dart';
// import '../providers/card_provider.dart';
// import '../widgets/card_widget.dart';

// class CardListScreen extends StatefulWidget {
//   const CardListScreen({super.key});

//   @override
//   State<CardListScreen> createState() => _CardListScreenState();
// }

// class _CardListScreenState extends State<CardListScreen> {
//   final _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       context.read<CardProvider>().fetchMyCards();
//     });
//   }

//   Future<void> _refreshCards() async {
//     await context.read<CardProvider>().fetchMyCards();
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
//     final canIssueCard = _isStaffRole(userRole);

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('My Cards'),
//         centerTitle: true,
//         elevation: 0,
//         actions: [
//           if (canIssueCard)
//             IconButton(
//               icon: const Icon(Icons.add_card_outlined),
//               onPressed: () {
//                 // TODO: Navigate to card issuance flow
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   const SnackBar(
//                     content: Text('Card issuance flow coming soon'),
//                   ),
//                 );
//               },
//               tooltip: 'Issue New Card',
//             ),
//         ],
//       ),
//       body: Consumer<CardProvider>(
//         builder: (context, provider, child) {
//           if (provider.isLoading && provider.cards.isEmpty) {
//             return _buildLoadingShimmer();
//           }

//           if (provider.hasError && provider.cards.isEmpty) {
//             return Center(
//               child: ErrorState(
//                 message: provider.errorMessage ?? 'Failed to load cards',
//                 onRetry: () => provider.fetchMyCards(),
//               ),
//             );
//           }

//           if (provider.cards.isEmpty) {
//             return EmptyState.noCards(
//               onApplyCard: canIssueCard
//                   ? () {
//                       // TODO: Navigate to card issuance flow
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         const SnackBar(
//                           content: Text('Card issuance flow coming soon'),
//                         ),
//                       );
//                     }
//                   : null,
//             );
//           }

//           return RefreshIndicator(
//             key: _refreshIndicatorKey,
//             onRefresh: _refreshCards,
//             color: colorScheme.primary,
//             child: ListView.builder(
//               padding: const EdgeInsets.all(16),
//               itemCount: provider.cards.length,
//               itemBuilder: (context, index) {
//                 final card = provider.cards[index];
//                 return Padding(
//                   padding: const EdgeInsets.only(bottom: 16),
//                   child: CardWidget(
//                     card: card,
//                     onTap: () {
//                       provider.clearSelectedCard();
//                       Navigator.pushNamed(
//                         context,
//                         AppRoutes.cardDetails,
//                         arguments: card.id,
//                       );
//                     },
//                   ),
//                 );
//               },
//             ),
//           );
//         },
//       ),
//       floatingActionButton: canIssueCard
//           ? FloatingActionButton.extended(
//               onPressed: () {
//                 // TODO: Navigate to card issuance flow
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   const SnackBar(
//                     content: Text('Card issuance flow coming soon'),
//                   ),
//                 );
//               },
//               icon: const Icon(Icons.add),
//               label: const Text('Issue Card'),
//               elevation: 2,
//             )
//           : null,
//     );
//   }

//   Widget _buildLoadingShimmer() {
//     return ListView.builder(
//       padding: const EdgeInsets.all(16),
//       itemCount: 3,
//       itemBuilder: (context, index) {
//         return const Padding(
//           padding: EdgeInsets.only(bottom: 16),
//           child: ShimmerCard(height: 180),
//         );
//       },
//     );
//   }
// }

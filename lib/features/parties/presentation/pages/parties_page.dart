import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../bloc/parties_bloc.dart';
import '../bloc/parties_event.dart';
import '../bloc/parties_state.dart';
import '../widgets/add_party_button.dart';
import '../widgets/parties_balance_hero.dart';
import '../widgets/parties_header.dart';
import '../widgets/parties_search_bar.dart';
import '../widgets/party_list_tile.dart';
import '../../../account/presentation/pages/account_page.dart';
import 'add_party_page.dart';
import 'party_details_page.dart';
import 'delete_party_page.dart';
import 'empty_parties_page.dart';

/// Fully responsive Parties & Customers screen for Mobile, Tablet, and Desktop.
class PartiesPage extends StatefulWidget {
  final bool isZeroState;
  final bool showHeader;

  const PartiesPage({
    super.key,
    this.isZeroState = false,
    this.showHeader = true,
  });

  @override
  State<PartiesPage> createState() => _PartiesPageState();
}

class _PartiesPageState extends State<PartiesPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _navigateToAddParty(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AddPartyPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: SafeArea(
        child: BlocConsumer<PartiesBloc, PartiesState>(
          listener: (context, state) {
            if (state is PartiesLoadedState && state.userMessage != null) {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.userMessage!),
                  backgroundColor: AppColors.primaryBlue,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is PartiesLoadingState || state is PartiesInitialState) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primaryBlue),
              );
            }

            if (state is PartiesErrorState) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: AppColors.statusOverdueText,
                    ),
                    const SizedBox(height: 16),
                    Text('Failed to load parties: ${state.message}'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        context.read<PartiesBloc>().add(
                              const LoadPartiesEvent(),
                            );
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            if (state is PartiesLoadedState) {
              if (widget.isZeroState || state.summary.totalPartiesCount == 0 || state.allParties.isEmpty) {
                return EmptyPartiesPage(
                  showHeader: widget.showHeader,
                  onAddParty: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BlocProvider.value(
                          value: context.read<PartiesBloc>(),
                          child: const AddPartyPage(),
                        ),
                      ),
                    );
                  },
                  onAvatarTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AccountPage()),
                    );
                  },
                );
              }

              return RefreshIndicator(
                color: AppColors.primaryBlue,
                onRefresh: () async {
                  context.read<PartiesBloc>().add(const LoadPartiesEvent());
                },
                child: ResponsiveLayout(
                  mobile: (ctx) => _buildMobileView(ctx, state),
                  tablet: (ctx) => _buildTabletDesktopView(ctx, state, isDesktop: false),
                  desktop: (ctx) => _buildTabletDesktopView(ctx, state, isDesktop: true),
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  // Mobile View matching the Figma screenshot 1:1
  Widget _buildMobileView(BuildContext context, PartiesLoadedState state) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader) ...[
            const SizedBox(height: 6),
            // Top Header
            PartiesHeader(
              onAvatarTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AccountPage()),
                );
              },
            ),
            const SizedBox(height: 24),
          ] else ...[
            const SizedBox(height: 8),
          ],

          // Balance Outstanding Hero
          PartiesBalanceHero(summary: state.summary),
          const SizedBox(height: 20),

          // + Add Party CTA Button
          AddPartyButton(
            onTap: () => _navigateToAddParty(context),
          ),
          const SizedBox(height: 16),

          // Search Bar
          PartiesSearchBar(
            controller: _searchController,
            onSearchChanged: (query) {
              context.read<PartiesBloc>().add(SearchPartiesEvent(query));
            },
          ),
          const SizedBox(height: 16),

          // Parties List Items
          if (state.filteredParties.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40.0),
              child: Center(
                child: Text(
                  'No parties found',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: state.filteredParties.length,
              separatorBuilder: (context, index) => const Divider(
                color: Color(0xFFF1F5F9),
                height: 1,
                thickness: 1,
              ),
              itemBuilder: (context, index) {
                final party = state.filteredParties[index];
                return PartyListTile(
                  party: party,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => PartyDetailsPage(party: party)),
                    );
                  },
                  onDelete: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => DeletePartyPage(party: party)),
                        );
                  },
                );
              },
            ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // Tablet & Desktop 2-column balanced layout
  Widget _buildTabletDesktopView(
    BuildContext context,
    PartiesLoadedState state, {
    required bool isDesktop,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 1040 : 800,
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.showHeader) ...[
                PartiesHeader(
                  onAvatarTap: () {},
                ),
                const SizedBox(height: 24),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Column: Outstanding Hero, Add Party CTA, Search Bar
                  Expanded(
                    flex: isDesktop ? 5 : 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: AppDimensions.borderRadiusLarge,
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              PartiesBalanceHero(summary: state.summary),
                              const SizedBox(height: 20),
                              AddPartyButton(
                                onTap: () => _navigateToAddParty(context),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        PartiesSearchBar(
                          controller: _searchController,
                          onSearchChanged: (query) {
                            context.read<PartiesBloc>().add(SearchPartiesEvent(query));
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),

                  // Right Column: Parties List Catalogue
                  Expanded(
                    flex: 6,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppDimensions.borderRadiusLarge,
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Client Directory (${state.filteredParties.length})',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: state.filteredParties.length,
                            separatorBuilder: (context, index) => const Divider(
                              color: Color(0xFFF1F5F9),
                              height: 1,
                              thickness: 1,
                            ),
                            itemBuilder: (context, index) {
                              final party = state.filteredParties[index];
                              return PartyListTile(
                                party: party,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => PartyDetailsPage(party: party)),
                                  );
                                },
                                onDelete: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => DeletePartyPage(party: party)),
                                      );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),
            ],
          ),
        ),
      ),
    );
  }
}

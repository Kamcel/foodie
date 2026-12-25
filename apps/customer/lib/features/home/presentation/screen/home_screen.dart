import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie/core/router/routes.dart';
import 'package:foodie/core/theme/app_dimensions.dart';
import 'package:foodie/core/widgets/app_nav_bar.dart';
import 'package:foodie/core/widgets/app_snackbar.dart';
import 'package:foodie/features/home/data/models/home_state.dart';
import 'package:foodie/features/home/presentation/providers/home_notifier.dart';
import 'package:foodie/features/home/presentation/widgets/home_loading.dart';
import 'package:foodie/features/home/presentation/widgets/promo_card.dart';
import 'package:foodie/features/orders/data/models/order.dart';
import 'package:foodie/features/orders/data/models/order_state.dart';
import 'package:foodie/features/orders/presentation/providers/order_notifier.dart';
import 'package:foodie/features/orders/presentation/widgets/active_order_card.dart';
import 'package:foodie/features/restaurant/data/models/restaurant.dart';
import 'package:foodie/features/restaurant/presentation/widgets/restaurant_card.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(homeProvider.notifier).loadHome(useGps: true);
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      ref.read(homeProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showAddressPickerSheet() {
    final notifier = ref.read(homeProvider.notifier);
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spaceMD),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose Delivery Area',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: AppDimensions.spaceSM),
              ListTile(
                leading: const Icon(Icons.my_location),
                title: const Text('Use GPS Current Location'),
                onTap: () {
                  Navigator.pop(ctx);
                  notifier.loadHome(useGps: true);
                },
              ),
              ListTile(
                leading: const Icon(Icons.location_city),
                title: const Text('Onitsha, Anambra (GRA / Awka Rd)'),
                onTap: () {
                  Navigator.pop(ctx);
                  notifier.setManualLocation(
                    label: 'Onitsha, Anambra',
                    lat: 6.1456,
                    lng: 6.7880,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.location_city),
                title: const Text('Lagos (Victoria Island / Lekki)'),
                onTap: () {
                  Navigator.pop(ctx);
                  notifier.setManualLocation(
                    label: 'Victoria Island, Lagos',
                    lat: 6.4281,
                    lng: 3.4219,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.location_city),
                title: const Text('Abuja (Wuse II / Maitama)'),
                onTap: () {
                  Navigator.pop(ctx);
                  notifier.setManualLocation(
                    label: 'Wuse II, Abuja',
                    lat: 9.0765,
                    lng: 7.4697,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(homeProvider);
    final notifier = ref.read(homeProvider.notifier);
    final orderState = ref.watch(orderProvider);

    final List<Order> activeOrders = orderState.maybeWhen(
      success: (orders) => orders.where((o) => o.isActive).toList(),
      orElse: () => const [],
    );
    final List<Order> pastOrders = orderState.maybeWhen(
      success: (orders) => orders.where((o) => !o.isActive).toList(),
      orElse: () => const [],
    );

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: state.map(
          loading: (_) => const HomeLoading(),
          empty: (emptyState) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spaceLG),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_off_outlined,
                      size: 64, color: colors.onSurfaceVariant),
                  const SizedBox(height: AppDimensions.spaceMD),
                  Text(
                    'No restaurants deliver to ${emptyState.deliveryLabel} yet',
                    style: textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.spaceMD),
                  ElevatedButton(
                    onPressed: _showAddressPickerSheet,
                    child: const Text('Change Address'),
                  ),
                ],
              ),
            ),
          ),
          error: (errorState) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spaceLG),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 56, color: colors.error),
                  const SizedBox(height: AppDimensions.spaceMD),
                  Text(
                    errorState.message,
                    style: textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.spaceMD),
                  ElevatedButton.icon(
                    onPressed: () => notifier.loadHome(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          success: (s) => RefreshIndicator(
            onRefresh: () => notifier.loadHome(),
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                // ── Top Header (Address + Bell) & Search Entry ─────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.spaceMD,
                      AppDimensions.spaceSM,
                      AppDimensions.spaceMD,
                      AppDimensions.spaceSM,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: _showAddressPickerSheet,
                                borderRadius: BorderRadius.circular(
                                    AppDimensions.radiusSM),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: AppDimensions.spaceXXS),
                                  child: Row(
                                    children: [
                                      Icon(Icons.location_on,
                                          color: colors.primary),
                                      const SizedBox(
                                          width: AppDimensions.spaceXS),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text('DELIVER TO',
                                                style: textTheme.labelSmall
                                                    ?.copyWith(
                                                        color: colors
                                                            .onSurfaceVariant)),
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    s.deliveryLabel,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: textTheme.titleMedium
                                                        ?.copyWith(
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold),
                                                  ),
                                                ),
                                                Icon(Icons.keyboard_arrow_down,
                                                    color: colors.primary),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.notifications_outlined),
                              onPressed: () {
                                AppSnackbar.show(
                                  context,
                                  message: 'No new notifications',
                                  type: SnackbarType.info,
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.settings_outlined),
                              onPressed: () => context.push(Routes.settings),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.spaceSM),
                        InkWell(
                          onTap: () => context.push(Routes.restaurantScreen),
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusXL),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.spaceMD,
                              vertical: AppDimensions.spaceSM,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainer,
                              borderRadius:
                                  BorderRadius.circular(AppDimensions.radiusXL),
                              border: Border.all(color: colors.outlineVariant),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.search,
                                    color: colors.onSurfaceVariant),
                                const SizedBox(width: AppDimensions.spaceSM),
                                Text(
                                  'Search restaurants, dishes...',
                                  style: textTheme.bodyMedium?.copyWith(
                                      color: colors.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Pinned Active Order Card ───────────────────────────────
                if (activeOrders.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spaceMD,
                        vertical: AppDimensions.spaceXS,
                      ),
                      child: ActiveOrderCard(
                        order: activeOrders.first,
                        onTrackTap: () {},
                      ),
                    ),
                  ),

                // ── Promo Banner Carousel ──────────────────────────────────
                if (s.promos.isNotEmpty)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 156,
                      child: PageView.builder(
                        controller: PageController(viewportFraction: 0.9),
                        itemCount: s.promos.length,
                        itemBuilder: (context, index) => Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.spaceXS,
                            vertical: AppDimensions.spaceXS,
                          ),
                          child: PromoCard(
                            promo: s.promos[index],
                            onTap: () => context.push(Routes.restaurantScreen),
                          ),
                        ),
                      ),
                    ),
                  ),

                // ── Categories Row ─────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.spaceMD,
                      AppDimensions.spaceMD,
                      AppDimensions.spaceMD,
                      AppDimensions.spaceXS,
                    ),
                    child: Text('Categories', style: textTheme.titleLarge),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 84,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.spaceMD),
                      itemCount: s.popularCuisines.length,
                      itemBuilder: (context, index) {
                        final cuisine = s.popularCuisines[index];
                        final isSelected = s.selectedCuisine == cuisine;
                        return GestureDetector(
                          onTap: () => notifier.selectCuisine(cuisine),
                          child: Container(
                            width: 84,
                            margin: const EdgeInsets.only(
                                right: AppDimensions.spaceSM),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? colors.primary
                                  : colors.primaryContainer,
                              borderRadius:
                                  BorderRadius.circular(AppDimensions.radiusMD),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(cuisine.emoji,
                                    style: const TextStyle(fontSize: 22)),
                                const SizedBox(height: 4),
                                Text(
                                  cuisine.displayName,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: isSelected
                                        ? colors.onPrimary
                                        : colors.onPrimaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // ── Horizontal Sections ────────────────────────────────────
                if (s.favoriteRestaurants.isNotEmpty)
                  ..._buildHorizontalSection(
                    context,
                    title: 'Your Favourites',
                    restaurants: s.favoriteRestaurants,
                    notifier: notifier,
                  ),
                ..._buildHorizontalSection(
                  context,
                  title: 'Fastest Delivery',
                  restaurants: s.fastestDelivery.take(6).toList(),
                  notifier: notifier,
                ),
                ..._buildHorizontalSection(
                  context,
                  title: 'Top Rated',
                  restaurants: s.topRated.take(6).toList(),
                  notifier: notifier,
                ),
                ..._buildHorizontalSection(
                  context,
                  title: 'New on Foodie',
                  restaurants: s.newOnFoodie.take(6).toList(),
                  notifier: notifier,
                ),

                // ── Order Again Quick Section ──────────────────────────────
                if (pastOrders.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppDimensions.spaceMD,
                        AppDimensions.spaceMD,
                        AppDimensions.spaceMD,
                        AppDimensions.spaceXS,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Order Again', style: textTheme.titleLarge),
                          TextButton(
                            onPressed: () => context.go(Routes.orderScreen),
                            child: const Text('See all'),
                          ),
                        ],
                      ),
                    ),
                  ),

                // ── Popular Near You (Vertical Feed) ───────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.spaceMD,
                      AppDimensions.spaceMD,
                      AppDimensions.spaceMD,
                      AppDimensions.spaceSM,
                    ),
                    child: Text('Popular Near You', style: textTheme.titleLarge),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spaceMD),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final restaurant = s.popularNearYou[index];
                        return Padding(
                          padding: const EdgeInsets.only(
                              bottom: AppDimensions.spaceMD),
                          child: RestaurantCard(
                            restaurant: restaurant,
                            isFavorited: notifier.isFavorite(restaurant.id),
                            variant: RestaurantCardVariant.big,
                            onFavoriteTap: () =>
                                notifier.favoriteRestaurant(restaurant.id),
                            onTap: () => context.pushNamed(
                              Routes.restaurantDetailScreenName,
                              extra: restaurant,
                            ),
                          ),
                        );
                      },
                      childCount: s.popularNearYou.length,
                    ),
                  ),
                ),
                if (s.isLoadingMore)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(AppDimensions.spaceMD),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                const SliverToBoxAdapter(
                    child: SizedBox(height: AppDimensions.spaceMD)),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SizedBox(
        height: 70,
        child: AppNavBar(
          currentIndex: 0,
          onTap: (index) {
            if (index == 0) return;
            if (index == 1) return context.go(Routes.restaurantScreen);
            if (index == 2) return context.go(Routes.cart);
            if (index == 3) return context.go(Routes.orderScreen);
            if (index == 4) return context.go(Routes.profileSetup);
          },
        ),
      ),
    );
  }

  List<Widget> _buildHorizontalSection(
    BuildContext context, {
    required String title,
    required List<Restaurant> restaurants,
    required HomeNotifier notifier,
  }) {
    if (restaurants.isEmpty) return const [];
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.spaceMD,
            AppDimensions.spaceMD,
            AppDimensions.spaceMD,
            AppDimensions.spaceSM,
          ),
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
      ),
      SliverToBoxAdapter(
        child: SizedBox(
          height: 290,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding:
                const EdgeInsets.symmetric(horizontal: AppDimensions.spaceMD),
            itemCount: restaurants.length,
            itemBuilder: (context, index) {
              final restaurant = restaurants[index];
              return Padding(
                padding: const EdgeInsets.only(right: AppDimensions.spaceMD),
                child: RestaurantCard(
                  restaurant: restaurant,
                  isFavorited: notifier.isFavorite(restaurant.id),
                  variant: RestaurantCardVariant.medium,
                  onFavoriteTap: () =>
                      notifier.favoriteRestaurant(restaurant.id),
                  onTap: () => context.pushNamed(
                    Routes.restaurantDetailScreenName,
                    extra: restaurant,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ];
  }
}

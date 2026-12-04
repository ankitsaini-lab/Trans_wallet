import 'package:flutter/material.dart';
import 'dart:async';
import 'package:lottie/lottie.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:transwallet/services/api_service.dart';
import 'package:transwallet/products/Dashboard screen/controllers/wallet_card_controller.dart';
import 'package:transwallet/products/Dashboard screen/dashboardscreen_Controller.dart';
import 'package:transwallet/products/Dashboard screen/models/wallet_card_model.dart';
import 'package:transwallet/products/Dashboard screen/widgets/dashboard_skeletons.dart';
import 'package:transwallet/widgets/premium_visa_card.dart';

import 'package:transwallet/widgets/constsize.dart';

class RealisticWalletWidget extends StatefulWidget {
  final WalletCardController controller;
  final void Function(int index)? onCardTap;

  const RealisticWalletWidget({
    super.key,
    required this.controller,
    this.onCardTap,
  });

  @override
  State<RealisticWalletWidget> createState() => _RealisticWalletWidgetState();
}

class _RealisticWalletWidgetState extends State<RealisticWalletWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _slideAnimation;

  int _previousIndex = 0;
  int _currentIndex = 0;

  Timer? _hintTimer;
  bool _showHint = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _setupAnimations();

    _currentIndex = widget.controller.selectedIndex.value;
    _previousIndex = _currentIndex;

    widget.controller.selectedIndex.listen((newIndex) {
      if (newIndex != _currentIndex && mounted) {
        bool wasClosed = _animController.value == 0.0;
        setState(() {
          _previousIndex = wasClosed ? newIndex : _currentIndex;
          _currentIndex = newIndex;
        });
        _animController.forward(from: 0.0);

        _resetInactivityTimer();
      }
    });

    _resetInactivityTimer();
  }

  void _resetInactivityTimer() {
    _hintTimer?.cancel();
    if (_showHint && mounted) {
      setState(() {
        _showHint = false;
      });
    }
    _hintTimer = Timer(const Duration(seconds: 15), () {
      if (mounted) {
        setState(() {
          _showHint = true;
        });
      }
    });
  }

  void _setupAnimations() {
    final CurvedAnimation slideCurve = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    );

    _slideAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(slideCurve);
  }

  double _getTiltAngle() {
    double t = _animController.value.clamp(0.0, 1.0);
    // Apply the easeInOutCubic curve
    t = Curves.easeInOutCubic.transform(t);

    // Mimic TweenSequence: 40% to -0.04, 60% back to 0.0
    if (t <= 0.4) {
      return (t / 0.4) * -0.04;
    } else {
      return (1.0 - ((t - 0.4) / 0.6)) * -0.04;
    }
  }

  bool _isBalanceRevealed = false;
  Timer? _balanceAutoHideTimer;

  void _toggleBalance() {
    if (_isBalanceRevealed) {
      _autoHideBalance();
    } else {
      _revealBalance();
    }
  }

  Future<void> _revealBalance() async {
    setState(() {
      _isBalanceRevealed = true;
    });

    _balanceAutoHideTimer?.cancel();
    _balanceAutoHideTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() {
          _isBalanceRevealed = false;
        });
      }
    });

    if (Get.isRegistered<ApiService>()) {
      final res = await ApiService.to.fetchWalletBalance();
      if (res != null &&
          res['balance'] != null &&
          Get.isRegistered<DashboardscreenController>()) {
        final num parsed = res['balance'] is num
            ? res['balance'] as num
            : num.tryParse(res['balance'].toString()) ?? 0;
        Get.find<DashboardscreenController>().totalBalance.value = parsed;
      }
      if (mounted) {
        setState(() {});
      }
    }
  }

  void _autoHideBalance() {
    _balanceAutoHideTimer?.cancel();
    setState(() {
      _isBalanceRevealed = false;
    });
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _balanceAutoHideTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    final double velocity = details.velocity.pixelsPerSecond.dy;
    if (velocity < -300) {
      widget.controller.nextCard();
    } else if (velocity > 300) {
      widget.controller.previousCard();
    }
  }

  String _getFormattedBalance() {
    num bal = 0;
    if (Get.isRegistered<DashboardscreenController>()) {
      bal = Get.find<DashboardscreenController>().totalBalance.value;
    } else if (GetStorage().read('balance') != null) {
      final stored = GetStorage().read('balance');
      if (stored is num) bal = stored;
    }
    return "₹ ${bal.toStringAsFixed(2)}";
  }

  Widget _buildBalanceAmount() {
    if (Get.isRegistered<DashboardscreenController>()) {
      // final dashCtrl = Get.find<DashboardscreenController>();
      // final hasStored = GetStorage().read('balance') != null;
      // if (!hasStored &&
      //     dashCtrl.totalBalance.value == 0 &&
      //     dashCtrl.isDashboardLoading.value) {
      //   return ShimmerEffect(
      //     baseColor: Colors.white.withValues(alpha: 0.25),
      //     highlightColor: Colors.white.withValues(alpha: 0.55),
      //     child: ShimmerBox(
      //       width: context.responsive(110),
      //       height: context.responsive(22),
      //       borderRadius: BorderRadius.circular(6),
      //       color: Colors.white.withValues(alpha: 0.35),
      //     ),
      //   );
      // }
    }
    return Text(
      _isBalanceRevealed ? _getFormattedBalance() : "₹ ••••••",
      style: TextStyle(
        color: const Color.fromRGBO(255, 255, 255, 1),
        fontSize: context.responsive(22),
        fontWeight: FontWeight.w500,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _resetInactivityTimer(),
      onPointerMove: (_) => _resetInactivityTimer(),
      behavior: HitTestBehavior.translucent,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double availableWidth = constraints.maxWidth > 440.0
              ? 440.0
              : constraints.maxWidth;
          final double cardHeight = (availableWidth - 100) / (90.60 / 60.98);
          final double walletContainerHeight = cardHeight + 85.0 + 45.0;

          return Obx(() {
            final cards = widget.controller.cards.toList();
            if (cards.isEmpty) {
              if (widget.controller.isError.value) {
                return Center(
                  child: WalletCardsAndBalanceSkeleton(
                    availableWidth: availableWidth,
                    cardHeight: cardHeight,
                    containerHeight: walletContainerHeight,
                    isError: true,
                    onRetry: () =>
                        widget.controller.fetchCardsFromApi(isRetry: true),
                  ),
                );
              }
              if (widget.controller.isLoading.value ||
                  (Get.isRegistered<DashboardscreenController>() &&
                      Get.find<DashboardscreenController>()
                          .isDashboardLoading
                          .value)) {
                return Center(
                  child: WalletCardsAndBalanceSkeleton(
                    availableWidth: availableWidth,
                    cardHeight: cardHeight,
                    containerHeight: walletContainerHeight,
                    isError: false,
                  ),
                );
              }
              return const SizedBox.shrink();
            }

            final int safeIndex = _currentIndex.clamp(0, cards.length - 1);
            final int safePrevIndex = _previousIndex.clamp(0, cards.length - 1);

            return Center(
              child: SizedBox(
                height: walletContainerHeight,
                width: availableWidth,
                child: GestureDetector(
                  onVerticalDragEnd: _handleVerticalDragEnd,
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedBuilder(
                    animation: _animController,
                    builder: (context, child) {
                      final List<Widget> stackLayers = [];

                      // 1. BACK LAYER: Tucked inactive cards (placed behind pocket)
                      for (int i = 0; i < cards.length; i++) {
                        if (i != safeIndex && i != safePrevIndex) {
                          stackLayers.add(
                            _buildTuckedCard(
                              i,
                              cards[i],
                              cards.length,
                              availableWidth,
                            ),
                          );
                        }
                      }

                      // 2. RETRACTING CARD: The card transitioning back into the wallet
                      if (safePrevIndex != safeIndex) {
                        stackLayers.add(
                          _buildRetractingCard(
                            safePrevIndex,
                            cards[safePrevIndex],
                            availableWidth,
                          ),
                        );
                      }

                      stackLayers.add(
                        Positioned(
                          bottom: context.responsive(45),
                          left: 0,
                          right: 0,
                          child: IgnorePointer(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: context.responsive(20),
                                vertical: context.responsive(10),
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color.fromRGBO(
                                        0,
                                        0,
                                        0,
                                        0.40,
                                      ),

                                      blurRadius: 35,

                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Image.asset(
                                  'assets/ChatGPT Image Aug 10, 2026, 12_42_26 PM.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                      stackLayers.add(
                        Positioned(
                          bottom: context.responsive(45),
                          left: 0,
                          right: 0,
                          child: IgnorePointer(
                            child: Container(
                              decoration: const BoxDecoration(
                                // boxShadow: [
                                //   BoxShadow(
                                //     color: Color.fromRGBO(0, 0, 0, 0.25),

                                //     blurRadius: 40,

                                //     offset: const Offset(0, 2),
                                //   ),
                                // ],
                              ),
                              child: Image.asset(
                                'assets/ChatGPT Image Aug 10, 2026, 12_42_26 PM.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      );

                      stackLayers.add(
                        _buildActiveCard(safeIndex, cards[safeIndex]),
                      );
                      stackLayers.add(
                        Positioned(
                          bottom: context.responsive(53),
                          left: 0,
                          right: 0,
                          child: IgnorePointer(
                            child: Image.asset(
                              'assets/frontwallet.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      );

                      stackLayers.add(
                        Positioned(
                          bottom: context.responsive(72),
                          left: 0,
                          right: 0,
                          child: Column(
                            children: [
                              Text(
                                "Total Balance",
                                style: TextStyle(
                                  color: const Color.fromRGBO(255, 255, 255, 1),
                                  fontSize: context.responsive(16),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: context.responsive(4)),
                              GestureDetector(
                                onTap: _toggleBalance,
                                behavior: HitTestBehavior.opaque,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _buildBalanceAmount(),
                                    SizedBox(width: context.responsive(8)),
                                    Container(
                                      decoration: const BoxDecoration(
                                        color: Color.fromRGBO(
                                          255,
                                          255,
                                          255,
                                          0.2,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Padding(
                                        padding: EdgeInsets.all(
                                          context.responsive(4.0),
                                        ),
                                        child: Icon(
                                          _isBalanceRevealed
                                              ? Icons.visibility_off_rounded
                                              : Icons.visibility_rounded,
                                          color: Colors.white,
                                          size: context.responsive(16),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: context.responsive(4)),
                            ],
                          ),
                        ),
                      );

                      stackLayers.add(
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: () => Get.toNamed('/all_cards'),
                            child: Center(
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: context.responsive(16),
                                  vertical: context.responsive(8),
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black,
                                  borderRadius: BorderRadius.circular(
                                    context.responsive(20),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      "Manage Cards", 
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: context.responsive(12),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Icon(
                                      Icons.arrow_forward_ios_outlined,
                                      color: Colors.white,
                                      size: context.responsive(12),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );

                      return Stack(
                        clipBehavior: Clip.none,
                        children: stackLayers,
                      );
                    },
                  ),
                ),
              ),
            );
          });
        },
      ),
    );
  }

  Widget _buildTuckedCard(
    int index,
    WalletCardModel card,
    int totalCards,
    double walletWidth,
  ) {
    final double maxVisibleStack = walletWidth * 0.42;

    final double stackSpacing = totalCards <= 1
        ? 0
        : (maxVisibleStack / (totalCards - 1)).clamp(
            walletWidth * 0.025,
            walletWidth * 0.043,
          );

    final double topOffset = (walletWidth * 0.005) + (index * stackSpacing);

    final double scale = totalCards <= 1
        ? 1.0
        : (1.0 - (index * 0.012)).clamp(0.88, 1.0);

    final double horizontalPadding =
        (walletWidth * 0.085 - (index * walletWidth * 0.007)).clamp(
          walletWidth * 0.045,
          walletWidth * 0.085,
        );

    return Positioned(
      top: topOffset,
      left: horizontalPadding,
      right: horizontalPadding,
      child: Transform.scale(
        scale: scale,
        child: GestureDetector(
          onTap: () => widget.controller.selectCard(index),
          child: PremiumVisaCard(
            cardNumber: card.cardNumber,
            cardHolder: card.cardHolder,
            expiryDate: card.expiry,
            cvv: "•••",
            isBlocked: card.isBlocked,
            isPermanentlyBlocked: card.isPermanentlyBlocked,
            bgImage: card.bgImage,
            brand: card.brand,
            useBlackLogos: card.useBlackLogos,
          ),
        ),
      ),
    );
  }

  // Card sliding BACK into wallet slot
  Widget _buildRetractingCard(
    int index,
    WalletCardModel card,
    double walletWidth,
  ) {
    final double progress = _slideAnimation.value;
    final int totalCards = widget.controller.cards.length;
    final double maxVisibleStack = walletWidth * 0.42;
    final double stackSpacing = totalCards <= 1
        ? 0
        : (maxVisibleStack / (totalCards - 1)).clamp(
            walletWidth * 0.025,
            walletWidth * 0.055,
          );
    final double targetTuckedTop =
        (walletWidth * 0.05) + (index * stackSpacing);
    final double topOffset = progress * targetTuckedTop;
    final double initialScale = 0.92 - (index * 0.03);
    final double scale = 1.0 - (progress * (1.0 - initialScale));
    final double tilt = (1.0 - progress) * -0.03;

    return Positioned(
      top: topOffset,
      left: context.responsive(28),
      right: context.responsive(28),
      child: Transform(
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateZ(tilt),
        alignment: Alignment.center,
        child: Transform.scale(
          scale: scale,
          child: PremiumVisaCard(
            cardNumber: card.cardNumber,
            cardHolder: card.cardHolder,
            expiryDate: card.expiry,
            cvv: "•••",
            isBlocked: card.isBlocked,
            isPermanentlyBlocked: card.isPermanentlyBlocked,
            bgImage: card.bgImage,
            brand: card.brand,
            useBlackLogos: card.useBlackLogos,
          ),
        ),
      ),
    );
  }

  Widget _buildActiveCard(int index, WalletCardModel card) {
    final double progress = _slideAnimation.value;
    final double initialTuckedTop = context.responsive(36.0);
    final double topOffset = initialTuckedTop * (0.35 - progress);
    final double initialScale = 0.98 - (index * 0.03);
    final double scale = initialScale + (progress * (1.0 - initialScale));
    final double tilt = _getTiltAngle();

    return Positioned(
      top: topOffset,
      left: context.responsive(26),
      right: context.responsive(26),
      child: Transform(
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateZ(tilt),
        alignment: Alignment.center,
        child: Transform.scale(
          scale: scale,
          child: GestureDetector(
            onTap: () {
              if (card.isPermanentlyBlocked) {
                widget.controller.showPermanentlyBlockedNotice();
                return;
              }
              if (card.isBlocked) {
                widget.controller.promptUnfreezeCard(index);
                return;
              }
              if (_animController.isAnimating) return;
              if (_animController.value > 0.0) {
                _animController.reverse();
              } else {
                _animController.forward(from: 0.0);
              }
            },
            onLongPress: () {
              if (card.isPermanentlyBlocked) {
                widget.controller.showPermanentlyBlockedNotice();
                return;
              }
              if (card.isBlocked) {
                widget.controller.promptUnfreezeCard(index);
                return;
              }
              if (widget.onCardTap != null) {
                widget.onCardTap!(index);
              }
            },
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(context.responsive(16)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18 * progress),
                    blurRadius: 20 * progress,
                    offset: Offset(0, 10 * progress),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  PremiumVisaCard(
                    cardNumber: card.cardNumber,
                    cardHolder: card.cardHolder,
                    expiryDate: card.expiry,
                    cvv: "•••",
                    isBlocked: card.isBlocked,
                    isPermanentlyBlocked: card.isPermanentlyBlocked,
                    bgImage: card.bgImage,
                    brand: card.brand,
                    useBlackLogos: card.useBlackLogos,
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: _showHint ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 500),
                        child: Stack(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.83),
                                borderRadius: BorderRadius.circular(
                                  context.responsive(16),
                                ),
                              ),
                            ),
                            Positioned(
                              top: context.responsive(-20),
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Lottie.asset(
                                  "assets/cardanimation_final.json",
                                  // 'assets/cardanimation.json',
                                  width: context.responsive(200),
                                  height: context.responsive(200),
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            Positioned(
                              top: context.responsive(10),
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Text(
                                  textAlign: TextAlign.center,
                                  "Swipe Up Next • Press & Hold",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: context.responsive(16),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AnimatedSwipeHintIcon extends StatefulWidget {
  const AnimatedSwipeHintIcon({super.key});
  @override
  State<AnimatedSwipeHintIcon> createState() => _AnimatedSwipeHintIconState();
}

class _AnimatedSwipeHintIconState extends State<AnimatedSwipeHintIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        // Opacity fades in at the start, stays, and fades out at the end
        double opacity = 1.0;
        if (_ctrl.value < 0.2) {
          opacity = _ctrl.value / 0.2;
        } else if (_ctrl.value > 0.8) {
          opacity = (1.0 - _ctrl.value) / 0.2;
        }

        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            // Moves from bottom (10) to top (-10)
            offset: Offset(0, 10 - (_ctrl.value * 20)),
            child: const Icon(
              Icons.touch_app_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
        );
      },
    );
  }
}

class AnimatedPressHintIcon extends StatefulWidget {
  const AnimatedPressHintIcon({super.key});
  @override
  State<AnimatedPressHintIcon> createState() => _AnimatedPressHintIconState();
}

class _AnimatedPressHintIconState extends State<AnimatedPressHintIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        // Ripple effect expands and fades out
        double rippleScale = 1.0 + (_ctrl.value * 1.5);
        double rippleOpacity = 1.0 - _ctrl.value;
        if (_ctrl.value < 0.2) rippleOpacity = 0.0; // Wait before rippling

        // Hand scales down (presses) and holds
        double handScale = 1.0;
        if (_ctrl.value > 0.1 && _ctrl.value < 0.8) {
          handScale = 0.8;
        } else if (_ctrl.value >= 0.8) {
          handScale = 0.8 + ((_ctrl.value - 0.8) / 0.2 * 0.2);
        } else {
          handScale = 1.0 - (_ctrl.value / 0.1 * 0.2);
        }

        return SizedBox(
          width: 24,
          height: 24,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_ctrl.value > 0.2)
                Opacity(
                  opacity: rippleOpacity,
                  child: Transform.scale(
                    scale: rippleScale,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ),
              Transform.scale(
                scale: handScale,
                child: const Icon(
                  Icons.touch_app_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:transwallet/widgets/notification_button.dart';
import 'package:transwallet/widgets/user_avatar.dart';
import 'package:transwallet/utilities/string_extensions.dart';
import 'package:transwallet/services/api_service.dart';
import 'package:transwallet/products/Dashboard%20screen/dashboardscreen_Controller.dart';
import 'package:transwallet/products/Wallet%20Screen/Add%20Money/addmoney_View.dart';
import 'package:transwallet/widgets/constsize.dart';
import 'package:transwallet/widgets/globalbottombar/Globalbottombar_View.dart';
import 'package:transwallet/products/Recharge and Bills/recharge_bills_screens.dart';

import 'package:transwallet/products/Dashboard%20screen/widgets/pressable_scale.dart';
import 'package:transwallet/products/Dashboard%20screen/widgets/bezier_chart_painter.dart';
import 'package:transwallet/products/Dashboard%20screen/widgets/premium_cards_section.dart';
import 'package:transwallet/products/Dashboard%20screen/widgets/quick_action_button.dart';
import 'package:transwallet/products/Dashboard screen/widgets/dashboard_skeletons.dart';
import 'package:transwallet/widgets/shimmer_widget.dart';
import 'package:transwallet/widgets/app_snackbar.dart';

class DashboardscreenView extends StatefulWidget {
  const DashboardscreenView({super.key});

  @override
  State<DashboardscreenView> createState() => _DashboardscreenViewState();
}

class _DashboardscreenViewState extends State<DashboardscreenView> {
  int _backPressCount = 0;
  DateTime? _lastBackPressTime;

  late final ScrollController _scrollController;

  DashboardscreenController get _controller {
    if (!Get.isRegistered<DashboardscreenController>()) {
      Get.lazyPut<DashboardscreenController>(() => DashboardscreenController());
    }
    return Get.find<DashboardscreenController>();
  }

  DashboardscreenController get controller => _controller;

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    try {
      final offset = _scrollController.offset;
      if (offset > 10) {
        if (!_controller.isScrolled.value) {
          _controller.isScrolled.value = true;
        }
      } else {
        if (_controller.isScrolled.value) {
          _controller.isScrolled.value = false;
        }
      }
    } catch (_) {}
  }

  void _handleBackPress() {
    final now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _backPressCount = 1;
      _lastBackPressTime = now;
      AppSnackbar.info("Press back 2 more times to exit app");
      return;
    }

    _backPressCount++;
    _lastBackPressTime = now;

    if (_backPressCount == 2) {
      AppSnackbar.info("Press back 1 more time to exit app");
    } else if (_backPressCount >= 3) {
      SystemNavigator.pop();
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    final ctrl = _controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ctrl.checkPendingVkycOnView();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    if (GetStorage().read('pending_vkyc_success_dialog') == true ||
        (Get.arguments is Map && Get.arguments['showVkycSuccess'] == true)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          controller.checkPendingVkycOnView();
        }
      });
    }

    final String greeting = _getGreeting();
    final box = GetStorage();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Scaffold(
        extendBody: true,
        backgroundColor: Colors.white,
        bottomNavigationBar: GlobalbottombarView(seletedIndex: 0.obs),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: Colors.transparent,
          elevation: 0,
          toolbarHeight: context.responsive(80),
          systemOverlayStyle: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
          flexibleSpace: Obx(
            () => AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              decoration: BoxDecoration(
                gradient: controller.isScrolled.value
                    ? appBarGradient
                    : headerGradient,
              ),
            ),
          ),
          title: _animateWidget(
            delayIndex: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          Get.offNamed("/profileview");
                        },
                        child: UserAvatar(size: 48),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              greeting,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: secondaryText,
                                fontSize: context.responsive(13),
                                fontWeight: FontWeight.w500,
                                letterSpacing: -0.1,
                              ),
                            ),
                            Obx(() {
                              final name = controller.userName.value.isNotEmpty
                                  ? controller.userName.value
                                  : (box.read('name')?.toString() ?? '');
                              if (name.isEmpty &&
                                  controller.isDashboardLoading.value) {
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    top: 4,
                                    bottom: 2,
                                  ),
                                  child: ShimmerEffect(
                                    child: ShimmerBox(
                                      width: context.responsive(110),
                                      height: context.responsive(16),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                );
                              }
                              return Text(
                                formatUserName(name),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: context.responsive(16),
                                  letterSpacing: -0.4,
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Row(children: [const NotificationButton()]),
              ],
            ),
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: primaryRed,
            backgroundColor: Colors.white,
            onRefresh: () => controller.refreshDashboardData(force: true),
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 180,
                    child: ClipRRect(
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.elliptical(context.screenWidth, 50),
                      ),
                      child: Image.asset(
                        "assets/dashboardbg.png",
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Divider(color: Color.fromRGBO(0, 0, 0, 0.1), height: 1),
                        height40,

                        _animateWidget(
                          delayIndex: 1,
                          child: const PremiumCardsSection(),
                        ),

                        Obx(() {
                          if (!controller.isMpinSet.value) {
                            return _animateWidget(
                              delayIndex: 4,
                              child: _buildMpinBanner(),
                            );
                          }
                          if (controller.isFullKycCompleted.value) {
                            return const SizedBox.shrink();
                          }
                          return _animateWidget(
                            delayIndex: 4,
                            child: _buildKycBanner(),
                          );
                        }),

                        _animateWidget(
                          delayIndex: 2,
                          child: _buildQuickActions(),
                        ),

                        // height30,

                        // _animateWidget(
                        //   delayIndex: 3,
                        //   child: _buildRechargeAndBillsSection(),
                        // ),
                        height30,

                        _animateWidget(
                          delayIndex: 5,
                          child: _buildAnalyticsSection(),
                        ),

                        height30,

                        _animateWidget(
                          delayIndex: 6,
                          child: _buildRecentTransactionsSection(),
                        ),

                        // height30,

                        // _animateWidget(
                        //   delayIndex: 7,
                        //   child: _buildOffersSection(),
                        // ),
                        SizedBox(height: context.responsive(140)),
                      ],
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

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return "Good Morning";
    } else if (hour < 17) {
      return "Good Afternoon";
    } else {
      return "Good Evening";
    }
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Obx(() {
                final isFullKyc = controller.isFullKycCompleted.value;
                final isFrozen = controller.isCardFrozen;
                final isPermBlocked = controller.isCardPermanentlyBlocked;
                final bool canSendMoney =
                    isFullKyc && !isFrozen && !isPermBlocked;

                return QuickActionButton(
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Opacity(
                        opacity: canSendMoney ? 1.0 : 0.45,
                        child: Image.asset(
                          "assets/sendmoney.png",
                          height: 50,
                          width: 44,
                        ),
                      ),
                      if (!canSendMoney)
                        Positioned(
                          top: -2,
                          right: -4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: isFrozen
                                  ? primaryRed
                                  : (isPermBlocked
                                        ? const Color(0xFFDC2626)
                                        : const Color(0xFFD97706)),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isFrozen
                                  ? Icons.lock_rounded
                                  : (isPermBlocked
                                        ? Icons.block_rounded
                                        : Icons.lock_rounded),
                              color: Colors.white,
                              size: 11,
                            ),
                          ),
                        ),
                    ],
                  ),
                  label: "Send Money",
                  onTap: () {
                    if (isFrozen) {
                      controller.showCardFrozenSendMoneyNotice();
                    } else if (isPermBlocked) {
                      controller.showPermanentlyBlockedSendMoneyNotice();
                    } else if (!isFullKyc) {
                      controller.showFullKycRequiredSendMoneyNotice();
                    } else {
                      Get.toNamed("/sendmoney");
                    }
                  },
                );
              }),
            ),

            const SizedBox(width: 12),
            Expanded(
              child: Obx(() {
                final isBlocked = controller.isCardPermanentlyBlocked;
                return QuickActionButton(
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Opacity(
                        opacity: isBlocked ? 0.45 : 1.0,
                        child: Image.asset(
                          "assets/addmoney.png",
                          height: 50,
                          width: 44,
                        ),
                      ),
                      if (isBlocked)
                        Positioned(
                          top: -2,
                          right: -4,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.block,
                              color: Colors.white,
                              size: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                  label: "Add Money",
                  onTap: _openTopUpSheet,
                );
              }),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: QuickActionButton(
                icon: Image.asset(
                  "assets/transaction.png",
                  height: 50,
                  width: 44,
                ),
                label: "Transactions",
                onTap: () => Get.toNamed("/history"),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRechargeAndBillsSection() {
    final items = [
      {
        "icon": "assets/recharge.svg",
        "label": "Recharge",
        "color": utilitiesFillColor,
        "route": "/mobile_recharge",
      },
      {
        "icon": "assets/Electricity.svg",
        "label": "Electricity",
        "color": utilitiesFillColor,
        "route": "/electricity_bill",
      },
      {
        "icon": "assets/fastag.svg",
        "label": "Fastag",
        "color": utilitiesFillColor,
        "route": "/fastag_recharge",
      },
      {
        "icon": "assets/Gas.svg",
        "label": "Gas",
        "color": utilitiesFillColor,
        "route": "/gas_bill",
      },
      {
        "icon": "assets/Broadband.svg",
        "label": "Broadband",
        "color": utilitiesFillColor,
        "route": "/broadband_bill",
      },
      {
        "icon": "assets/water.svg",
        "label": "Water",
        "color": utilitiesFillColor,
        "route": "/water_bill",
      },
      {
        "icon": "assets/tuition.svg",
        "label": "Tuition",
        "color": utilitiesFillColor,
        "route": "/tuition_fees",
      },
      {
        "icon": "assets/more.svg",
        "label": "More",
        "color": utilitiesFillColor,
        "route": "/pay_bill",
      },
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final scale = (width / 380.0).clamp(0.85, 1.15);

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.elliptical(150, 23),
              topRight: Radius.elliptical(150, 23),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.13),
                blurRadius: 10,
                spreadRadius: 0,
                offset: const Offset(2, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                height14,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Utilities & Bills",
                      style: TextStyle(
                        color: textColor,
                        fontSize: context.responsive(18),
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0,
                      ),
                    ),
                    // GestureDetector(
                    //   onTap: () => Get.to(
                    //     () => const PayBillScreen(),
                    //     transition: Transition.cupertino,
                    //   ),
                    //   child: const Row(
                    //     children: [
                    //       Text(
                    //         'View More',
                    //         style: TextStyle(
                    //           color: Colors.black,
                    //           fontSize: 14,
                    //           fontWeight: FontWeight.bold,
                    //         ),
                    //       ),
                    //       SizedBox(width: 4),
                    //       Icon(
                    //         Icons.arrow_forward_ios_rounded,
                    //         color: Colors.black,
                    //         size: 14,
                    //       ),
                    //     ],
                    //   ),
                    // ),
                  ],
                ),
                height14,
                Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: items
                          .take(4)
                          .map((item) => _buildGridItem(item, scale))
                          .toList(),
                    ),
                    SizedBox(height: 16 * scale),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: items
                          .skip(4)
                          .take(4)
                          .map((item) => _buildGridItem(item, scale))
                          .toList(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGridItem(Map<String, dynamic> item, double scale) {
    final color = item["color"] as Color;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: PressableScale(
          onTap: () {
            final route = item["route"];
            if (route != null) {
              Get.toNamed(route as String);
            }
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 56 * scale,
                width: 56 * scale,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: utilitiesBorderColor, width: 1),
                ),
                child: Center(
                  child: SvgPicture.asset(
                    item["icon"] as String,
                    height: 24 * scale,
                    width: 24 * scale,
                  ),
                ),
              ),
              SizedBox(height: 8 * scale),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  item["label"] as String,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13 * scale,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBillersSection() {
    final billers = [
      {
        "icon": Icons.bolt_rounded,
        "label": "Electricity",
        "color": const Color(0xFFFFA726),
      },
      {
        "icon": Icons.phone_android_rounded,
        "label": "Mobile",
        "color": const Color(0xFF42A5F5),
      },
      {
        "icon": Icons.tv_rounded,
        "label": "DTH",
        "color": const Color(0xFF7E57C2),
      },
      {
        "icon": Icons.water_drop_rounded,
        "label": "Water",
        "color": const Color(0xFF26C6DA),
      },
      {
        "icon": Icons.local_gas_station_rounded,
        "label": "Gas",
        "color": const Color(0xFF66BB6A),
      },
      {
        "icon": Icons.wifi_rounded,
        "label": "Broadband",
        "color": const Color(0xFFEF5350),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Pay Bills",
              style: TextStyle(
                color: textColor,
                fontSize: context.responsive(18),
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            TextButton(
              onPressed: () => _showComingSoonBottomSheet("All Billers"),
              child: Text(
                "See All",
                style: TextStyle(
                  color: primaryRed,
                  fontWeight: FontWeight.bold,
                  fontSize: context.responsive(14),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: billers.map((b) {
              final color = b["color"] as Color;
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: () => _showComingSoonBottomSheet(b["label"] as String),
                  child: Column(
                    children: [
                      Container(
                        height: 58,
                        width: 58,
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: color.withOpacity(0.18),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          b["icon"] as IconData,
                          color: color,
                          size: 26,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        b["label"] as String,
                        style: TextStyle(
                          color: textColor,
                          fontSize: context.responsive(11),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildMpinBanner() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: PressableScale(
        onTap: () => Get.toNamed("/create_mpin"),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF9E6),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFFFD591), width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.05),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFE7BA),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  color: Color(0xFFD46B08),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Set Up Your 4-Digit MPIN",
                      style: TextStyle(
                        fontSize: context.responsive(14),
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "Required to view card details, send money, and secure your wallet.",
                      style: TextStyle(
                        fontSize: context.responsive(11.5),
                        color: Colors.grey.shade700,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  "Set Up",
                  style: TextStyle(
                    fontSize: context.responsive(12),
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKycBanner() {
    final controller = _controller;
    if (controller.isFullKycCompleted.value) {
      return const SizedBox.shrink();
    }

    final bool isUnderReview = controller.isKycUnderReview.value;

    final String title = isUnderReview
        ? "KYC Verification Under Review"
        : "Complete your Full KYC";
    final String subtitle = isUnderReview
        ? "Your Video KYC is being reviewed.\nExpected completion: 24–48 hours."
        : "Unlock higher wallet limits and \npremium benefits.";
    final String buttonText = isUnderReview ? "Under Review" : "Verify";
    final Color buttonColor = isUnderReview
        ? const Color(0xFFD97706)
        : primaryRed;

    return Padding(
      padding: const EdgeInsets.only(bottom: 30),
      child: PressableScale(
        onTap: () => Get.toNamed("/updateKyc"),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: 1.5),
            image: const DecorationImage(
              image: AssetImage("assets/fullKyc.png"),
              fit: BoxFit.cover,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color.fromRGBO(0, 0, 0, 0.09),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: context.responsive(16),
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: context.responsive(12),
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                    height10,
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: buttonColor,
                        borderRadius: BorderRadius.circular(50),
                        boxShadow: [
                          BoxShadow(
                            color: buttonColor.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (isUnderReview) ...[
                            const Icon(
                              Icons.pending_actions_rounded,
                              color: Colors.white,
                              size: 13,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            buttonText,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: context.responsive(13),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.white,
                            size: 12,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyticsSection() {
    final controller = _controller;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Obx(() {
              final metric = controller.selectedAnalyticsMetric.value;

              return Text(
                "Analytics",
                style: TextStyle(
                  color: textColor,
                  fontSize: context.responsive(18),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                ),
              );
            }),
            GestureDetector(
              onTap: () => _showAnalyticsMonthPicker(context, controller),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade300, width: 1),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: textColor,
                    ),
                    const SizedBox(width: 4),
                    Obx(
                      () => Text(
                        controller.selectedAnalyticsMonthDisplay,
                        style: TextStyle(
                          color: textColor,
                          fontSize: context.responsive(12),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.keyboard_arrow_down,
                      size: 16,
                      color: textColor,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Obx(() {
          if (controller.isAnalyticsError.value &&
              controller.weeklyAnalytics.isEmpty) {
            return AnalyticsErrorView(
              onRetry: () => controller.fetchTransactionAnalytics(
                month: controller.selectedAnalyticsMonth.value.isNotEmpty
                    ? controller.selectedAnalyticsMonth.value
                    : null,
                isRetry: true,
              ),
            );
          }

          if ((controller.isAnalyticsLoading.value ||
                  controller.isDashboardLoading.value) &&
              controller.weeklyAnalytics.isEmpty) {
            return const AnalyticsSkeleton();
          }

          return Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(0, 20, 0, 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: borderColor, width: 1),
              boxShadow: [
                BoxShadow(
                  color: const Color.fromRGBO(0, 0, 0, 0.08),
                  blurRadius: 5,
                  spreadRadius: 0,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Obx(() {
                    final activeMetric =
                        controller.selectedAnalyticsMetric.value;
                    final bool isCredit =
                        activeMetric == "Credit" ||
                        activeMetric == "Received" ||
                        activeMetric == "Income";
                    return Row(
                      children: [
                        _buildMetricFilterChip(
                          label: "Credit",
                          isActive: isCredit,
                          activeColor: const Color(0xFF10B981),
                          imagePath: "assets/Income.png",
                          onTap: () {
                            HapticFeedback.lightImpact();
                            controller.selectedAnalyticsMetric.value = "Credit";
                          },
                        ),
                        const SizedBox(width: 8),
                        _buildMetricFilterChip(
                          label: "Debit",
                          isActive: !isCredit,
                          imagePath: "assets/expense.png",
                          activeColor: const Color(0xFFFF4500),
                          onTap: () {
                            HapticFeedback.lightImpact();
                            controller.selectedAnalyticsMetric.value = "Debit";
                          },
                        ),
                      ],
                    );
                  }),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Obx(() {
                    final activeMetric =
                        controller.selectedAnalyticsMetric.value;
                    final bool isCredit =
                        activeMetric == "Credit" ||
                        activeMetric == "Received" ||
                        activeMetric == "Income";
                    final weekly = controller.weeklyAnalytics;
                    final List<double> values = [];
                    if (weekly.isNotEmpty) {
                      for (var w in weekly) {
                        double val = 0.0;
                        if (isCredit) {
                          if (w['income'] != null && (w['income'] as num) > 0) {
                            val = (w['income'] as num).toDouble();
                          }
                        } else {
                          if (w['expenses'] != null &&
                              (w['expenses'] as num) > 0) {
                            val = (w['expenses'] as num).toDouble();
                          }
                        }
                        values.add(val);
                      }
                    } else {
                      values.addAll([0.0, 0.0, 0.0, 0.0]);
                    }

                    final Color chartLineColor = isCredit
                        ? const Color(0xFF10B981)
                        : primaryRed;

                    final String displayMetric = isCredit ? "Credit" : "Debit";
                    final String noDataMsg =
                        "No $displayMetric data for this period";

                    final selectedIdx = controller.selectedAnalyticsWeek.value;
                    String? tooltip;
                    if (selectedIdx >= 0 && selectedIdx < values.length) {
                      tooltip =
                          "W${selectedIdx + 1} ($displayMetric): ₹${values[selectedIdx].toStringAsFixed(0)}";
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final chartWidth = constraints.maxWidth;
                        final count = values.isNotEmpty ? values.length : 4;
                        final stepX = count > 1
                            ? chartWidth / (count - 1)
                            : chartWidth;

                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (details) {
                            final idx = (details.localPosition.dx / stepX)
                                .round()
                                .clamp(0, count - 1);
                            HapticFeedback.selectionClick();
                            controller.selectedAnalyticsWeek.value = idx;
                            // _showWeeklyTransactionsModal(
                            //   context,
                            //   controller,
                            //   idx,
                            // );
                          },
                          onPanUpdate: (details) {
                            final idx = (details.localPosition.dx / stepX)
                                .round()
                                .clamp(0, count - 1);
                            if (controller.selectedAnalyticsWeek.value != idx) {
                              HapticFeedback.selectionClick();
                              controller.selectedAnalyticsWeek.value = idx;
                            }
                          },
                          onPanEnd: (_) {
                            final idx = controller.selectedAnalyticsWeek.value;
                            if (idx >= 0 && idx < count) {
                              // _showWeeklyTransactionsModal(
                              //   context,
                              //   controller,
                              //   idx,
                              // );
                            }
                          },
                          child: SizedBox(
                            height: 100,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: BezierChartPainter(
                                values: values,
                                selectedIndex: selectedIdx >= 0
                                    ? selectedIdx
                                    : null,
                                tooltipText: tooltip,
                                lineColor: chartLineColor,
                                noDataMessage: noDataMsg,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  }),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Obx(() {
                    final weekly = controller.weeklyAnalytics;
                    final List<String> labels = weekly.isNotEmpty
                        ? weekly
                              .map((w) => (w['label'] ?? '').toString())
                              .toList()
                        : ["W1", "W2", "W3", "W4"];
                    final selectedIdx = controller.selectedAnalyticsWeek.value;

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(labels.length, (idx) {
                        final isSelected = selectedIdx == idx;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.lightImpact();
                            controller.selectedAnalyticsWeek.value = idx;
                            // _showWeeklyTransactionsModal(
                            //   context,
                            //   controller,
                            //   idx,
                            // );
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? lightprimaryred
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? primaryRed
                                    : const Color(0xFFE2E8F0),
                                width: 1,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: primaryRed.withValues(
                                          alpha: 0.12,
                                        ),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Text(
                              labels[idx],
                              style: TextStyle(
                                color: isSelected
                                    ? primaryRed
                                    : const Color(0xFF475569),
                                fontSize: context.responsive(12.5),
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        );
                      }),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                // Helper tap banner to view transactions
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Obx(() {
                    final selIdx = controller.selectedAnalyticsWeek.value;
                    return Center(
                      child: GestureDetector(
                        onTap: () {
                          final idx = selIdx >= 0 ? selIdx : 0;
                          _showWeeklyTransactionsModal(
                            context,
                            controller,
                            idx,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.touch_app_outlined,
                                size: 13,
                                color: primaryRed,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                selIdx >= 0
                                    ? "View Week ${selIdx + 1} Transactions"
                                    : "Tap graph or week to view transactions",
                                style: const TextStyle(
                                  color: Color(0xFF475569),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 14,
                                color: Color(0xFF94A3B8),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Divider(
                    color: Colors.grey.shade200,
                    thickness: 1,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Obx(() {
                    final selIdx = controller.selectedAnalyticsWeek.value;
                    double inc = controller.totalIncome.value;
                    double exp = controller.totalExpenses.value;

                    if (selIdx >= 0 &&
                        selIdx < controller.weeklyAnalytics.length) {
                      final w = controller.weeklyAnalytics[selIdx];
                      exp = (w['expenses'] is num)
                          ? (w['expenses'] as num).toDouble()
                          : 0.0;
                      inc = (w['income'] is num)
                          ? (w['income'] as num).toDouble()
                          : 0.0;
                    }

                    final incomeStr = "₹${inc.toStringAsFixed(0)}";
                    final expenseStr = "₹${exp.toStringAsFixed(0)}";

                    return Column(
                      children: [
                        if (selIdx >= 0)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Week ${selIdx + 1} Breakdown",
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () =>
                                      controller.selectedAnalyticsWeek.value =
                                          -1,
                                  child: const Text(
                                    "Show Month Total",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: primaryRed,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: _buildStatItem(
                                "Credit",
                                incomeStr,
                                const Color(0xFF10B981),
                                isSelected:
                                    controller.selectedAnalyticsMetric.value ==
                                        "Credit" ||
                                    controller.selectedAnalyticsMetric.value ==
                                        "Received" ||
                                    controller.selectedAnalyticsMetric.value ==
                                        "Income",
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  controller.selectedAnalyticsMetric.value =
                                      "Credit";
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildStatItem(
                                "Debit",
                                expenseStr,
                                const Color(0xFFFF4500),
                                isSelected:
                                    controller.selectedAnalyticsMetric.value ==
                                        "Debit" ||
                                    controller.selectedAnalyticsMetric.value ==
                                        "Spent" ||
                                    controller.selectedAnalyticsMetric.value ==
                                        "Expenses",
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  controller.selectedAnalyticsMetric.value =
                                      "Debit";
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  void _showWeeklyTransactionsModal(
    BuildContext context,
    DashboardscreenController controller,
    int initialWeekIndex,
  ) {
    controller.selectedAnalyticsWeek.value = initialWeekIndex;
    controller.loadTransactionsForWeek(initialWeekIndex);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.78,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              // Drag handle
              Center(
                child: Container(
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Modal Header with selected week info
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Obx(() {
                  final selWeek = controller.selectedAnalyticsWeek.value;
                  final info = controller.getWeekDateRange(
                    selWeek >= 0 ? selWeek : 0,
                  );
                  return Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: lightprimaryred,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.bar_chart_rounded,
                          color: primaryRed,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Week ${(selWeek >= 0 ? selWeek : 0) + 1} Transactions",
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              info['displayRange']?.toString() ?? "",
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: secondaryText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: textColor),
                        splashRadius: 20,
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  );
                }),
              ),

              const SizedBox(height: 14),

              // Segmented Week Switcher (W1, W2, W3, W4 tabs)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Obx(() {
                  final selWeek = controller.selectedAnalyticsWeek.value;
                  const tabs = [
                    {"label": "W1", "range": "1 - 7"},
                    {"label": "W2", "range": "8 - 14"},
                    {"label": "W3", "range": "15 - 21"},
                    {"label": "W4", "range": "22+"},
                  ];

                  return Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: List.generate(tabs.length, (idx) {
                        final isSelected = (selWeek == idx);
                        return Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (selWeek != idx) {
                                HapticFeedback.selectionClick();
                                controller.selectedAnalyticsWeek.value = idx;
                                controller.loadTransactionsForWeek(idx);
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? primaryRed
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: primaryRed.withValues(
                                            alpha: 0.3,
                                          ),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    tabs[idx]['label']!,
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF475569),
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    tabs[idx]['range']!,
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.white70
                                          : const Color(0xFF94A3B8),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 14),

              // Weekly Summary Stats Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Obx(() {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildModalStat(
                          "Debit",
                          "₹${controller.weekExpenses.value.toStringAsFixed(0)}",
                          const Color(0xFFFF4500),
                          Icons.arrow_outward_rounded,
                        ),
                        Container(
                          height: 28,
                          width: 1,
                          color: const Color(0xFFE2E8F0),
                        ),
                        _buildModalStat(
                          "Credit",
                          "₹${controller.weekIncome.value.toStringAsFixed(0)}",
                          const Color(0xFF10B981),
                          Icons.south_west_rounded,
                        ),
                      ],
                    ),
                  );
                }),
              ),

              const SizedBox(height: 12),

              // Transactions Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 4,
                ),
                child: Obx(() {
                  final count = controller.weeklyTransactionsList.length;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Transactions ($count)",
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      if (controller.isWeeklyTxLoading.value)
                        const SizedBox(
                          height: 14,
                          width: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: primaryRed,
                          ),
                        ),
                    ],
                  );
                }),
              ),

              const Divider(height: 12, color: borderColor),

              // Transactions List
              Expanded(
                child: Obx(() {
                  if (controller.isWeeklyTxLoading.value &&
                      controller.weeklyTransactionsList.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(color: primaryRed),
                    );
                  }

                  final list = controller.weeklyTransactionsList;
                  if (list.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              height: 60,
                              width: 60,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF1F5F9),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.receipt_long_rounded,
                                size: 28,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              "No Transactions in This Week",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              "No spending or deposits were found for this selected week range.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: list.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (context, index) {
                      final tx = list[index];
                      final bool isCredit = tx['isCredit'] == true;
                      final bool isFailed = tx['isFailed'] == true;

                      return InkWell(
                        onTap: () {
                          Get.toNamed(
                            "/transactiondetails",
                            arguments: {"tx": tx},
                          );
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                height: 44,
                                width: 44,
                                decoration: BoxDecoration(
                                  color: isCredit
                                      ? const Color(
                                          0xFF10B981,
                                        ).withValues(alpha: 0.1)
                                      : const Color(
                                          0xFFFF4500,
                                        ).withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  isCredit
                                      ? Icons.south_west_rounded
                                      : Icons.arrow_outward_rounded,
                                  color: isCredit
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFFFF4500),
                                  size: 19,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tx['title']?.toString() ?? "Transaction",
                                      style: const TextStyle(
                                        color: textColor,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      tx['subtitle']?.toString() ?? "",
                                      style: const TextStyle(
                                        color: secondaryText,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    tx['amount']?.toString() ?? "",
                                    style: TextStyle(
                                      color: isCredit
                                          ? const Color(0xFF10B981)
                                          : const Color(0xFFFF4500),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                  if (isFailed) ...[
                                    const SizedBox(height: 3),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(
                                          0xFFFF4500,
                                        ).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        "Failed",
                                        style: TextStyle(
                                          color: Color(0xFFFF4500),
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: Color(0xFFCBD5E1),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildModalStat(
    String label,
    String value,
    Color color,
    IconData icon,
  ) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 14.5,
          ),
        ),
      ],
    );
  }

  void _showAnalyticsMonthPicker(
    BuildContext context,
    DashboardscreenController controller,
  ) {
    final now = DateTime.now();
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final List<Map<String, String>> options = [
      {'label': 'This Month', 'val': ''},
    ];

    // Show only the last 6 months from the current month
    for (int i = 0; i < 6; i++) {
      final date = DateTime(now.year, now.month - i, 1);
      final monthStr = "${date.year}-${date.month.toString().padLeft(2, '0')}";
      final display = "${monthNames[date.month - 1]} ${date.year}";
      if (i == 0) {
        options[0]['val'] = monthStr;
      } else {
        options.add({'label': display, 'val': monthStr});
      }
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Select Analytics Month",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (context, idx) {
                    final opt = options[idx];
                    final isSelected =
                        controller.selectedAnalyticsMonth.value == opt['val'] ||
                        (idx == 0 &&
                            controller.selectedAnalyticsMonth.value.isEmpty);
                    return ListTile(
                      dense: true,
                      title: Text(
                        opt['label']!,
                        style: TextStyle(
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected ? primaryRed : Colors.black,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check, color: primaryRed, size: 18)
                          : null,
                      onTap: () {
                        Navigator.pop(context);
                        controller.fetchTransactionAnalytics(month: opt['val']);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    Color indicatorColor, {
    bool isSelected = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? indicatorColor.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? indicatorColor.withValues(alpha: 0.35)
                : Colors.transparent,
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 8,
                  width: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: indicatorColor,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? indicatorColor : Colors.grey,
                    fontSize: context.responsive(13),
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                color: isSelected ? indicatorColor : textColor,
                fontSize: context.responsive(16),
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricFilterChip({
    required String label,
    required bool isActive,
    required Color activeColor,
    required String imagePath,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: isActive
                ? activeColor.withValues(alpha: 0.12)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive ? activeColor : const Color(0xFFE2E8F0),
              width: isActive ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (imagePath.isNotEmpty) ...[
                Image.asset(
                  imagePath,
                  height: context.responsive(18),
                  width: context.responsive(18),
                  fit: BoxFit.contain,
                ),
                SizedBox(width: context.responsive(6)),
              ],
              Text(
                label,
                style: TextStyle(
                  color: isActive ? activeColor : const Color(0xFF64748B),
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentTransactionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Recent Transactions",
              style: TextStyle(
                color: textColor,
                fontSize: context.responsive(18),
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
              ),
            ),
            GestureDetector(
              onTap: () {
                Get.toNamed("/history");
              },
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.responsive(12),
                  vertical: context.responsive(6),
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Text(
                      "All",
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w600,
                        fontSize: context.responsive(13),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: context.responsive(12),
                      color: textColor,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: const Color.fromRGBO(0, 0, 0, 0.08),
                blurRadius: 5,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Obx(() {
            final controller = _controller;

            if (controller.isTransactionsError.value &&
                controller.recentTransactions.isEmpty) {
              return RecentTransactionsErrorView(
                onRetry: () =>
                    controller.fetchRecentTransactions(isRetry: true),
                message: controller.transactionsErrorMessage.value.isNotEmpty
                    ? controller.transactionsErrorMessage.value
                    : null,
              );
            }

            if ((controller.isTransactionsLoading.value ||
                    controller.isDashboardLoading.value) &&
                controller.recentTransactions.isEmpty) {
              return const RecentTransactionsSkeleton(count: 4);
            }
            final txList = controller.recentTransactions;

            if (txList.isEmpty) {
              final bool isServerDown =
                  Get.isRegistered<ApiService>() &&
                  ApiService.to.isServerDown.value;

              if (isServerDown) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 30,
                    horizontal: 20,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 52,
                        width: 52,
                        decoration: BoxDecoration(
                          color: primaryLightYellow.withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.cloud_off_rounded,
                          size: 24,
                          color: Color(0xFFB45309),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "Unable to Load Transactions",
                        style: TextStyle(
                          color: textColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Server connection unavailable. Pull down to refresh.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 32,
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              controller.refreshDashboardData(force: true),
                          icon: const Icon(Icons.refresh_rounded, size: 14),
                          label: const Text(
                            "Retry",
                            style: TextStyle(fontSize: 12),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryYellow,
                            foregroundColor: Colors.black,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 36,
                  horizontal: 20,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      height: 56,
                      width: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.receipt_long_outlined,
                        size: 26,
                        color: Color(0xFF9CA3AF),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "No Transactions Yet",
                      style: TextStyle(
                        color: textColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Your recent transactions will appear here",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: List.generate(txList.length > 5 ? 5 : txList.length, (
                index,
              ) {
                final tx = txList[index];
                final bool isCredit = tx['isCredit'] == true;
                return _buildTransactionItem(
                  icon: isCredit
                      ? Icons.south_west_rounded
                      : Icons.arrow_outward_rounded,
                  iconColor: isCredit
                      ? const Color(0xFF059669)
                      : const Color(0xFFD84315),
                  iconBgColor: isCredit
                      ? const Color(0xFF059669).withOpacity(0.08)
                      : const Color(0xFFD84315).withOpacity(0.08),
                  title: (tx['title']?.toString() ?? "Transaction").safeUtf16(),
                  subtitle: (tx['subtitle']?.toString() ?? "").safeUtf16(),
                  amount: (tx['amount']?.toString() ?? "").safeUtf16(),
                  amountColor: isCredit
                      ? const Color(0xFF059669)
                      : const Color(0xFFD84315),
                  isFailed: tx['isFailed'] == true,
                  isLast: index == (txList.length > 5 ? 4 : txList.length - 1),
                );
              }),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildTransactionItem({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    required String amount,
    required Color amountColor,
    bool isFailed = false,
    required bool isLast,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: context.responsive(48),
                width: context.responsive(48),
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  color: iconColor,
                  size: context.responsive(20),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.safeUtf16(),
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w700,
                        fontSize: context.responsive(16),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle.safeUtf16(),
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: context.responsive(13),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    amount.safeUtf16(),
                    style: TextStyle(
                      color: amountColor,
                      fontWeight: FontWeight.w800,
                      fontSize: context.responsive(16),
                    ),
                  ),
                  if (isFailed) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD84315).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        "Failed",
                        style: TextStyle(
                          color: const Color(0xFFD84315),
                          fontSize: context.responsive(11),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (!isLast)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Divider(
              color: Colors.grey.shade100,
              height: 1,
              thickness: 1.5,
            ),
          ),
      ],
    );
  }

  Widget _buildOffersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Offers & Insights",
              style: TextStyle(
                color: textColor,
                fontSize: context.responsive(18),
                fontWeight: FontWeight.w500,
                letterSpacing: 0,
              ),
            ),
            // GestureDetector(
            //   onTap: () {
            //     Get.toNamed("/history");
            //   },
            //   child: Container(
            //     padding: EdgeInsets.symmetric(
            //       horizontal: context.responsive(12),
            //       vertical: context.responsive(6),
            //     ),
            //     decoration: BoxDecoration(
            //       color: Colors.grey.shade100,
            //       borderRadius: BorderRadius.circular(16),
            //     ),
            //     child: Row(
            //       children: [
            //         Text(
            //           "All",
            //           style: TextStyle(
            //             color: textColor,
            //             fontWeight: FontWeight.w600,
            //             fontSize: context.responsive(13),
            //           ),
            //         ),
            //         const SizedBox(width: 4),
            //         Icon(
            //           Icons.arrow_forward_ios_rounded,
            //           size: context.responsive(12),
            //           color: textColor,
            //         ),
            //       ],
            //     ),
            //   ),
            // ),
          ],
        ),
        height14,
        const _AutoScrollOffersWidget(
          offerImages: ["assets/offer1.png", "assets/offer2.png"],
        ),
      ],
    );
  }

  void _openTopUpSheet() {
    if (controller.isCardPermanentlyBlocked) {
      controller.showPermanentlyBlockedAddMoneyNotice();
      return;
    }
    Get.to(
      () => const AddmoneyView(showGeneralWalletOption: false),
      transition: Transition.rightToLeftWithFade,
    );
  }

  void _showComingSoonBottomSheet(String feature) {
    Get.bottomSheet(
      Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 56,
              width: 56,
              decoration: BoxDecoration(
                color: primaryRed.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.hourglass_empty_rounded,
                color: primaryRed,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "$feature Coming Soon",
              style: const TextStyle(
                color: textColor,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "We are working hard to bring this feature to your wallet app very soon. Stay tuned!",
              textAlign: TextAlign.center,
              style: TextStyle(color: secondaryText, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.back(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: textColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  "Awesome",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
    );
  }

  Widget _animateWidget({required int delayIndex, required Widget child}) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + (delayIndex * 80)),
      curve: Curves.easeOutQuad,
      builder: (context, value, childWidget) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 20),
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }
}

class _AutoScrollOffersWidget extends StatefulWidget {
  final List<String> offerImages;
  const _AutoScrollOffersWidget({required this.offerImages});

  @override
  State<_AutoScrollOffersWidget> createState() =>
      _AutoScrollOffersWidgetState();
}

class _AutoScrollOffersWidgetState extends State<_AutoScrollOffersWidget> {
  final PageController _pageController = PageController(viewportFraction: 0.92);
  int _currentPage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (Timer timer) {
      if (_currentPage < widget.offerImages.length - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }

      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final pageViewWidth = screenWidth - 32; // Column has horizontal 16 padding
    final pageWidth = pageViewWidth * 0.92;
    final rightPadding = context.responsive(8.0);
    final cardHeight = (pageWidth - rightPadding) / 2.7;

    return SizedBox(
      height: cardHeight,
      child: PageView.builder(
        controller: _pageController,
        itemCount: widget.offerImages.length,
        padEnds: false,
        onPageChanged: (int page) {
          _currentPage = page;
        },
        itemBuilder: (context, index) {
          return Padding(
            padding: EdgeInsets.only(right: rightPadding),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(context.responsive(20)),
              child: AspectRatio(
                aspectRatio: 2.7,
                child: Image.asset(
                  widget.offerImages[index],

                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

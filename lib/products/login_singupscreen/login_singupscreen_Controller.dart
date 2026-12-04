import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:transwallet/products/Recharge%20and%20Bills/theme.dart';
import 'package:transwallet/services/auth_service.dart';
import 'package:transwallet/services/api_service.dart';
import 'package:transwallet/models/send_otp_model.dart';
import 'package:transwallet/widgets/app_snackbar.dart';
import 'package:transwallet/services/biometric_service.dart';
import 'package:transwallet/services/app_lock_service.dart';
import 'package:get_storage/get_storage.dart';
import 'package:transwallet/widgets/otp_input_field.dart';
import 'package:transwallet/services/sms_user_consent_service.dart';

class LoginSingupscreenController extends GetxController {
  static LoginSingupscreenController get to =>
      Get.find<LoginSingupscreenController>();

  GetStorage get box => GetStorage();
  final phoneFocusNode = FocusNode();
  var isPhoneFocused = false.obs;

  /// Closes only the OTP popup overlay and resets OTP fields without clearing the mobile number
  void closeOtpPopupOnly() {
    SmsUserConsentService.stopListening();
    isOtpSent.value = false;
    isPressed.value = false;
    _timer?.cancel();
    clearOtp();
    otpError.value = '';
    seconds.value = 120;
    canResend.value = false;
  }

  bool _isDisposed = false;
  bool get isDisposed => _isDisposed;

  /// Completely resets OTP popup overlay, input fields, errors, and timers
  void resetLoginState({bool clearPhone = false}) {
    if (_isDisposed) return;
    closeOtpPopupOnly();
    phoneError.value = '';
    mpinError.value = '';
    mpinController.clear();
    mpin.value = '';
    isChecked.value = false;
    if (clearPhone) {
      phoneController.clear();
      phone.value = '';
    }
  }

  // Reactive biometric state
  final RxBool isBiometricAvailable = false.obs;
  final RxBool canLoginWithBiometrics = false.obs;
  final RxBool isBiometricSetup = false.obs;
  final RxString biometricLabel =
      (Platform.isIOS ? 'Face ID' : 'Fingerprint').obs;
  final Rx<IconData> biometricIcon =
      (Platform.isIOS ? Icons.face_rounded : Icons.fingerprint_rounded).obs;
  void updateBiometricState() {
    if (Get.isRegistered<BiometricService>()) {
      final service = BiometricService.to;
      service.syncBiometricState();
      isBiometricAvailable.value = service.isBiometricAvailable;
      canLoginWithBiometrics.value = service.canLoginWithBiometrics;
      isBiometricSetup.value = service.isBiometricSetup;
      biometricLabel.value = service.biometricTypeLabel;
      biometricIcon.value = service.biometricIcon;
    }
  }

  @override
  void onInit() {
    super.onInit();
    closeOtpPopupOnly();

    phoneController.addListener(() {
      final entered = phoneController.text.trim();
      phone.value = entered;
      final remembered =
          box.read<String>('remembered_phone') ?? box.read<String>('phone');
      if (remembered != null &&
          remembered.isNotEmpty &&
          entered.isNotEmpty &&
          entered != remembered) {
        if (mpinController.text.isNotEmpty) {
          mpinController.clear();
          mpin.value = '';
        }
        box.remove('saved_mpin');
        box.remove('remembered_mpin');
        box.remove('has_mpin');
        box.remove('mpin_set');
        box.remove('user_cards');
        box.remove('wallet_products');
        box.remove('balance');
        box.remove('wallet_balance');
        box.remove('profilePictureUrl');
        box.remove('kyc_status');
        box.remove('full_kyc_completed');
        box.remove('min_kyc_completed');
        box.remove('is_permanently_blocked');
      }
    });

    phoneFocusNode.addListener(() {
      isPhoneFocused.value = phoneFocusNode.hasFocus;
      if (!phoneFocusNode.hasFocus && scrollController.hasClients) {
        if (scrollController.offset > 0) {
          scrollController.animateTo(
            0.0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
          );
        }
      }
    });

    if (Get.isRegistered<BiometricService>()) {
      BiometricService.to.checkBiometricSupport().then((_) {
        updateBiometricState();
      });
    }
    updateBiometricState();
  }

  var isBiometricLoading = false.obs;

  Future<void> loginWithBiometrics() async {
    if (isBiometricLoading.value) return;

    if (!Get.isRegistered<BiometricService>()) {
      AppSnackbar.error("Biometric service is not initialized");
      return;
    }

    final service = BiometricService.to;
    if (!service.isBiometricAvailable) {
      AppSnackbar.info(
        "Biometric authentication is not supported or enrolled on this device.",
        title: "Biometrics Unavailable",
      );
      return;
    }

    if (!service.isBiometricEnabled.value) {
      AppSnackbar.info(
        "Biometric authentication is disabled. Please enable it in Profile Settings.",
        title: "Biometrics Disabled",
      );
      return;
    }

    if (!service.isBiometricSetup) {
      AppSnackbar.info(
        "Biometric login is not set up yet. Please log in using MPIN or OTP first.",
      );
      return;
    }

    final enteredPhone = phoneController.text.trim();
    final savedPhone = box.read('phone')?.toString();
    final phoneToUse = enteredPhone.isNotEmpty ? enteredPhone : savedPhone;

    if (phoneToUse != null && phoneToUse.isNotEmpty) {
      box.write('phone', phoneToUse);
    }

    isBiometricLoading.value = true;

    try {
      final success = await service.authenticateAndLogin(
        mobileNumber: phoneToUse,
      );
      if (!success) {
        log("[Login Biometrics] Biometric login canceled or failed.");
      }
    } catch (e) {
      log("[Login Biometrics] Error: $e");
    } finally {
      if (Get.isRegistered<LoginSingupscreenController>()) {
        isBiometricLoading.value = false;
      }
    }
  }

  var phone = ''.obs;
  var isChecked = false.obs;
  var isOtpSent = false.obs;
  var isPressed = false.obs;
  final phoneController = TextEditingController();

  // Login Method: 'OTP' (sole authentication method on login screen)
  var loginMethod = 'OTP'.obs;
  bool get isOtpLogin => true;
  bool get isMpinLogin => false;

  void setLoginMethod(String method) {
    loginMethod.value = method;
    phoneError.value = '';
    mpinError.value = '';
    otpError.value = '';
    _mpinVisibilityTimer?.cancel();
    isMpinObscure.value = true;
    if (method == 'OTP' && scrollController.hasClients) {
      if (scrollController.offset > 0) {
        scrollController.jumpTo(0.0);
      }
    }
  }

  final scrollController = ScrollController();

  // MPIN fields
  final mpinController = TextEditingController();
  final mpinFocusNode = FocusNode();
  var mpin = ''.obs;
  RxString mpinError = ''.obs;
  var isMpinObscure = true.obs;
  Timer? _mpinVisibilityTimer;

  bool get isValidMpin => mpin.value.length == 4;

  void updateMpin(String value) {
    mpin.value = value;
    if (mpinError.value.isNotEmpty) {
      mpinError.value = '';
    }
  }

  void toggleMpinObscure() {
    _mpinVisibilityTimer?.cancel();
    isMpinObscure.value = !isMpinObscure.value;

    // When made visible, automatically obscure after 2.5 seconds
    if (!isMpinObscure.value) {
      _mpinVisibilityTimer = Timer(const Duration(milliseconds: 2500), () {
        isMpinObscure.value = true;
      });
    }
  }

  bool _validatePhone(String rawPhone) {
    final clean = rawPhone.trim();
    if (clean.isEmpty) {
      phoneError.value = "Mobile number is required";
      return false;
    }
    if (!RegExp(r'^[0-9]{10}$').hasMatch(clean)) {
      phoneError.value = "Mobile number must be 10 digits";
      return false;
    }
    phoneError.value = "";
    return true;
  }

  void onPrimaryActionPressed() {
    if (!_validatePhone(phoneController.text)) {
      return;
    }

    if (!isChecked.value) {
      AppSnackbar.error("Please accept the Terms & Conditions to proceed");
      return;
    }

    sendOtp();
  }

  Future<void> loginWithMpin() async {
    final enteredPhone = phoneController.text.trim();
    final enteredMpin = mpinController.text.trim();

    if (!_validatePhone(enteredPhone)) {
      return;
    }

    if (enteredMpin.isEmpty) {
      mpinError.value = "MPIN is required";
      return;
    }
    if (enteredMpin.length != 4) {
      mpinError.value = "Enter 4-digit MPIN";
      return;
    }
    mpinError.value = "";

    if (!isChecked.value) {
      AppSnackbar.error("Please accept the Terms & Conditions");
      return;
    }

    // Show loading indicator
    Get.dialog(
      const Center(child: CircularProgressIndicator(color: primaryRed)),
      barrierDismissible: false,
    );

    try {
      final requestBody = {"mobileNumber": enteredPhone, "mpin": enteredMpin};
      log(
        "[Login MPIN] Calling /api/v1/auth/mpin/login with body: $requestBody",
      );

      final response = await ApiService.to.postRequest<Map<String, dynamic>>(
        '/api/v1/auth/mpin/login',
        requestBody,
      );

      // Dismiss loading dialog as soon as response arrives
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      if (response.status.isOk && response.body != null) {
        final body = response.body!;
        final bool isSuccess =
            (body['success'] == true ||
                body['status'] == true ||
                body['status'] == 'success' ||
                body['code'] == 'OK' ||
                body['code'] == 200) &&
            body['status'] != false &&
            body['success'] != false;

        if (isSuccess) {
          // Clear all cached state and storage keys from previous account before saving new session
          if (Get.isRegistered<AuthService>()) {
            await AuthService.to.clearAllUserDataAndCache(keepRememberedPhone: false);
          }

          final data = body['data'];
          String? accessToken;
          String? refreshToken;
          String? tokenType;
          dynamic expiresIn;

          if (data is Map) {
            accessToken =
                data['accessToken']?.toString() ?? data['token']?.toString();
            refreshToken = data['refreshToken']?.toString();
            tokenType = data['tokenType']?.toString() ?? 'Bearer';
            expiresIn = data['expiresIn'];

            final Map userMap = (data['user'] is Map)
                ? (data['user'] as Map)
                : data;
            final String extractedName =
                userMap['name']?.toString() ??
                userMap['fullName']?.toString() ??
                '${userMap['firstName'] ?? ''} ${userMap['lastName'] ?? ''}'
                    .trim();
            if (extractedName.isNotEmpty) {
              box.write('name', extractedName);
            }
            if (userMap['email'] != null) box.write('email', userMap['email']);
            if (userMap['phone'] != null) box.write('phone', userMap['phone']);
            if (userMap['mobileNumber'] != null)
              box.write('phone', userMap['mobileNumber']);
          }

          if (accessToken != null && accessToken.isNotEmpty) {
            box.write('accessToken', accessToken);
            box.write('auth_token', accessToken);
            box.write('token', accessToken);
          }
          if (refreshToken != null && refreshToken.isNotEmpty) {
            box.write('refreshToken', refreshToken);
            box.write('refresh_token', refreshToken);
          }
          if (tokenType != null) box.write('tokenType', tokenType);
          if (expiresIn != null) {
            box.write('expiresIn', expiresIn);
          }

          if (Get.isRegistered<AuthService>()) {
            await AuthService.to.saveSession(
              token: accessToken ?? '',
              refreshToken: refreshToken,
              tokenType: tokenType,
              expiresIn: expiresIn,
              userId: enteredPhone,
              userData: {
                'phone': enteredPhone,
                'tokenType': tokenType ?? 'Bearer',
                'expiresIn': expiresIn,
              },
            );
          }

          box.write('has_mpin', true);
          box.write('mpin_set', true);
          box.write('saved_mpin', enteredMpin);
          box.write('remembered_mpin', enteredMpin);
          box.write('phone', enteredPhone);
          box.write('remembered_phone', enteredPhone);
          box.write('is_logged_in', true);
          final bool wasAppLockActive =
              (box.read<bool>('app_lock_enabled') == true) &&
              (box.read<bool>('app_lock_disabled') != true);
          box.write('app_lock_enabled', wasAppLockActive);
          if (!wasAppLockActive) {
            box.write('app_lock_disabled', true);
          }
          if (Get.isRegistered<AppLockService>()) {
            AppLockService.to.setAppLockEnabled(wasAppLockActive);
            AppLockService.to.clearColdStart();
          }
          closeOtpPopupOnly();

          // Register device token with backend on successful login response
          if (Get.isRegistered<ApiService>()) {
            ApiService.to.registerDeviceToken();
          }

          AppSnackbar.success(
            body['message']?.toString() ?? "Login successful",
          );
          Get.offAllNamed('/dashboard');
        } else {
          final errorMsg =
              body['message']?.toString() ??
              body['exception']?.toString() ??
              "Invalid MPIN";
          mpinError.value = errorMsg;
          AppSnackbar.error(errorMsg);
        }
      } else {
        final String errorMsg =
            (response.body != null &&
                (response.body!['message'] != null ||
                    response.body!['error'] != null))
            ? (response.body!['message']?.toString() ??
                  response.body!['error']?.toString() ??
                  "Server error. Please try again after some time.")
            : "Server error. Please try again after some time.";
        mpinError.value = errorMsg;
        AppSnackbar.error(errorMsg);
      }
    } catch (e) {
      log("[Login MPIN] Error: $e");
      const errorMsg = "Server error. Please try again after some time.";
      mpinError.value = errorMsg;
      AppSnackbar.error(errorMsg);
    } finally {
      // Ensure any open loading dialog is always dismissed
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }
    }
  }

  RxString phoneError = ''.obs;
  RxString otpError = ''.obs;

  var otp = ''.obs;

  var seconds = 120.obs;
  var canResend = false.obs;
  Timer? _timer;

  String get formattedTimer {
    final m = seconds.value ~/ 60;
    final s = seconds.value % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  bool get isValidPhone =>
      RegExp(r'^[0-9]{10}$').hasMatch(phone.value.trim());
  bool get canSendOtp => isValidPhone && isChecked.value;
  bool get isOtpComplete => otp.value.length == 6;

  void updatePhone(String value) {
    final trimmed = value.trim();
    phone.value = trimmed;
    if (trimmed.isEmpty || RegExp(r'^[0-9]{10}$').hasMatch(trimmed)) {
      phoneError.value = '';
    } else if (phoneError.value.isNotEmpty) {
      phoneError.value = "Mobile number must be 10 digits";
    }
  }

  void toggleCheck(bool? value) {
    isChecked.value = value ?? false;
  }

  void sendOtp() {
    if (!isOtpSent.value) {
      _sendOtp();
    } else {
      _verifyOtp();
    }
  }

  Future<void> _sendOtp() async {
    final phone = phoneController.text.trim();

    if (!_validatePhone(phone)) {
      return;
    }

    if (!isChecked.value) {
      AppSnackbar.error("Please accept the Terms & Conditions to proceed");
      return;
    }

    // Start listening for SMS User Consent BEFORE calling the OTP-send API
    _listenForSmsConsent();

    // Show loading indicator
    Get.dialog(
      const Center(child: CircularProgressIndicator(color: primaryRed)),
      barrierDismissible: false,
    );

    try {
      final requestModel = SendOtpRequest(
        // entityId: "ANKIT9470",
        mobileNumber: phone,
      );
      log("check response>> $requestModel");
      final response = await ApiService.to.postRequest<dynamic>(
        '/api/v1/auth/otp/send',
        requestModel.toJson(),
      );

      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      if (response.status.isOk && response.body != null) {
        final Map<String, dynamic>? body = _parseBody(response.body);
        if (body == null) {
          AppSnackbar.error("Unexpected server response. Please try again.");
          return;
        }
        final otpResponse = SendOtpResponse.fromJson(body);
        if (otpResponse.success && otpResponse.data != null) {
          final providerRef = otpResponse.data!.providerRef;
          final flow = otpResponse.data!.flow;
          box.write('entityId', providerRef);
          box.write('providerRef', providerRef);
          box.write('otpFlow', flow);
          log(
            "OTP Sent successfully. Stored providerRef: $providerRef, flow: $flow",
          );

          isOtpSent.value = true;
          startTimer();
          AppSnackbar.success("OTP has been sent successfully");
        } else {
          SmsUserConsentService.stopListening();
          final errorMsg = otpResponse.exception ?? "Failed to send OTP";
          AppSnackbar.error(errorMsg);
        }
      } else {
        SmsUserConsentService.stopListening();
        final Map<String, dynamic>? errBody = _parseBody(response.body);
        final String errorMsg =
            errBody?['message']?.toString() ??
            errBody?['error']?.toString() ??
            "Server error. Please try again after some time.";
        phoneError.value = errorMsg;
        AppSnackbar.error(errorMsg);
      }
    } catch (e) {
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }
      log("[Send OTP] Error: $e");
      SmsUserConsentService.stopListening();
      const errorMsg = "Server error. Please try again after some time.";
      phoneError.value = errorMsg;
      AppSnackbar.error(errorMsg);
    }
  }

  bool _isVerifyingOtp = false;

  void _listenForSmsConsent() {
    SmsUserConsentService.listenForOtp().then((code) {
      if (code != null && code.length == 6) {
        if (isOtpSent.value && !_isVerifyingOtp) {
          log(
            "[SMS Autofill] Received 6-digit OTP from SMS User Consent: $code",
          );
          _otpController.text = code;
        }
      }
    });
  }

  Future<void> _verifyOtp() async {
    if (_isVerifyingOtp) return;

    if (!isChecked.value) {
      AppSnackbar.error("Please accept the Terms & Conditions to proceed");
      return;
    }

    if (!isOtpComplete) {
      otpError.value = "Please enter complete OTP";
      AppSnackbar.error("Please enter complete OTP");
      return;
    }
    otpError.value = '';

    _isVerifyingOtp = true;
    SmsUserConsentService.stopListening();

    final enteredPhone = phoneController.text.trim();

    // Show loading indicator
    if (Get.context != null) {
      Get.dialog(
        const Center(child: CircularProgressIndicator(color: primaryRed)),
        barrierDismissible: false,
      );
    }

    try {
      final String flow = box.read('otpFlow') ?? 'REGISTER';
      final String providerRef =
          box.read('providerRef') ?? box.read('entityId') ?? '';

      final requestModel = VerifyOtpRequest(
        mobileNumber: enteredPhone,
        otp: otp.value,
        purpose: flow,
        providerRef: providerRef,
      );

      log("Verifying OTP with body: ${requestModel.toJson()}");

      final response = await ApiService.to.postRequest<dynamic>(
        '/api/v1/auth/otp/verify',
        requestModel.toJson(),
      );

      if (Get.isDialogOpen ?? false) {
        Get.back(); // Dismiss loading indicator
      }

      if (response.status.isOk && response.body != null) {
        final Map<String, dynamic>? parsedBody = _parseBody(response.body);
        if (parsedBody == null) {
          otpError.value = "Unexpected server response. Please try again.";
          AppSnackbar.error(otpError.value);
          return;
        }
        final verifyResponse = VerifyOtpResponse.fromJson(parsedBody);
        if (verifyResponse.success) {
          log("OTP Verified successfully: ${verifyResponse.data}");
          otpError.value = '';

          final data = verifyResponse.data;
          final responseBody = parsedBody;

          // Determine the flow: LOGIN vs REGISTER
          // Check response data/body first, then fallback to stored otpFlow from send OTP
          final flowCandidate =
              (data?['flow'] ??
                      responseBody['flow'] ??
                      data?['purpose'] ??
                      data?['type'] ??
                      data?['action'] ??
                      box.read('otpFlow') ??
                      flow)
                  ?.toString()
                  .trim()
                  .toUpperCase();

          bool isLoginFlow = false;
          if (flowCandidate != null && flowCandidate.isNotEmpty) {
            if (flowCandidate == 'LOGIN' || flowCandidate.contains('LOG')) {
              isLoginFlow = true;
            } else if (flowCandidate == 'REGISTER' ||
                flowCandidate.contains('REG') ||
                flowCandidate == 'SIGNUP') {
              isLoginFlow = false;
            }
          }

          // Check explicit user registration flags if present in response
          if (data != null) {
            if (data['isNewUser'] == true || data['newUser'] == true) {
              isLoginFlow = false;
            } else if (data['isRegistered'] == true ||
                data['registered'] == true ||
                data['isExistingUser'] == true) {
              isLoginFlow = true;
            } else if (data['isRegistered'] == false ||
                data['registered'] == false) {
              isLoginFlow = false;
            } else if (data['registrationToken'] != null &&
                data['registrationToken'].toString().isNotEmpty &&
                data['accessToken'] == null) {
              isLoginFlow = false;
            }
          }

          if (isLoginFlow) {
            log(
              "[OTP Verify] Flow is LOGIN -> Validating token and redirecting to /dashboard",
            );

            // Clear all cached state and storage keys from previous account before saving new session
            if (Get.isRegistered<AuthService>()) {
              await AuthService.to.clearAllUserDataAndCache(keepRememberedPhone: false);
            }

            String? accessToken;
            String? refreshToken;
            String? tokenType;
            dynamic expiresIn;

            if (data != null) {
              accessToken =
                  data['accessToken']?.toString() ??
                  data['token']?.toString() ??
                  data['authToken']?.toString();
              refreshToken = data['refreshToken']?.toString();
              tokenType = data['tokenType']?.toString() ?? 'Bearer';
              expiresIn = data['expiresIn'];

              final Map userMap = (data['user'] is Map)
                  ? (data['user'] as Map)
                  : data;
              final String extractedName =
                  userMap['name']?.toString() ??
                  userMap['fullName']?.toString() ??
                  '${userMap['firstName'] ?? ''} ${userMap['lastName'] ?? ''}'
                      .trim();
              if (extractedName.isNotEmpty) {
                box.write('name', extractedName);
              }
              if (userMap['email'] != null)
                box.write('email', userMap['email']);
              if (userMap['phone'] != null)
                box.write('phone', userMap['phone']);
              if (userMap['mobileNumber'] != null)
                box.write('phone', userMap['mobileNumber']);
            }

            if (accessToken != null && accessToken.isNotEmpty) {
              box.write('accessToken', accessToken);
              box.write('auth_token', accessToken);
              box.write('token', accessToken);
            }

            if (refreshToken != null && refreshToken.isNotEmpty) {
              box.write('refreshToken', refreshToken);
              box.write('refresh_token', refreshToken);
            }
            if (tokenType != null) box.write('tokenType', tokenType);
            if (expiresIn != null) {
              box.write('expiresIn', expiresIn);
            }

            box.write('otpFlow', 'LOGIN');
            box.write('is_logged_in', true);
            final currentData = data;
            final bool initialMpin = (currentData != null &&
                (currentData['mpinSet'] == true ||
                    (currentData['user'] is Map && (currentData['user'] as Map)['mpinSet'] == true))) ||
                (box.read<bool>('mpin_set') == true);
            box.write('has_mpin', initialMpin);
            box.write('mpin_set', initialMpin);
            box.write('is_mpin_set', initialMpin);
            if (Get.isRegistered<AppLockService>()) {
              AppLockService.to.clearColdStart();
            }
            box.write('phone', enteredPhone);

            if (Get.isRegistered<AuthService>()) {
              await AuthService.to.saveSession(
                token: accessToken ?? '',
                refreshToken: refreshToken,
                tokenType: tokenType,
                expiresIn: expiresIn,
                userId: enteredPhone,
                userData: {
                  'phone': enteredPhone,
                  'tokenType': tokenType ?? 'Bearer',
                  'expiresIn': expiresIn,
                },
              );
            }

            box.write('is_logged_in', true);
            final bool wasAppLockActive =
                initialMpin &&
                (box.read<bool>('app_lock_enabled') == true) &&
                (box.read<bool>('app_lock_disabled') != true);
            box.write('app_lock_enabled', wasAppLockActive);
            if (!wasAppLockActive) {
              box.write('app_lock_disabled', true);
            }
            if (Get.isRegistered<AppLockService>()) {
              AppLockService.to.setAppLockEnabled(wasAppLockActive);
              AppLockService.to.clearColdStart();
            }
            closeOtpPopupOnly();

            // Sync user profile from backend to get verified mpinSet status
            if (Get.isRegistered<ApiService>()) {
              try {
                await ApiService.to.fetchUserProfile(force: true);
              } catch (_) {}
              ApiService.to.registerDeviceToken();
            }

            final bool hasLiveMpin = (box.read<bool>('mpin_set') == true) ||
                (box.read<bool>('has_mpin') == true) ||
                (box.read<bool>('is_mpin_set') == true);

            AppSnackbar.success(verifyResponse.message ?? "Login successful");
            if (hasLiveMpin) {
              Get.offAllNamed('/dashboard');
            } else {
              AppSnackbar.info("Please set up your 4-digit MPIN to secure your account.");
              Get.offAllNamed('/create_mpin');
            }
          } else {
            log(
              "[OTP Verify] Flow is REGISTER -> Saving registrationToken and redirecting to /createaccountview",
            );
            if (Get.isRegistered<AuthService>()) {
              await AuthService.to.clearAllUserDataAndCache(keepRememberedPhone: false);
            }
            box.write('otpFlow', 'REGISTER');
            box.write('registration_in_progress', true);
            box.write('is_logged_in', false);
            box.remove('accessToken');
            box.remove('auth_token');
            box.remove('token');
            box.remove('refreshToken');
            box.remove('refresh_token');
            box.remove('has_mpin');
            box.remove('mpin_set');
            box.remove('saved_mpin');
            box.write('phone', enteredPhone);

            dynamic regToken = data?['registrationToken'] ??
                data?['token'] ??
                data?['authToken'] ??
                parsedBody['registrationToken'] ??
                parsedBody['token'];
            if (regToken != null) {
              if (regToken is Map) {
                regToken = regToken['token'] ?? regToken['registrationToken'];
              }
              final regStr = regToken.toString().trim();
              if (regStr.isNotEmpty && regStr != 'null' && regStr != '{}') {
                box.write('registrationToken', regStr);
              }
            }

            closeOtpPopupOnly();

            AppSnackbar.success(
              verifyResponse.message ?? "OTP verified successfully",
            );
            Get.toNamed('/createaccountview')?.then((_) {
              closeOtpPopupOnly();
            });
          }
        } else {
          final errorMsg = verifyResponse.message ?? "OTP verification failed";
          otpError.value = errorMsg;
          AppSnackbar.error(errorMsg);
        }
      } else {
        final Map<String, dynamic>? errBody = _parseBody(response.body);
        final String errorMsg =
            errBody?['message']?.toString() ??
            errBody?['error']?.toString() ??
            "Server error. Please try again after some time.";
        otpError.value = errorMsg;
        AppSnackbar.error(errorMsg);
      }
    } catch (e) {
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }
      log("[OTP Verify] Error: $e");
      const errorMsg = "Server error. Please try again after some time.";
      otpError.value = errorMsg;
      AppSnackbar.error(errorMsg);
    } finally {
      _isVerifyingOtp = false;
    }
  }

  void startTimer() {
    seconds.value = 120;
    canResend.value = false;

    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (seconds.value > 1) {
        seconds.value--;
      } else {
        seconds.value = 0;
        canResend.value = true;
        timer.cancel();
      }
    });
  }

  void resendOtp() {
    clearOtp();

    _sendOtp();
  }

  void changeNumber() {
    closeOtpPopupOnly();
  }

  void clearOtp() {
    otp.value = '';
    otpError.value = '';
    _otpController.clear();
  }

  /// Safely coerces a GetConnect response body to `Map<String, dynamic>`.
  ///
  /// GetConnect sometimes returns the body as a raw [String] instead of a
  /// decoded [Map] — particularly when the server sends `Content-Type: text/plain`
  /// or when the response decoder isn't triggered. This helper handles all cases:
  ///   - Already a Map  → returned as-is
  ///   - A JSON String  → decoded via jsonDecode
  ///   - Anything else  → returns null (caller shows a generic error)
  Map<String, dynamic>? _parseBody(dynamic raw) {
    if (raw == null) return null;
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return null;
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return null;
  }

  @override
  void onClose() {
    _isDisposed = true;
    SmsUserConsentService.stopListening();
    _mpinVisibilityTimer?.cancel();
    _timer?.cancel();
    phoneFocusNode.dispose();
    phoneController.dispose();
    mpinController.dispose();
    mpinFocusNode.dispose();
    scrollController.dispose();
    _otpController.dispose();
    _otpFocusNode.dispose();
    super.onClose();
  }

  // Single controller + focus node backing the OtpInputField widget
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();

  /// Builds the OTP input field. [onCompleted] is called when all 6 digits
  /// are filled — either by manual typing or OS SMS autofill.
  Widget otpField({required Function(String otp) onCompleted}) {
    return OtpInputField(
      controller: _otpController,
      focusNode: _otpFocusNode,
      boxHeight: 40,
      onChanged: (val) {
        otpError.value = '';
        otp.value = val;
      },
      onCompleted: (val) {
        otp.value = val;
        onCompleted(val);
      },
    );
  }
}

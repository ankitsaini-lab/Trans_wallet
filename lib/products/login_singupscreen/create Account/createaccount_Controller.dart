import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:transwallet/products/Recharge%20and%20Bills/recharge_bills_screens.dart';
import 'package:transwallet/services/api_service.dart';
import 'package:transwallet/widgets/constsize.dart';
import 'package:transwallet/widgets/app_snackbar.dart';
import 'package:transwallet/widgets/dob_picker.dart';
import 'package:transwallet/widgets/textfieldwidget.dart';

class CreateaccountController extends GetxController {
  var firstName = ''.obs;
  var midName = ''.obs;
  var lastName = ''.obs;
  var gender = ''.obs;
  var dob = ''.obs;
  var hasCode = false.obs;
  final RxnBool hasPhysicalCard = RxnBool(null);
  var kitNumber = ''.obs;
  var cardNumber = ''.obs;
  var email = ''.obs;
  var address1 = ''.obs;
  var address2 = ''.obs;
  var pincode = ''.obs;
  var city = ''.obs;
  var state = ''.obs;
  var country = 'India'.obs;
  var isSameAsPermanent = false.obs;
  var currentAddress1 = ''.obs;
  var currentAddress2 = ''.obs;
  var currentPincode = ''.obs;
  var currentCity = ''.obs;
  var currentState = ''.obs;
  var currentCountry = 'India'.obs;
  final firstNameController = TextEditingController();
  final midNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final kitNumberController = TextEditingController();
  final cardNumberController = TextEditingController();
  final address1Controller = TextEditingController();
  final address2Controller = TextEditingController();
  final pincodeController = TextEditingController();
  final stateController = TextEditingController();
  final cityController = TextEditingController();
  final countryController = TextEditingController(text: 'India');
  final isFetchingPincode = false.obs;
  final currentAddress1Controller = TextEditingController();
  final currentAddress2Controller = TextEditingController();
  final currentPincodeController = TextEditingController();
  final currentStateController = TextEditingController();
  final currentCityController = TextEditingController();
  final currentCountryController = TextEditingController(text: 'India');
  final isFetchingCurrentPincode = false.obs;

  var step = 1.obs;

  @override
  void onInit() {
    super.onInit();
    final box = GetStorage();
    box.write('registration_in_progress', true);
    box.write('is_logged_in', false);
    box.remove('accessToken');
    box.remove('auth_token');
    box.remove('token');
    box.remove('has_mpin');
    box.remove('mpin_set');
    box.remove('saved_mpin');
    box.write('reg_middleName', '');
    box.write('middleName', '');
    box.write('reg_title', '');
    box.write('title', '');

    if (firstName.value.isNotEmpty && firstNameController.text.isEmpty) {
      firstNameController.text = firstName.value;
    }
    if (midName.value.isNotEmpty && midNameController.text.isEmpty) {
      midNameController.text = midName.value;
    }
    if (lastName.value.isNotEmpty && lastNameController.text.isEmpty) {
      lastNameController.text = lastName.value;
    }
    if (email.value.isNotEmpty && emailController.text.isEmpty) {
      emailController.text = email.value;
    }
    if (kitNumber.value.isNotEmpty && kitNumberController.text.isEmpty) {
      kitNumberController.text = kitNumber.value;
    }
    if (cardNumber.value.isNotEmpty && cardNumberController.text.isEmpty) {
      cardNumberController.text = cardNumber.value;
    }
    if (address1.value.isNotEmpty && address1Controller.text.isEmpty) {
      address1Controller.text = address1.value;
    }
    if (address2.value.isNotEmpty && address2Controller.text.isEmpty) {
      address2Controller.text = address2.value;
    }
  }

  @override
  void onClose() {
    firstNameController.dispose();
    midNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    kitNumberController.dispose();
    cardNumberController.dispose();
    address1Controller.dispose();
    address2Controller.dispose();
    countryController.dispose();
    pincodeController.dispose();
    stateController.dispose();
    cityController.dispose();
    currentAddress1Controller.dispose();
    currentAddress2Controller.dispose();
    currentCountryController.dispose();
    currentPincodeController.dispose();
    currentStateController.dispose();
    currentCityController.dispose();
    super.onClose();
  }

  void _copyAddressField(
    TextEditingController srcCtrl,
    RxString srcVal,
    TextEditingController dstCtrl,
    RxString dstVal,
  ) {
    final value = srcCtrl.text.isNotEmpty ? srcCtrl.text : srcVal.value;
    srcVal.value = value;
    dstVal.value = value;
    dstCtrl.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  void _syncCurrentWithPermanent() {
    _copyAddressField(
      address1Controller,
      address1,
      currentAddress1Controller,
      currentAddress1,
    );
    _copyAddressField(
      address2Controller,
      address2,
      currentAddress2Controller,
      currentAddress2,
    );
    _copyAddressField(
      pincodeController,
      pincode,
      currentPincodeController,
      currentPincode,
    );
    _copyAddressField(
      countryController,
      country,
      currentCountryController,
      currentCountry,
    );
    _copyAddressField(
      stateController,
      state,
      currentStateController,
      currentState,
    );
    _copyAddressField(cityController, city, currentCityController, currentCity);

    currentAddress1Error.value = '';
    currentAddress2Error.value = '';
    currentPincodeError.value = '';
    currentCountryError.value = '';
    currentStateError.value = '';
    currentCityError.value = '';
  }

  void toggleSameAsPermanent(bool value) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (value) {
      _syncCurrentWithPermanent();
      isSameAsPermanent.value = true;
    } else {
      isSameAsPermanent.value = false;
      currentAddress1.value = '';
      currentAddress2.value = '';
      currentPincode.value = '';
      currentState.value = '';
      currentCity.value = '';
      currentAddress1Controller.clear();
      currentAddress2Controller.clear();
      currentPincodeController.clear();
      currentStateController.clear();
      currentCityController.clear();
      currentAddress1Error.value = '';
      currentAddress2Error.value = '';
      currentPincodeError.value = '';
      currentStateError.value = '';
      currentCityError.value = '';
    }
  }

  Future<void> fetchPincodeDetails(
    String pinCodeVal, {
    bool isCurrent = false,
  }) async {
    final cleanPin = pinCodeVal.trim();
    if (cleanPin.length != 6) return;

    final fetchingFlag = isCurrent
        ? isFetchingCurrentPincode
        : isFetchingPincode;
    final pinErr = isCurrent ? currentPincodeError : pincodeError;
    final targetState = isCurrent ? currentState : state;
    final targetCity = isCurrent ? currentCity : city;
    final targetStateCtrl = isCurrent
        ? currentStateController
        : stateController;
    final targetCityCtrl = isCurrent ? currentCityController : cityController;
    final targetStateErr = isCurrent ? currentStateError : stateError;
    final targetCityErr = isCurrent ? currentCityError : cityError;

    try {
      fetchingFlag.value = true;
      pinErr.value = '';

      final res = await ApiService.to.fetchPincodeDetails(cleanPin);

      if (res != null &&
          (res['apiSuccess'] == true || res['pincode'] != null)) {
        final fetchedState = (res['state'] ?? '').toString().trim();
        final fetchedDistrict = (res['district'] ?? res['city'] ?? '')
            .toString()
            .trim();

        if (fetchedState.isNotEmpty) {
          targetState.value = fetchedState;
          targetStateCtrl.text = fetchedState;
          targetStateErr.value = '';
        }
        if (fetchedDistrict.isNotEmpty) {
          targetCity.value = fetchedDistrict;
          targetCityCtrl.text = fetchedDistrict;
          targetCityErr.value = '';
        }
        if (!isCurrent && isSameAsPermanent.value) {
          _syncCurrentWithPermanent();
        }
      } else {
        pinErr.value = "Invalid pincode";
      }
    } catch (e) {
      pinErr.value = "Failed to fetch pincode details";
    } finally {
      fetchingFlag.value = false;
    }
  }

  final firstNameError = ''.obs;
  final middleNameError = ''.obs;
  final lastNameError = ''.obs;
  final emailError = ''.obs;
  final genderError = ''.obs;
  final dobError = ''.obs;
  final physicalCardError = ''.obs;
  final kitError = ''.obs;
  final cardError = ''.obs;

  final address1Error = ''.obs;
  final address2Error = ''.obs;
  final pincodeError = ''.obs;
  final countryError = ''.obs;
  final stateError = ''.obs;
  final cityError = ''.obs;

  final currentAddress1Error = ''.obs;
  final currentAddress2Error = ''.obs;
  final currentPincodeError = ''.obs;
  final currentCountryError = ''.obs;
  final currentStateError = ''.obs;
  final currentCityError = ''.obs;

  bool _isValidEmail(String email) {
    return RegExp(
      r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
    ).hasMatch(email);
  }

  void setPhysicalCardSelection(bool value) {
    hasPhysicalCard.value = value;
    hasCode.value = value;
    physicalCardError.value = "";
    if (!value) {
      kitNumber.value = "";
      cardNumber.value = "";
      kitNumberController.clear();
      cardNumberController.clear();
      kitError.value = "";
      cardError.value = "";
    }
  }

  void toggleCode(bool value) {
    setPhysicalCardSelection(value);
  }

  Widget buildCustomStepper(BuildContext context) {
    return Obx(() {
      int currentStep = step.value;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade200, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 28,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: 14,
                      right: 14,
                      child: Container(
                        height: 2.5,
                        color: Colors.grey.shade200,
                      ),
                    ),

                    Positioned(
                      left: 14,
                      right: 14,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              height: 2.5,
                              width: currentStep == 2
                                  ? constraints.maxWidth
                                  : constraints.maxWidth * 0.5,
                              color: primaryRed,
                            );
                          },
                        ),
                      ),
                    ),

                    Positioned(
                      left: 0,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: primaryRed,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: currentStep == 2
                              ? const Icon(
                                  Icons.check,
                                  size: 16,
                                  color: Colors.white,
                                )
                              : const Text(
                                  "1",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ),

                    Positioned(
                      right: 0,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: currentStep == 2
                              ? primaryRed
                              : Colors.grey.shade200,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            "2",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: currentStep == 2
                                  ? Colors.white
                                  : Colors.black54,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              height8,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Details",
                    style: TextStyle(
                      fontSize: context.responsive(12),
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    "Address",
                    style: TextStyle(
                      fontSize: context.responsive(12),
                      fontWeight: currentStep == 2
                          ? FontWeight.bold
                          : FontWeight.w600,
                      color: currentStep == 2 ? Colors.black : Colors.black87,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget buildTextField({
    required String label,
    required String hint,
    required Function(String) onChanged,
    required RxString errorText,
    TextEditingController? controller,
    List<TextInputFormatter>? inpputofrmater,
    TextInputType? keyboardtype,
    bool enabled = true,
    bool isRequired = true,
  }) {
    return Obx(
      () => CustomTextField(
        label: label,
        controller: controller,
        hintText: hint,
        onChanged: onChanged,
        errorText: errorText.value.isEmpty ? null : errorText.value,
        inputFormatters: inpputofrmater,
        keyboardType: keyboardtype ?? TextInputType.text,
        enabled: enabled,
        isRequired: isRequired,
      ),
    );
  }

  void nextStep() {
    firstName.value = firstNameController.text.trim();
    midName.value = midNameController.text.trim();
    lastName.value = lastNameController.text.trim();
    email.value = emailController.text.trim();
    kitNumber.value = kitNumberController.text.trim();
    cardNumber.value = cardNumberController.text.trim();

    final validNameRegex = RegExp(r'^[a-zA-Z. ]+$');
    String validateName(
      String value, {
      required String label,
      bool isRequired = false,
    }) {
      if (value.isEmpty) {
        return isRequired ? "$label is required" : "";
      }
      if (!validNameRegex.hasMatch(value)) {
        return "Only letters and . are allowed";
      }
      if (value.length > 30) {
        return "$label must be at most 30 characters";
      }
      return "";
    }

    firstNameError.value = validateName(
      firstName.value,
      label: "First Name",
      isRequired: true,
    );
    middleNameError.value = validateName(midName.value, label: "Middle Name");
    lastNameError.value = validateName(lastName.value, label: "Last Name");

    emailError.value = email.value.isEmpty
        ? "Email is required"
        : !_isValidEmail(email.value)
        ? "Enter a valid email address"
        : "";

    genderError.value = gender.value.isEmpty ? "Gender is required" : "";

    if (dob.value.isEmpty) {
      dobError.value = "Date of birth is required";
    } else {
      DateTime? parsedDob;
      final parts = dob.value.split('/');
      if (parts.length == 3) {
        final d = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final y = int.tryParse(parts[2]);
        if (d != null && m != null && y != null) {
          parsedDob = DateTime(y, m, d);
        }
      }
      if (parsedDob == null) {
        dobError.value = "Enter a valid date of birth";
      } else if (isUnderAge(parsedDob)) {
        dobError.value = "You must be at least 18 years old to register";
      } else {
        dobError.value = "";
      }
    }

    if (hasPhysicalCard.value == null) {
      physicalCardError.value = "Please select Yes or No";
    } else {
      physicalCardError.value = "";
    }

    if (hasCode.value) {
      final cleanKit = kitNumber.value.trim();
      if (cleanKit.isEmpty) {
        kitError.value = "Kit Number is required";
      } else if (!RegExp(r'^\d+$').hasMatch(cleanKit)) {
        kitError.value = "Kit Number must be numeric";
      } else if (cleanKit.length != 12) {
        kitError.value = "Kit Number must be 12 digits";
      } else {
        kitError.value = "";
      }

      final cleanCard = cardNumber.value.trim();
      if (cleanCard.isEmpty) {
        cardError.value = "Card Number is required";
      } else if (!RegExp(r'^\d+$').hasMatch(cleanCard)) {
        cardError.value = "Card Number must be numeric";
      } else if (cleanCard.length != 4) {
        cardError.value = "Card Number must be 4 digits";
      } else {
        cardError.value = "";
      }
    } else {
      kitError.value = "";
      cardError.value = "";
    }

    bool hasError =
        firstNameError.value.isNotEmpty ||
        middleNameError.value.isNotEmpty ||
        lastNameError.value.isNotEmpty ||
        emailError.value.isNotEmpty ||
        genderError.value.isNotEmpty ||
        dobError.value.isNotEmpty ||
        physicalCardError.value.isNotEmpty ||
        kitError.value.isNotEmpty ||
        cardError.value.isNotEmpty;

    if (hasError) {
      AppSnackbar.error("Please fill all the required fields correctly.");
      return;
    }

    final box = GetStorage();
    box.write('reg_title', '');
    box.write('title', '');
    box.write('reg_firstName', firstName.value.trim());
    box.write('reg_middleName', midName.value.trim());
    box.write('middleName', midName.value.trim());
    box.write('reg_lastName', lastName.value.trim());
    final userFullName = [
      firstName.value.trim(),
      midName.value.trim(),
      lastName.value.trim(),
    ].where((s) => s.isNotEmpty).join(' ');
    box.write('name', userFullName);
    box.write('reg_name', userFullName);
    box.write('reg_gender', gender.value.trim());
    box.write('reg_email', email.value.trim());
    box.write('reg_dob', dob.value.trim());
    box.write('reg_hasActivationCode', hasCode.value);
    box.write('reg_kitNumber', kitNumber.value.trim());
    box.write('reg_cardNumber', cardNumber.value.trim());

    step.value = 2;
  }

  void previousStep() {
    if (step.value > 1) {
      if (firstName.value.isNotEmpty && firstNameController.text.isEmpty) {
        firstNameController.text = firstName.value;
      }
      if (midName.value.isNotEmpty && midNameController.text.isEmpty) {
        midNameController.text = midName.value;
      }
      if (lastName.value.isNotEmpty && lastNameController.text.isEmpty) {
        lastNameController.text = lastName.value;
      }
      if (email.value.isNotEmpty && emailController.text.isEmpty) {
        emailController.text = email.value;
      }
      if (kitNumber.value.isNotEmpty && kitNumberController.text.isEmpty) {
        kitNumberController.text = kitNumber.value;
      }
      if (cardNumber.value.isNotEmpty && cardNumberController.text.isEmpty) {
        cardNumberController.text = cardNumber.value;
      }
      step.value--;
    }
  }

  Widget _buildGenderBtn(String label, IconData icon) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          gender.value = label;
          genderError.value = "";
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: gender.value == label ? primaryRed : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: gender.value == label ? Colors.white : Colors.grey,
              ),
              height6,
              Text(
                label,
                style: TextStyle(
                  color: gender.value == label ? Colors.white : Colors.grey,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhysicalCardOption(String label, bool optionValue) {
    final isSelected = hasPhysicalCard.value == optionValue;
    return Expanded(
      child: InkWell(
        onTap: () => setPhysicalCardSelection(optionValue),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? primaryRed.withValues(alpha: 0.08)
                : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? primaryRed
                  : (physicalCardError.value.isNotEmpty
                        ? primaryRed
                        : Colors.grey.shade300),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                size: 20,
                color: isSelected ? primaryRed : Colors.grey.shade500,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: isSelected ? primaryRed : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildStepOene(BuildContext context) {
    final nameInputFormatters = <TextInputFormatter>[
      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z. ]')),
      LengthLimitingTextInputFormatter(30),
    ];
    return Column(
      key: const ValueKey(1),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildTextField(
          label: "First Name",
          hint: "Enter First Name as per PAN Card",
          controller: firstNameController,
          errorText: firstNameError,
          isRequired: true,
          inpputofrmater: nameInputFormatters,
          onChanged: (v) {
            firstName.value = v;
            if (v.isNotEmpty) firstNameError.value = '';
          },
        ),
        height16,
        buildTextField(
          label: "Middle Name",
          hint: "Enter Middle Name",
          isRequired: false,
          controller: midNameController,
          errorText: middleNameError,
          inpputofrmater: nameInputFormatters,
          onChanged: (v) {
            midName.value = v;
            middleNameError.value = '';
          },
        ),
        height16,

        buildTextField(
          label: "Last Name",
          hint: "Enter Last Name",
          controller: lastNameController,
          errorText: lastNameError,
          isRequired: false,
          inpputofrmater: nameInputFormatters,
          onChanged: (v) {
            lastName.value = v;
            lastNameError.value = '';
          },
        ),
        height16,
        const Padding(
          padding: EdgeInsets.only(left: 4),
          child: Wrap(
            children: [
              Text(
                "Gender",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.black87,
                ),
              ),
              Text(
                " *",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.red,
                ),
              ),
            ],
          ),
        ),
        height8,
        Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCFCFC),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.grey.shade200, width: 1),
                ),
                child: Row(
                  children: [
                    _buildGenderBtn("Male", Icons.male),
                    _buildGenderBtn("Female", Icons.female),
                    _buildGenderBtn("Others", Icons.transgender),
                  ],
                ),
              ),
              if (genderError.value.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 6),
                  child: Text(
                    genderError.value,
                    style: const TextStyle(
                      color: primaryRed,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),

        height16,

        buildTextField(
          label: "Email",
          hint: "Enter Email Address",
          controller: emailController,
          errorText: emailError,
          isRequired: true,
          keyboardtype: TextInputType.emailAddress,
          onChanged: (v) {
            email.value = v;
            if (v.isNotEmpty && !_isValidEmail(v)) {
              emailError.value = "Enter a valid email address";
            } else {
              emailError.value = "";
            }
          },
          inpputofrmater: [
            FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z0-9@._\-+]")),
          ],
        ),
        height16,

        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Wrap(
            children: const [
              Text(
                "Date of Birth",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.black87,
                ),
              ),
              Text(
                " *",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.red,
                ),
              ),
            ],
          ),
        ),
        height8,
        Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () async {
                  FocusManager.instance.primaryFocus?.unfocus();

                  DateTime? initial;
                  if (dob.value.isNotEmpty) {
                    final parts = dob.value.split('/');
                    if (parts.length == 3) {
                      final d = int.tryParse(parts[0]);
                      final m = int.tryParse(parts[1]);
                      final y = int.tryParse(parts[2]);
                      if (d != null && m != null && y != null) {
                        initial = DateTime(y, m, d);
                      }
                    }
                  }
                  final DateTime? picked = await showDobPicker(
                    context,
                    initialDate: initial,
                  );
                  if (picked != null) {
                    if (isUnderAge(picked)) {
                      dob.value = '';
                      dobError.value =
                          "You must be at least 18 years old to register";
                      AppSnackbar.error(
                        "You must be at least 18 years old to register",
                      );
                    } else {
                      dob.value =
                          '${picked.day.toString().padLeft(2, '0')}'
                          '/${picked.month.toString().padLeft(2, '0')}'
                          '/${picked.year}';
                      dobError.value = '';
                    }
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCFCFC),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: dobError.value.isNotEmpty
                          ? primaryRed
                          : Colors.grey.shade200,
                      width: dobError.value.isNotEmpty ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        dob.value.isEmpty ? "Select Date Of Birth" : dob.value,
                        style: TextStyle(
                          color: dob.value.isEmpty
                              ? Colors.grey.shade400
                              : Colors.black,
                          fontWeight: dob.value.isEmpty
                              ? FontWeight.w400
                              : FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 20,
                        color: primaryRed,
                      ),
                    ],
                  ),
                ),
              ),
              if (dobError.value.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 6),
                  child: Text(
                    dobError.value,
                    style: const TextStyle(
                      color: primaryRed,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),

        height16,

        Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 8),
                child: Wrap(
                  children: [
                    Text(
                      "Do you have a physical card?",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      " *",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  _buildPhysicalCardOption("Yes", true),
                  const SizedBox(width: 12),
                  _buildPhysicalCardOption("No", false),
                ],
              ),
              if (physicalCardError.value.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 6),
                  child: Text(
                    physicalCardError.value,
                    style: const TextStyle(
                      color: primaryRed,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),

        height16,

        Obx(
          () => hasCode.value
              ? buildTextField(
                  label: "Kit Number",
                  hint: "Enter Kit Number",
                  controller: kitNumberController,
                  enabled: hasCode.value,
                  isRequired: true,
                  errorText: kitError,
                  keyboardtype: TextInputType.number,
                  inpputofrmater: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(12),
                  ],
                  onChanged: (v) {
                    kitNumber.value = v;
                    if (v.isEmpty) {
                      kitError.value = '';
                    } else if (!RegExp(r'^\d+$').hasMatch(v)) {
                      kitError.value = 'Kit Number must be numeric';
                    } else if (v.length == 12) {
                      kitError.value = '';
                    }
                  },
                )
              : const SizedBox.shrink(),
        ),

        Obx(() => hasCode.value ? height16 : const SizedBox.shrink()),

        Obx(
          () => hasCode.value
              ? buildTextField(
                  label: "Card Number",
                  hint: "Last 4 Digit Of Card",
                  controller: cardNumberController,
                  isRequired: true,
                  enabled: hasCode.value,
                  errorText: cardError,
                  keyboardtype: TextInputType.number,
                  inpputofrmater: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  onChanged: (v) {
                    cardNumber.value = v;
                    if (v.isNotEmpty) cardError.value = '';
                  },
                )
              : const SizedBox.shrink(),
        ),

        height30,

        GestureDetector(
          onTap: nextStep,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Center(
              child: Text(
                "Next Step",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ),

        SizedBox(height: 36 + MediaQuery.of(context).padding.bottom),
      ],
    );
  }

  Widget _buildAddressSection(
    BuildContext context, {
    required String heading,
    required String address1Hint,
    required TextEditingController addr1Ctrl,
    required TextEditingController addr2Ctrl,
    required TextEditingController pinCtrl,
    required TextEditingController countryCtrl,
    required TextEditingController stateCtrl,
    required TextEditingController cityCtrl,
    required RxString addr1Val,
    required RxString addr2Val,
    required RxString pinVal,
    required RxString stateVal,
    required RxString cityVal,
    required RxString addr1Err,
    required RxString addr2Err,
    required RxString pinErr,
    required RxString countryErr,
    required RxString stateErr,
    required RxString cityErr,
    required RxBool fetchingPin,
    required bool isCurrent,
    bool enabled = true,
  }) {
    void handleFieldEdit() {
      if (isCurrent) {
        if (isSameAsPermanent.value) {
          isSameAsPermanent.value = false;
        }
      } else if (isSameAsPermanent.value) {
        _syncCurrentWithPermanent();
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: TextStyle(
            fontSize: context.responsive(16),
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        height14,
        buildTextField(
          label: "Address Line 1",
          hint: address1Hint,
          controller: addr1Ctrl,
          errorText: addr1Err,
          isRequired: true,
          enabled: enabled,
          onChanged: (v) {
            addr1Val.value = v;
            if (v.isNotEmpty) addr1Err.value = '';
            handleFieldEdit();
          },
        ),
        height16,
        buildTextField(
          label: "Address Line 2 (Optional)",
          hint: "Enter Address",
          controller: addr2Ctrl,
          errorText: addr2Err,
          isRequired: false,
          enabled: enabled,
          onChanged: (v) {
            addr2Val.value = v;
            if (v.isNotEmpty) addr2Err.value = '';
            handleFieldEdit();
          },
        ),
        height16,
        Row(
          children: [
            Expanded(
              child: buildTextField(
                label: "Pincode",
                hint: "Enter Pincode",
                controller: pinCtrl,
                isRequired: true,
                enabled: enabled,
                errorText: pinErr,
                keyboardtype: TextInputType.number,
                inpputofrmater: [
                  LengthLimitingTextInputFormatter(6),
                  FilteringTextInputFormatter.digitsOnly,
                ],
                onChanged: (v) {
                  pinVal.value = v;
                  if (v.isNotEmpty) pinErr.value = '';
                  handleFieldEdit();
                  if (v.length == 6) {
                    fetchPincodeDetails(v, isCurrent: isCurrent);
                  }
                },
              ),
            ),
            width16,
            Expanded(
              child: buildTextField(
                label: "Country",
                hint: "India",
                controller: countryCtrl,
                enabled: false,
                isRequired: true,
                errorText: countryErr,
                onChanged: (v) {},
              ),
            ),
          ],
        ),
        Obx(
          () => fetchingPin.value
              ? const Padding(
                  padding: EdgeInsets.only(top: 8.0),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: primaryRed,
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        "Fetching location details...",
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
        height16,
        Row(
          children: [
            Expanded(
              child: buildTextField(
                label: "State",
                hint: "Enter State",
                controller: stateCtrl,
                isRequired: true,
                enabled: enabled,
                errorText: stateErr,
                onChanged: (v) {
                  stateVal.value = v;
                  if (v.isNotEmpty) stateErr.value = '';
                  handleFieldEdit();
                },
              ),
            ),
            width16,
            Expanded(
              child: buildTextField(
                label: "City",
                hint: "Enter City/District",
                controller: cityCtrl,
                isRequired: true,
                enabled: enabled,
                errorText: cityErr,
                onChanged: (v) {
                  cityVal.value = v;
                  if (v.isNotEmpty) cityErr.value = '';
                  handleFieldEdit();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget buildStepTwo(BuildContext context) {
    return Column(
      key: const ValueKey(2),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        height14,
        _buildAddressSection(
          context,
          heading: "Permanent Address",
          address1Hint: "Enter your address as per Aadhaar Card",
          addr1Ctrl: address1Controller,
          addr2Ctrl: address2Controller,
          pinCtrl: pincodeController,
          countryCtrl: countryController,
          stateCtrl: stateController,
          cityCtrl: cityController,
          addr1Val: address1,
          addr2Val: address2,
          pinVal: pincode,
          stateVal: state,
          cityVal: city,
          addr1Err: address1Error,
          addr2Err: address2Error,
          pinErr: pincodeError,
          countryErr: countryError,
          stateErr: stateError,
          cityErr: cityError,
          fetchingPin: isFetchingPincode,
          isCurrent: false,
        ),
        height20,

        Obx(
          () => InkWell(
            onTap: () => toggleSameAsPermanent(!isSameAsPermanent.value),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    height: 24,
                    width: 24,
                    child: Checkbox(
                      activeColor: primaryRed,
                      checkColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      side: BorderSide(color: Colors.grey.shade400, width: 1.5),
                      value: isSameAsPermanent.value,
                      onChanged: (v) => toggleSameAsPermanent(v ?? false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      "Same as Permanent Address",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        height20,

        _buildAddressSection(
          context,
          heading: "Current Address",
          address1Hint: "Enter your current address",
          addr1Ctrl: currentAddress1Controller,
          addr2Ctrl: currentAddress2Controller,
          pinCtrl: currentPincodeController,
          countryCtrl: currentCountryController,
          stateCtrl: currentStateController,
          cityCtrl: currentCityController,
          addr1Val: currentAddress1,
          addr2Val: currentAddress2,
          pinVal: currentPincode,
          stateVal: currentState,
          cityVal: currentCity,
          addr1Err: currentAddress1Error,
          addr2Err: currentAddress2Error,
          pinErr: currentPincodeError,
          countryErr: currentCountryError,
          stateErr: currentStateError,
          cityErr: currentCityError,
          fetchingPin: isFetchingCurrentPincode,
          isCurrent: true,
        ),
        height40,

        // Proceed Button
        GestureDetector(
          onTap: () {
            address1.value = address1Controller.text.trim();
            address2.value = address2Controller.text.trim();
            pincode.value = pincodeController.text.trim();
            state.value = stateController.text.trim();
            city.value = cityController.text.trim();

            if (isSameAsPermanent.value) {
              _syncCurrentWithPermanent();
            } else {
              currentAddress1.value = currentAddress1Controller.text.trim();
              currentAddress2.value = currentAddress2Controller.text.trim();
              currentPincode.value = currentPincodeController.text.trim();
              currentState.value = currentStateController.text.trim();
              currentCity.value = currentCityController.text.trim();
            }

            address1Error.value = address1.value.isEmpty
                ? "Address Line 1 is required"
                : "";
            pincodeError.value = pincode.value.isEmpty
                ? "Pincode is required"
                : "";
            stateError.value = state.value.isEmpty ? "State is required" : "";
            cityError.value = city.value.isEmpty ? "City is required" : "";

            currentAddress1Error.value = currentAddress1.value.isEmpty
                ? "Address Line 1 is required"
                : "";
            currentPincodeError.value = currentPincode.value.isEmpty
                ? "Pincode is required"
                : "";
            currentStateError.value = currentState.value.isEmpty
                ? "State is required"
                : "";
            currentCityError.value = currentCity.value.isEmpty
                ? "City is required"
                : "";

            bool hasError =
                address1Error.value.isNotEmpty ||
                pincodeError.value.isNotEmpty ||
                stateError.value.isNotEmpty ||
                cityError.value.isNotEmpty ||
                currentAddress1Error.value.isNotEmpty ||
                currentPincodeError.value.isNotEmpty ||
                currentStateError.value.isNotEmpty ||
                currentCityError.value.isNotEmpty;
            if (hasError) {
              AppSnackbar.error(
                "Please fill all the required fields correctly.",
              );
              return;
            }

            final box = GetStorage();
            box.write('reg_title', '');
            box.write('title', '');
            box.write('reg_firstName', firstName.value.trim());
            box.write('reg_middleName', midName.value.trim());
            box.write('middleName', midName.value.trim());
            box.write('reg_lastName', lastName.value.trim());
            final userFullName = [
              firstName.value.trim(),
              midName.value.trim(),
              lastName.value.trim(),
            ].where((s) => s.isNotEmpty).join(' ');
            box.write('name', userFullName);
            box.write('reg_name', userFullName);
            box.write('reg_gender', gender.value.trim());
            box.write('reg_email', email.value.trim());
            box.write('reg_dob', dob.value.trim());
            box.write('reg_hasActivationCode', hasCode.value);
            box.write('reg_kitNumber', kitNumber.value.trim());
            box.write('reg_addressLine1', address1.value.trim());
            box.write('reg_addressLine2', address2.value.trim());
            box.write('reg_pincode', pincode.value.trim());
            box.write('reg_country', country.value.trim());
            box.write('reg_state', state.value.trim());
            box.write('reg_city', city.value.trim());
            box.write('reg_isSameAsPermanent', isSameAsPermanent.value);
            box.write('reg_currentAddressLine1', currentAddress1.value.trim());
            box.write('reg_currentAddressLine2', currentAddress2.value.trim());
            box.write('reg_currentPincode', currentPincode.value.trim());
            box.write('reg_currentCountry', currentCountry.value.trim());
            box.write('reg_currentState', currentState.value.trim());
            box.write('reg_currentCity', currentCity.value.trim());

            final rawReg =
                box.read('registrationToken') ??
                box.read('registration_token') ??
                box.read('auth_token') ??
                box.read('token') ??
                '';
            String regToken = rawReg.toString().trim();
            if (regToken == 'null' || regToken == '{}' || regToken == '[]') {
              regToken = '';
            }
            Get.toNamed(
              '/minkyc_view',
              arguments: {'title': '', 'registrationToken': regToken},
            );
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Center(
              child: Text(
                "Proceed to Min KYC",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ),
        height16,

        GestureDetector(
          onTap: previousStep,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.grey.shade300, width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(
                  Icons.keyboard_return_rounded,
                  size: 20,
                  color: Colors.black87,
                ),
                SizedBox(width: 8),
                Text(
                  "Go to Previous Step",
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 36 + MediaQuery.of(context).padding.bottom),
      ],
    );
  }
}

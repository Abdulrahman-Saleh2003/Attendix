//
//
// import 'package:diagnos_ai/controller/Authentication/logIn/login_provider.dart';
// import 'package:diagnos_ai/core/class/crud.dart';
// import 'package:diagnos_ai/core/providers/app_providers.dart';
// import 'package:diagnos_ai/data/remote/auth/login_auth.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:flutter/material.dart';
// import 'login_state.dart';
//
// class LoginController extends Notifier<LoginState> {
//
//   late final TextEditingController emailController;
//   late final TextEditingController phoneController;
//   late final TextEditingController passwordController;
//
//   final formKey = GlobalKey<FormState>();
// final loginData = LoginData(crud: Crud());
//   @override
//   LoginState build() {
//     emailController = TextEditingController();
//     phoneController = TextEditingController();
//     passwordController = TextEditingController();
//
//     ref.onDispose(() {
//       emailController.dispose();
//       phoneController.dispose();
//       passwordController.dispose();
//     });
//
//     return const LoginState();
//   }
//
//   // تغيير النوع
//   void changeType(String type) {
//     state = state.copyWith(selectedType: type);
//   }
//
//   // تغيير الدولة
//   void changeCountry(String code) {
//     state = state.copyWith(countryCode: code);
//   }
//
//   // إظهار/إخفاء كلمة المرور
//   void togglePassword() {
//     state = state.copyWith(
//       isPasswordVisible: !state.isPasswordVisible,
//     );
//   }
//
//
//
//
//
//
// Future<void> login() async {
//   print("Login1 +++++++++++++++++++++++++++++++++++++++++++++");
//
//   if (!formKey.currentState!.validate()) return;
//
//   state = state.copyWith(isLoading: true, loginSuccess: false);
//
//   // إنشاء كائن LoginData
//   // final loginData = LoginData(crud: Crud());
// final loginData = ref.read(loginDataProvider);   // ← هون الفرق
//   final response = await loginData.postData(
//     email: emailController.text.trim(),
//     password: passwordController.text,
//   );
//
//   // التعامل مع الرد
//   response.fold(
//     (statusRequest) {
//       // في حال فشل الطلب
//       print("Login2 +++++++++++++++++++++++++++++++++++++++++++++");
//
//       state = state.copyWith(isLoading: false);
//
//       // تقدر تطبع نوع الخطأ أو تعرض SnackBar
//       print("Login failed: $statusRequest");
//       // مثال:
//       // ScaffoldMessenger.of(context).showSnackBar(...);  // لو عندك context
//     },
//     (responseData) async {
//       // نجح الطلب
//       print("Login +++++++++++++++++++++++++++++++++++++++++++++");
//
//       print("Login Success: $responseData");
//
//       // لو الباك برجع توكن مثلاً
//       // final token = responseData['token'] ?? responseData['access'];
//       // await ref.read(authProvider.notifier).saveToken(token);
//
//       state = state.copyWith(
//         isLoading: false,
//         loginSuccess: true,
//       );
//     },
//   );
// }
//
// }
//

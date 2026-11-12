import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'requests_controller.dart';
import 'requests_state.dart';

final requestsProvider = NotifierProvider<RequestsController, RequestsState>(
  RequestsController.new,
);

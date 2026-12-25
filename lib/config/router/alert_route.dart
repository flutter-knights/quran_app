import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/features/notifications/domain/entities/alert_destination.dart';

void openAlert(GoRouter router, AlertDestination destination) {
  router.routerDelegate.navigatorKey.currentState?.popUntil(
    (route) => route is! PopupRoute,
  );
  final target = switch (destination) {
    AlertDestination.today => AppRouter.homePath,
    AlertDestination.times => AppRouter.timesPath,
    AlertDestination.status => AppRouter.alertsReliabilityPath,
  };
  if (router.state.matchedLocation == target) return;
  router.go(AppRouter.homePath);
  if (target != AppRouter.homePath) router.push(target);
}

import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

enum LiveRouteStatus { onRoute, offRoute, arrived }

class LiveRouteEvaluation {
  const LiveRouteEvaluation({
    required this.status,
    required this.distanceFromRouteMeters,
    required this.distanceToDestinationMeters,
  });

  final LiveRouteStatus status;
  final double distanceFromRouteMeters;
  final double distanceToDestinationMeters;
}

/// Pure Google Maps-style off-route & arrival detector for live walking routes.
abstract final class LiveRouteTracker {
  static const double offRouteThresholdMeters = 20.0;
  static const double arrivalThresholdMeters = 15.0;
  static const Duration rerouteCooldown = Duration(seconds: 7);

  static const double _metersPerDegreeLat = 111320.0;

  /// Evaluates whether [currentPosition] is on the suggested [routePoints],
  /// has deviated off-route (triggering automatic rerouting), or has arrived
  /// at [destination].
  static LiveRouteEvaluation evaluate({
    required LatLng currentPosition,
    required LatLng destination,
    required List<LatLng> routePoints,
  }) {
    final toDestination = _distanceMeters(currentPosition, destination);
    final fromRoute = routePoints.isEmpty
        ? toDestination
        : distanceToPolylineMeters(currentPosition, routePoints);

    if (toDestination <= arrivalThresholdMeters) {
      return LiveRouteEvaluation(
        status: LiveRouteStatus.arrived,
        distanceFromRouteMeters: fromRoute,
        distanceToDestinationMeters: toDestination,
      );
    }

    if (routePoints.isNotEmpty && fromRoute > offRouteThresholdMeters) {
      return LiveRouteEvaluation(
        status: LiveRouteStatus.offRoute,
        distanceFromRouteMeters: fromRoute,
        distanceToDestinationMeters: toDestination,
      );
    }

    return LiveRouteEvaluation(
      status: LiveRouteStatus.onRoute,
      distanceFromRouteMeters: fromRoute,
      distanceToDestinationMeters: toDestination,
    );
  }

  static bool shouldTriggerReroute({
    required DateTime now,
    required DateTime? lastRerouteAt,
    required bool isAlreadyRerouting,
  }) {
    if (isAlreadyRerouting) return false;
    if (lastRerouteAt == null) return true;
    return now.difference(lastRerouteAt) >= rerouteCooldown;
  }

  /// Shortest distance in meters from [point] to any segment of [polyline].
  static double distanceToPolylineMeters(LatLng point, List<LatLng> polyline) {
    if (polyline.isEmpty) return double.infinity;
    if (polyline.length == 1) return _distanceMeters(point, polyline.first);

    var best = double.infinity;
    for (var i = 0; i < polyline.length - 1; i++) {
      final dist = _distanceToSegmentMeters(point, polyline[i], polyline[i + 1]);
      if (dist < best) best = dist;
    }
    return best;
  }

  static double _distanceToSegmentMeters(LatLng p, LatLng a, LatLng b) {
    final cosLat = math.cos(p.latitude * math.pi / 180.0);
    final ax = (a.longitude - p.longitude) * _metersPerDegreeLat * cosLat;
    final ay = (a.latitude - p.latitude) * _metersPerDegreeLat;
    final bx = (b.longitude - p.longitude) * _metersPerDegreeLat * cosLat;
    final by = (b.latitude - p.latitude) * _metersPerDegreeLat;

    final dx = bx - ax;
    final dy = by - ay;
    final lenSq = dx * dx + dy * dy;
    if (lenSq <= 1e-9) {
      return math.sqrt(ax * ax + ay * ay);
    }

    // Project origin (p) onto segment AB clamped to [0, 1].
    final t = (-(ax * dx + ay * dy) / lenSq).clamp(0.0, 1.0);
    final projX = ax + t * dx;
    final projY = ay + t * dy;
    return math.sqrt(projX * projX + projY * projY);
  }

  static double _distanceMeters(LatLng a, LatLng b) {
    final cosLat = math.cos(((a.latitude + b.latitude) * 0.5) * math.pi / 180.0);
    final dx = (b.longitude - a.longitude) * _metersPerDegreeLat * cosLat;
    final dy = (b.latitude - a.latitude) * _metersPerDegreeLat;
    return math.sqrt(dx * dx + dy * dy);
  }
}

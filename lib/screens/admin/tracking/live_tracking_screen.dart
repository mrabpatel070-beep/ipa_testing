import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../../../providers/admin_tracking_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../utils/map_styles.dart';
import '../../../utils/marker_generator.dart';

class LiveTrackingScreen extends StatefulWidget {
  const LiveTrackingScreen({super.key});

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().currentUser;
      if (user != null) {
        context.read<AdminTrackingProvider>().startListening(user.companyId);
      }
    });
  }

  @override
  void dispose() {
    context.read<AdminTrackingProvider>().stopListening();
    _mapController?.dispose();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _mapController?.setMapStyle(MapStyles.darkStyle);
  }

  Map<String, BitmapDescriptor> _cachedMarkers = {};
  Set<Polyline> _polylines = {};

  String? _lastLocationHash;

  // Update markers and polylines
  Future<void> _updateMapElements(
    List<ActiveEmployeeSession> sessions,
    Map<String, Map<String, dynamic>> latestLocations,
  ) async {
    // 1. Create a hash of the current data state to avoid redundant updates
    // Include route length in hash to trigger redraw when route updates
    final currentHash = sessions
        .map(
          (s) =>
              '${s.sessionId}_${s.leadsCount}_${s.routePoints.length}_${latestLocations[s.sessionId]?['timestamp']}',
        )
        .join('|');

    if (_lastLocationHash == currentHash) return; // No changes
    _lastLocationHash = currentHash;

    Set<Marker> markers = {};
    Set<Polyline> polylines = {};
    List<LatLng> allPoints = [];

    print("📍 UpdateMapElements: Processing ${sessions.length} sessions");

    for (var session in sessions) {
      final location = latestLocations[session.sessionId];
      final color = session.color ?? Colors.blue;

      // Draw Polyline (Route History)
      if (session.routePoints.isNotEmpty) {
        final List<LatLng> points =
            session.routePoints
                .map((p) => LatLng(p['lat']!, p['lng']!))
                .toList();

        allPoints.addAll(points); // Add for bounds calculation

        polylines.add(
          Polyline(
            polylineId: PolylineId('route_${session.sessionId}'),
            points: points,
            color: color.withOpacity(0.7),
            width: 4,
            jointType: JointType.round,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
          ),
        );
      }

      // Get location - prefer latestLocation, fallback to session data
      double? lat;
      double? lng;
      String city = 'Unknown';

      if (location != null) {
        lat = location['latitude'] as double;
        lng = location['longitude'] as double;
        city = location['city'] ?? 'Unknown';
        print(
          "   -> Using subcollection location for ${session.userName}: $lat, $lng",
        );
      } else if (session.lastLatitude != null &&
          session.lastLongitude != null) {
        // FALLBACK: Use session's own location data
        lat = session.lastLatitude!;
        lng = session.lastLongitude!;
        city = session.lastCity ?? 'Unknown';
        print(
          "   -> Using SESSION fallback location for ${session.userName}: $lat, $lng",
        );
      }

      if (lat != null && lng != null) {
        allPoints.add(LatLng(lat, lng));

        // Check cache or generate marker
        BitmapDescriptor icon;
        if (_cachedMarkers.containsKey(session.userId)) {
          icon = _cachedMarkers[session.userId]!;
        } else {
          // Generate new icon with specific color
          print("      Generating icon for ${session.userName}...");
          icon = await MarkerGenerator.createCustomMarkerBitmap(
            session.userName,
            color: color,
          );
          _cachedMarkers[session.userId] = icon;
        }

        markers.add(
          Marker(
            markerId: MarkerId(session.sessionId),
            position: LatLng(lat, lng),
            infoWindow: InfoWindow(
              title: session.userName,
              snippet: '$city • ${session.leadsCount} leads',
            ),
            icon: icon,
            anchor: const Offset(0.5, 1.0), // Anchor at bottom tip for teardrop
          ),
        );
      } else {
        print("   -> ❌ NO LOCATION DATA AT ALL for ${session.userName}");
      }
    }

    if (mounted) {
      setState(() {
        _markers = markers;
        _polylines = polylines;
      });

      // Auto-zoom on first load or significant change
      if (allPoints.isNotEmpty && _markers.isNotEmpty) {
        if (_mapController != null &&
            (_lastLocationHash == null || _markers.length == 1)) {
          // First load or single marker -> Fit bounds
          _fitBounds(allPoints);
        }
      }
    }
  }

  Future<void> _fitBounds(List<LatLng> points) async {
    if (points.isEmpty || _mapController == null) return;

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (var p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    try {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat, minLng),
            northeast: LatLng(maxLat, maxLng),
          ),
          100, // Padding
        ),
      );
    } catch (e) {
      print("Error fitting bounds: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      extendBodyBehindAppBar: true, // Transparent AppBar over Map
      appBar: AppBar(
        title: Text(
          'Live Tracking',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Consumer<AdminTrackingProvider>(
        builder: (context, trackingProvider, _) {
          if (trackingProvider.isLoading) {
            return Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.secondary,
              ),
            );
          }

          final activeSessions = trackingProvider.activeSessions;
          final latestLocations = trackingProvider.latestLocations;

          // Trigger marker update when data changes (Safe trigger)
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _updateMapElements(activeSessions, latestLocations);
          });

          // Show empty state if strictly no active sessions and not loading
          if (activeSessions.isEmpty && !trackingProvider.isLoading) {
            // We still show the map so they can see "world view" or empty state on map
          }

          return Stack(
            children: [
              // Google Map
              GoogleMap(
                onMapCreated: _onMapCreated,
                initialCameraPosition: const CameraPosition(
                  target: LatLng(24.1712, 72.6369), // Ambaji, Gujarat
                  zoom: 10,
                ),
                markers: _markers,
                polylines: _polylines,
                myLocationButtonEnabled: false,
                myLocationEnabled: true,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                compassEnabled: false,
                trafficEnabled: false,
              ),

              // Legend (Top Left)
              Positioned(
                top: 100, // Below AppBar
                left: 16,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Active Agents: ${activeSessions.length}',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Dynamic Legend Items (Limit to 5 to avoid overflow)
                      ...activeSessions.take(5).map((session) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: session.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                session.userName.split(' ').first,
                                style: GoogleFonts.outfit(
                                  color: Colors.white70,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      if (activeSessions.length > 5)
                        Text(
                          '+ ${activeSessions.length - 5} others',
                          style: GoogleFonts.outfit(
                            color: Colors.white54,
                            fontSize: 10,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Fit Map Button (Bottom Right above Sheet)
              Positioned(
                right: 16,
                bottom:
                    MediaQuery.of(context).size.height * 0.35, // Above sheet
                child: FloatingActionButton(
                  mini: true,
                  backgroundColor: Colors.black87,
                  child: const Icon(
                    Icons.center_focus_strong,
                    color: Colors.white,
                  ),
                  onPressed: () {
                    // Collect all points again manually
                    List<LatLng> points = [];
                    for (var m in _markers) {
                      points.add(m.position);
                    }
                    _fitBounds(points);
                  },
                ),
              ),

              // Employee List Bottom Sheet
              DraggableScrollableSheet(
                initialChildSize: 0.25,
                minChildSize: 0.1,
                maxChildSize: 0.6,
                builder: (context, scrollController) {
                  return Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E), // Dark card for dark map
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.4),
                          blurRadius: 10,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: ListView.builder(
                      controller: scrollController,
                      padding: EdgeInsets.zero,
                      itemCount: activeSessions.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          // Drag Handle
                          return Center(
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 12),
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          );
                        }

                        final session = activeSessions[index - 1];
                        final location =
                            trackingProvider.latestLocations[session.sessionId];

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildEmployeeCard(
                            session: session,
                            location: location,
                            theme: theme,
                            isDark: true, // Force dark mode look for this sheet
                            onTap: () {
                              if (location != null) {
                                _mapController?.animateCamera(
                                  CameraUpdate.newLatLngZoom(
                                    LatLng(
                                      location['latitude'] as double,
                                      location['longitude'] as double,
                                    ),
                                    15,
                                  ),
                                );
                              }
                            },
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmployeeCard({
    required ActiveEmployeeSession session,
    required Map<String, dynamic>? location,
    required ThemeData theme,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final startTime =
        '${session.startTime.hour.toString().padLeft(2, '0')}:${session.startTime.minute.toString().padLeft(2, '0')}';
    final city = location?['city'] ?? 'Unknown';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Row(
              children: [
                // Status Indicator
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: session.color?.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: session.color,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: session.color!.withOpacity(0.5),
                          blurRadius: 6,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Employee Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.userName,
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Started at $startTime • $city',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),

                // Stats
                Row(
                  children: [
                    // Distance traveled
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${session.distanceTraveled.toStringAsFixed(1)}',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'KM',
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            color: Colors.white38,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    // Leads count
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${session.leadsCount}',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Leads',
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            color: Colors.white38,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

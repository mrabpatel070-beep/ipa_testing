import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:leadbook/services/firestore_service.dart';
import 'package:leadbook/providers/auth_provider.dart';

class EmployeeDayDetailScreen extends StatefulWidget {
  final Map<String, dynamic> sessionData;

  const EmployeeDayDetailScreen({super.key, required this.sessionData});

  @override
  State<EmployeeDayDetailScreen> createState() =>
      _EmployeeDayDetailScreenState();
}

class _EmployeeDayDetailScreenState extends State<EmployeeDayDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  GoogleMapController? _mapController;
  Set<Polyline> _polylines = {};
  Set<Marker> _markers = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchRoute();
  }

  List<Map<String, dynamic>> _events = [];

  Future<void> _fetchRoute() async {
    final user = context.read<AuthProvider>().currentUser;
    final sessionId = widget.sessionData['sessionId'];
    final userId = widget.sessionData['userId'];
    // Firestore Timestamps to DateTime
    final startTime = (widget.sessionData['startTime'] as dynamic)?.toDate();
    final endTime =
        (widget.sessionData['endTime'] as dynamic)?.toDate() ?? DateTime.now();

    if (user != null && sessionId != null) {
      // 1. Fetch Route
      final points = await _firestoreService.getSessionLocationHistory(
        user.companyId,
        sessionId,
      );

      if (points.isNotEmpty) {
        _buildRoute(points);
      }

      // 2. Fetch Leads for Timeline
      if (userId != null && startTime != null) {
        final leads = await _firestoreService.getLeadsForTimeRange(
          user.companyId,
          userId,
          points.isNotEmpty
              ? (points.first['timestamp'] as dynamic).toDate()
              : startTime, // Use first point or session start
          endTime,
        );
        _buildTimeline(leads, startTime, endTime);
      }
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _buildTimeline(
    List<Map<String, dynamic>> leads,
    DateTime start,
    DateTime end,
  ) {
    _events.clear();

    // Add Start Event
    _events.add({
      'type': 'start',
      'time': start,
      'title': 'Shift Started',
      'subtitle': DateFormat('hh:mm a').format(start),
      'icon': Icons.play_circle_fill_rounded,
      'color': Colors.green,
    });

    // Add Leads
    for (var lead in leads) {
      final time = (lead['createdAt'] as dynamic).toDate();
      _events.add({
        'type': 'lead',
        'time': time,
        'title': 'New Lead: ${lead['name']}',
        'subtitle': '${lead['status']} • ${DateFormat('hh:mm a').format(time)}',
        'icon': Icons.person_add_rounded,
        'color': Colors.blue,
        'data': lead,
      });
    }

    // Add End Event (if session completed)
    if (widget.sessionData['status'] == 'completed') {
      _events.add({
        'type': 'end',
        'time': end,
        'title': 'Shift Ended',
        'subtitle': DateFormat('hh:mm a').format(end),
        'icon': Icons.stop_circle_rounded,
        'color': Colors.red,
      });
    }

    // Sort by time
    _events.sort(
      (a, b) => (a['time'] as DateTime).compareTo(b['time'] as DateTime),
    );
  }

  void _buildRoute(List<Map<String, dynamic>> points) {
    List<LatLng> routeCoords = [];
    LatLngBounds? bounds;

    for (var point in points) {
      final lat = point['latitude'] as double;
      final lng = point['longitude'] as double;
      final latLng = LatLng(lat, lng);
      routeCoords.add(latLng);

      // Expand bounds
      if (bounds == null) {
        bounds = LatLngBounds(southwest: latLng, northeast: latLng);
      } else {
        bounds = LatLngBounds(
          southwest: LatLng(
            lat < bounds.southwest.latitude ? lat : bounds.southwest.latitude,
            lng < bounds.southwest.longitude ? lng : bounds.southwest.longitude,
          ),
          northeast: LatLng(
            lat > bounds.northeast.latitude ? lat : bounds.northeast.latitude,
            lng > bounds.northeast.longitude ? lng : bounds.northeast.longitude,
          ),
        );
      }
    }

    // Create Polyline
    _polylines.add(
      Polyline(
        polylineId: const PolylineId('route'),
        points: routeCoords,
        color: Colors.blue,
        width: 5,
      ),
    );

    // Create Start/End Markers
    if (routeCoords.isNotEmpty) {
      _markers.add(
        Marker(
          markerId: const MarkerId('start'),
          position: routeCoords.first,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: const InfoWindow(title: 'Start'),
        ),
      );
      _markers.add(
        Marker(
          markerId: const MarkerId('end'),
          position: routeCoords.last,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: const InfoWindow(title: 'End / Last Known'),
        ),
      );
    }

    setState(() {});

    // Zoom to fit
    if (_mapController != null && bounds != null) {
      Future.delayed(const Duration(milliseconds: 500), () {
        _mapController!.animateCamera(
          CameraUpdate.newLatLngBounds(bounds!, 50),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.only(left: 8, top: 8),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
          ),
          child: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: theme.colorScheme.onSurface,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: Stack(
        children: [
          _isLoading
              ? Center(child: CircularProgressIndicator())
              : GoogleMap(
                initialCameraPosition: const CameraPosition(
                  target: LatLng(20.5937, 78.9629), // India Center
                  zoom: 5,
                ),
                polylines: _polylines,
                markers: _markers,
                onMapCreated: (controller) {
                  _mapController = controller;
                },
                zoomControlsEnabled: false,
              ),

          // Bottom Sheet Summary
          DraggableScrollableSheet(
            initialChildSize: 0.4,
            minChildSize: 0.15,
            maxChildSize: 0.8,
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(24),
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurface.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      widget.sessionData['userName'] ?? 'Employee',
                      style: GoogleFonts.outfit(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('MMMM d, yyyy').format(
                        (widget.sessionData['startTime'] as dynamic)
                                ?.toDate() ??
                            DateTime.now(),
                      ),
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildDetailItem(
                          'Duration',
                          '${widget.sessionData['totalDuration'] ?? 0} min',
                          Icons.timer_outlined,
                          theme,
                        ),
                        _buildDetailItem(
                          'Distance',
                          '${(widget.sessionData['distanceTraveled'] ?? 0).toStringAsFixed(1)} km',
                          Icons.map_outlined,
                          theme,
                        ),
                        _buildDetailItem(
                          'Leads',
                          '${widget.sessionData['leadsCount'] ?? 0}',
                          Icons.person_add_outlined,
                          theme,
                        ),
                      ],
                    ),

                    const Divider(height: 40),

                    // Activity Timeline Header
                    Text(
                      'Activity Timeline',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Timeline Items
                    ..._events.map((event) => _buildTimelineItem(event, theme)),

                    if (_events.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'No detailed activity found.',
                          style: GoogleFonts.outfit(
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(Map<String, dynamic> event, ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Icon(
                event['icon'] as IconData,
                color: event['color'] as Color,
                size: 24,
              ),
              Container(
                width: 2,
                height: 30, // Connect line
                color: theme.dividerColor.withOpacity(0.2),
                margin: const EdgeInsets.only(top: 4),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event['title'] as String,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  event['subtitle'] as String,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(
    String label,
    String value,
    IconData icon,
    ThemeData theme,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: theme.colorScheme.primary),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 12,
            color: theme.colorScheme.onSurface.withOpacity(0.5),
          ),
        ),
      ],
    );
  }
}

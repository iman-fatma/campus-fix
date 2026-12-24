import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/ticket_model.dart';
import '../services/image_cache_service.dart';
import '../theme/app_theme.dart';

class ReportDetailScreen extends StatefulWidget {
  /// The ticket as it looked in the list. Shown immediately, then replaced
  /// by live data from Firestore.
  final TicketModel ticket;

  const ReportDetailScreen({super.key, required this.ticket});

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _stream;

  static const _stepLabels = ['Open', 'Assigned', 'In Progress', 'Resolved'];

  @override
  void initState() {
    super.initState();
    // Created once so rebuilds don't re-subscribe.
    _stream = FirebaseFirestore.instance
        .collection('complaints')
        .doc(widget.ticket.id)
        .snapshots();
  }

  // ---------- helpers ----------

  String _normalize(String status) =>
      status.toLowerCase().replaceAll('_', ' ').trim();

  ({String label, Color bg, Color text}) _statusStyle(String status) {
    switch (_normalize(status)) {
      case 'in progress':
        return (
        label: 'In Progress',
        bg: AppTheme.inProgressBg,
        text: AppTheme.inProgressText,
        );
      case 'assigned':
        return (
        label: 'Assigned',
        bg: AppTheme.assignedBg,
        text: AppTheme.assignedText,
        );
      case 'resolved':
        return (
        label: 'Resolved',
        bg: AppTheme.resolvedBg,
        text: AppTheme.resolvedText,
        );
      case 'rejected':
        return (
        label: 'Rejected',
        bg: const Color(0xFFFEE2E2),
        text: const Color(0xFF991B1B),
        );
      default: // 'open', 'pending' or anything unexpected
        return (
        label: 'Open',
        bg: const Color(0xFFFEF3C7),
        text: const Color(0xFF92400E),
        );
    }
  }

  String _formatDateTime(DateTime d) {
    const months = [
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
    final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final suffix = d.hour >= 12 ? 'PM' : 'AM';
    return '${months[d.month - 1]} ${d.day}, ${d.year} • $hour12:$minute $suffix';
  }

  Future<void> _openMap(TicketModel t) async {
    final url = t.mapsUrl;
    if (url == null) return;
    try {
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!ok) _mapError();
    } catch (_) {
      _mapError();
    }
  }

  void _mapError() {
    Get.snackbar(
      'Could not open map',
      'No app or browser was available to open Google Maps.',
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  /// Copies "lat, lng" to the clipboard and tells the user.
  Future<void> _copyCoordinates(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    Get.snackbar(
      'Copied',
      'Coordinates copied to clipboard.',
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 2),
    );
  }

  /// Zoomable full-screen photo. Tries the large version first; if that is
  /// not cached and there is no internet, it falls back to the detail-size
  /// image that is already on the phone.
  void _showFullImage(String url) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.8,
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Center(
                    child: CachedNetworkImage(
                      imageUrl: ImageCacheService.fullUrl(url),
                      cacheManager: ImageCacheService.manager,
                      fit: BoxFit.contain,
                      progressIndicatorBuilder: (context, _, progress) =>
                          Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              value: progress.progress,
                            ),
                          ),
                      errorWidget: (context, _, __) => CachedNetworkImage(
                        imageUrl: ImageCacheService.detailUrl(url),
                        cacheManager: ImageCacheService.manager,
                        fit: BoxFit.contain,
                        errorWidget: (context, _, __) => const Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white54,
                          size: 48,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- UI pieces ----------

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppTheme.textDark,
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 16, color: Colors.grey.shade600),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'N/A' : value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Shows the exact coordinates (Latitude = y, Longitude = x) with a copy
  /// button. Only call this when `t.hasCoordinates` is true.
  Widget _coordinatesRow(TicketModel t) {
    final lat = t.latitude!.toStringAsFixed(6);
    final lng = t.longitude!.toStringAsFixed(6);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.my_location_outlined,
              size: 16,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 92,
            child: Text(
              'Coordinates',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Latitude (y): $lat',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Longitude (x): $lng',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () => _copyCoordinates('$lat, $lng'),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Icons.copy_rounded,
                size: 18,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Open -> Assigned -> In Progress -> Resolved, with the current step lit.
  Widget _timeline(String status) {
    final norm = _normalize(status);
    var current = _stepLabels.indexWhere((s) => s.toLowerCase() == norm);
    if (current < 0) current = 0; // 'pending' / unknown counts as Open

    const done = Color(0xFF16A34A);
    final todo = Colors.grey.shade300;

    Widget line(bool active, bool visible) => Expanded(
      child: Container(
        height: 3,
        color: visible ? (active ? done : todo) : Colors.transparent,
      ),
    );

    return Row(
      children: List.generate(_stepLabels.length, (i) {
        final reached = i <= current;
        return Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  line(reached, i > 0),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: reached ? done : Colors.white,
                      border: Border.all(
                        color: reached ? done : todo,
                        width: 2,
                      ),
                    ),
                    child: reached
                        ? const Icon(Icons.check, size: 14, color: Colors.white)
                        : null,
                  ),
                  line(i < current, i < _stepLabels.length - 1),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _stepLabels[i],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: i == current ? FontWeight.bold : FontWeight.w500,
                  color: reached ? AppTheme.textDark : Colors.grey.shade500,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  /// Detail-size photo, served from the disk cache when it is there.
  Widget _photo(String url) {
    return InkWell(
      onTap: () => _showFullImage(url),
      borderRadius: BorderRadius.circular(12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: double.infinity,
          height: 220,
          child: CachedNetworkImage(
            imageUrl: ImageCacheService.detailUrl(url),
            cacheManager: ImageCacheService.manager,
            fit: BoxFit.cover,
            placeholder: (context, _) => Container(
              color: AppTheme.backgroundLight,
              child: const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
            errorWidget: (context, _, __) => Container(
              color: AppTheme.backgroundLight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.cloud_off_outlined,
                    color: Colors.grey.shade600,
                    size: 32,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Photo not available offline',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _appBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      iconTheme: const IconThemeData(color: AppTheme.primaryNavy),
      title: Text(
        'Report Details',
        style: TextStyle(
          color: AppTheme.primaryNavy,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
      ),
    );
  }

  // ---------- build ----------

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        // The admin deleted this report while the student was viewing it.
        if (snapshot.hasData && !snapshot.data!.exists) {
          return Scaffold(
            backgroundColor: AppTheme.backgroundLight,
            appBar: _appBar(),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'This report is no longer available.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ),
          );
        }

        // Live data when available, otherwise the ticket from the list.
        TicketModel t = widget.ticket;
        if (snapshot.hasData && snapshot.data!.data() != null) {
          t = TicketModel.fromMap(snapshot.data!.data()!, snapshot.data!.id);
        }

        final style = _statusStyle(t.status);
        final isRejected = _normalize(t.status) == 'rejected';

        return Scaffold(
          backgroundColor: AppTheme.backgroundLight,
          appBar: _appBar(),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ---- header: ticket no, status, title ----
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryNavy.withValues(
                                alpha: 0.08,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              t.ticketNumber,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryNavy,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: style.bg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              style.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: style.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        t.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                ),

                // ---- progress ----
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle('Progress'),
                      if (isRejected)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.cancel_outlined,
                                color: Color(0xFF991B1B),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'This report was rejected by the admin team.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF991B1B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        _timeline(t.status),
                    ],
                  ),
                ),

                // ---- message from the admin team ----
                if (t.assignedTo.isNotEmpty || t.remarks.isNotEmpty)
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('Update from the admin team'),
                        if (t.assignedTo.isNotEmpty)
                          _infoRow(
                            Icons.engineering_outlined,
                            'Assigned to',
                            t.assignedTo,
                          ),
                        if (t.remarks.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppTheme.backgroundLight,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.borderLight),
                              ),
                              child: Text(
                                t.remarks,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textDark,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                // ---- what the student reported ----
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle('Your report'),
                      if (t.description.isNotEmpty)
                        Text(
                          t.description,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: AppTheme.textDark,
                          ),
                        ),
                      if (t.hasImage) ...[
                        const SizedBox(height: 14),
                        _photo(t.imageUrl!),
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            'Tap photo to enlarge',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // ---- details ----
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle('Details'),
                      _infoRow(Icons.category_outlined, 'Category', t.category),
                      _infoRow(Icons.flag_outlined, 'Priority', t.priority),
                      _infoRow(
                        Icons.location_on_outlined,
                        'Location',
                        t.location,
                      ),
                      // exact coordinates right below the location
                      if (t.hasCoordinates) _coordinatesRow(t),
                      if (t.address.isNotEmpty)
                        _infoRow(Icons.map_outlined, 'Address', t.address),
                      _infoRow(
                        Icons.calendar_today_outlined,
                        'Submitted',
                        _formatDateTime(t.createdAt),
                      ),
                      if (t.updatedAt != null)
                        _infoRow(
                          Icons.update,
                          'Last update',
                          _formatDateTime(t.updatedAt!),
                        ),
                      if (t.hasCoordinates) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _openMap(t),
                            icon: const Icon(Icons.map_outlined, size: 18),
                            label: Text(
                              'View on Google Maps',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
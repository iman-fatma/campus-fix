import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../models/ticket_model.dart';

/// One place that owns everything about caching complaint photos:
///  - the disk cache (shared by every CachedNetworkImage in the app)
///  - Cloudinary URL sizes (thumb / detail / full)
///  - background prefetching so photos are ready before the user opens them
class ImageCacheService {
  ImageCacheService._();

  /// Our own cache manager: keeps files for 30 days, max 300 images.
  /// Pass this as `cacheManager:` to EVERY CachedNetworkImage that shows
  /// complaint photos, otherwise the widget uses a different cache and
  /// the prefetched files are never found.
  static final CacheManager manager = CacheManager(
    Config(
      'campusfixImages',
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 300,
    ),
  );

  // c_limit = shrink only (never upscale), w_ = max width, q_auto = smart
  // quality. We use f_jpg (not f_auto) because f_auto can return AVIF,
  // which older Android phones cannot decode in Flutter.
  static const _thumbTransform = 'c_limit,w_400,q_auto,f_jpg';
  static const _detailTransform = 'c_limit,w_900,q_auto,f_jpg';
  static const _fullTransform = 'c_limit,w_1600,q_auto,f_jpg';

  static final RegExp _versionSegment = RegExp(r'^v\d+/');

  /// Inserts a Cloudinary transformation right after `/image/upload/`.
  /// Returns the URL untouched if it is not a plain Cloudinary URL.
  static String _transform(String url, String transformation) {
    const marker = '/image/upload/';
    final i = url.indexOf(marker);
    if (!url.contains('res.cloudinary.com') || i == -1) return url;

    final head = url.substring(0, i + marker.length);
    final tail = url.substring(i + marker.length);

    // Only transform when the next segment is the version (v123456/...).
    // If something else is there, the URL already has a transformation.
    if (!_versionSegment.hasMatch(tail)) return url;

    return '$head$transformation/$tail';
  }

  /// Small image (~400px wide). Not used yet: the report cards have no photo.
  static String thumbUrl(String url) => _transform(url, _thumbTransform);

  /// Medium image for the report detail screen (~900px wide).
  static String detailUrl(String url) => _transform(url, _detailTransform);

  /// Large image for the zoom dialog (~1600px wide).
  static String fullUrl(String url) => _transform(url, _fullTransform);

  // URLs currently being downloaded, so two prefetch runs never download
  // the same file twice at the same time.
  static final Set<String> _inFlight = <String>{};

  /// Downloads every URL that is not already cached, a few at a time.
  /// Never throws: if the phone is offline it simply stops quietly.
  static Future<void> prefetch(
      Iterable<String> urls, {
        int concurrency = 3,
      }) async {
    final queue = urls.where((u) => u.isNotEmpty).toSet().toList();

    Future<void> worker() async {
      while (queue.isNotEmpty) {
        final url = queue.removeAt(0);
        if (!_inFlight.add(url)) continue; // someone else is on it

        try {
          final cached = await manager.getFileFromCache(url);
          final isFresh =
              cached != null && cached.validTill.isAfter(DateTime.now());
          if (!isFresh) {
            await manager.downloadFile(url);
          }
        } on SocketException {
          // No internet: no point trying the rest of the queue.
          queue.clear();
        } catch (e) {
          // One bad image (404, timeout...) must not stop the others.
          debugPrint('Image prefetch failed for $url: $e');
        } finally {
          _inFlight.remove(url);
        }
      }
    }

    await Future.wait(List.generate(concurrency, (_) => worker()));
  }

  /// Prefetches the photos of the most recent tickets (newest first).
  /// Only detail-size images by default, because that is what the report
  /// detail screen displays. Set [includeThumbs] if a list ever shows photos.
  /// Call it WITHOUT await:  unawaited(ImageCacheService.prefetchTickets(x));
  static Future<void> prefetchTickets(
      Iterable<TicketModel> tickets, {
        int limit = 15,
        bool includeThumbs = false,
      }) async {
    final withImages = tickets.where((t) => t.hasImage).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final recent = withImages.take(limit).map((t) => t.imageUrl!).toList();

    if (includeThumbs) {
      await prefetch(recent.map(thumbUrl));
    }
    await prefetch(recent.map(detailUrl));
  }

  /// Wipes every cached photo. The controller calls this on logout or when
  /// another student signs in, so a shared phone never shows old photos.
  static Future<void> clear() => manager.emptyCache();
}
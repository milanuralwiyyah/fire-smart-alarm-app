
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/reading.dart';

class ReadingHistoryCursor {
  final DocumentSnapshot<Map<String, dynamic>> lastDocument;

  const ReadingHistoryCursor(this.lastDocument);
}

class ReadingHistoryPage {
  final List<Reading> readings;
  final ReadingHistoryCursor? nextCursor;

  const ReadingHistoryPage({
    required this.readings,
    required this.nextCursor,
  });

  bool get hasMore => nextCursor != null;
}

class ReadingRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const List<String> _devices = [
    'ESP32_001',
    'ESP32_002',
  ];

  // =========================================================
  // 1. DASHBOARD
  // Mengambil satu data terbaru dari masing-masing ESP32.
  // Menggunakan realtime snapshots.
  // =========================================================

  Stream<List<Reading>> getLatestReadings() {
    final controller = StreamController<List<Reading>>.broadcast();

    final subscriptions = <StreamSubscription>[];
    final deviceReadings = <String, List<Reading>>{};

    controller.onListen = () {
      for (final deviceId in _devices) {
        final query = _firestore
            .collection('fire-activity')
            .where('deviceId', isEqualTo: deviceId)
            .orderBy('timestamp', descending: true)
            .limit(1);

        subscriptions.add(
          query.snapshots().listen(
            (snapshot) {
              deviceReadings[deviceId] =
                  snapshot.docs.map(_convertDocument).toList();

              final combined = deviceReadings.values
                  .expand((items) => items)
                  .toList()
                ..sort(
                  (a, b) => b.timestamp.compareTo(a.timestamp),
                );

              if (!controller.isClosed) {
                controller.add(combined);
              }
            },
            onError: (error, stackTrace) {
              if (!controller.isClosed) {
                controller.addError(error, stackTrace);
              }
            },
          ),
        );
      }
    };

    controller.onCancel = () async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }

      subscriptions.clear();
    };

    return controller.stream;
  }

    // =========================================================
  // STREAM DATA RIWAYAT
  // Kompatibilitas dengan pemanggilan getReadings() lama.
  // =========================================================

  Stream<List<Reading>> getReadings() {
    // Dashboard, riwayat, dan ringkasan hanya membutuhkan data dalam
    // periode retensi aplikasi (7 hari terakhir). Dokumen yang lebih lama
    // tidak perlu ikut dimuat ke listener.
    final sevenDaysAgo = Timestamp.fromDate(
      DateTime.now().subtract(const Duration(days: 7)),
    );

    return _firestore
        .collection('fire-activity')
        .where('timestamp', isGreaterThanOrEqualTo: sevenDaysAgo)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .where((doc) {
            final deviceId =
                doc.data()['deviceId']?.toString() ?? '';

            return _devices.contains(deviceId);
          })
          .map(_convertDocument)
          .toList();
    });
  }

  // =========================================================
  // 2. RIWAYAT
  // Mengambil data dari kedua ESP32 dalam satu query.
  // Diurutkan berdasarkan timestamp terbaru.
  // Menggunakan pagination 20 data per halaman.
  // =========================================================

  Future<ReadingHistoryPage> getReadingsPage({
    int pageSize = 20,
    ReadingHistoryCursor? cursor,
  }) async {
    if (pageSize < 1) {
      throw ArgumentError('pageSize harus lebih dari 0');
    }

    Query<Map<String, dynamic>> query = _firestore
        .collection('fire-activity')
        .where('deviceId', whereIn: _devices)
        .orderBy('timestamp', descending: true)
        .limit(pageSize);

    // Melanjutkan pengambilan setelah dokumen terakhir.
    if (cursor != null) {
      query = query.startAfterDocument(cursor.lastDocument);
    }

    final snapshot = await query.get();

    final readings = snapshot.docs
        .map(_convertDocument)
        .toList();

    // Jika jumlah data mencapai pageSize,
    // halaman berikutnya masih mungkin tersedia.
    final hasMore = snapshot.docs.length == pageSize;

    return ReadingHistoryPage(
      readings: readings,
      nextCursor: hasMore && snapshot.docs.isNotEmpty
          ? ReadingHistoryCursor(snapshot.docs.last)
          : null,
    );
  }

  // =========================================================
  // 3. LAPORAN
  // Mengambil data berdasarkan rentang tanggal.
  // endDate bersifat eksklusif.
  // =========================================================

  Future<List<Reading>> getReadingsByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? deviceId,
  }) async {
    final start = Timestamp.fromDate(
      DateTime(
        startDate.year,
        startDate.month,
        startDate.day,
      ),
    );

    final end = Timestamp.fromDate(
      DateTime(
        endDate.year,
        endDate.month,
        endDate.day,
      ).add(const Duration(days: 1)),
    );

    final devices = deviceId == null ||
            deviceId == 'Semua perangkat'
        ? _devices
        : [deviceId];

    final results = await Future.wait(
      devices.map((id) async {
        final snapshot = await _firestore
            .collection('fire-activity')
            .where('deviceId', isEqualTo: id)
            .where(
              'timestamp',
              isGreaterThanOrEqualTo: start,
            )
            .where(
              'timestamp',
              isLessThan: end,
            )
            .orderBy('timestamp', descending: true)
            .get();

        return snapshot.docs.map(_convertDocument).toList();
      }),
    );

    final readings = results
        .expand((items) => items)
        .toList()
      ..sort(
        (a, b) => b.timestamp.compareTo(a.timestamp),
      );

    return readings;
  }

  // =========================================================
  // 4. KONVERSI DOKUMEN FIRESTORE
  // Mengubah data Firestore menjadi objek Reading.
  // =========================================================

  Reading _convertDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final temperature =
        (data['temperature'] as num?)?.toDouble() ?? -1.0;

    final humidity =
        (data['humidity'] as num?)?.toDouble() ?? -1.0;

    final smoke =
        (data['smoke'] as num?)?.toDouble() ?? 0.0;

    final dhtValid = data['dhtValid'] is bool
        ? data['dhtValid'] as bool
        : temperature >= 0 && humidity >= 0;

    final timestamp = data['timestamp'];

    if (timestamp is! Timestamp) {
      throw FormatException(
        'Timestamp tidak valid pada dokumen ${doc.id}',
      );
    }

    return Reading(
      deviceId: data['deviceId']?.toString() ?? '',
      smoke: smoke,
      temperature: temperature,
      humidity: humidity,
      status: data['status']?.toString() ?? 'Normal',
      timestamp: timestamp.toDate(),
      dhtValid: dhtValid,
    );
  }
}
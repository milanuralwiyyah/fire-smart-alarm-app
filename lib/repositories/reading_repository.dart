
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/reading.dart';

// =========================================================
// MODEL CURSOR RIWAYAT
// =========================================================

class ReadingHistoryCursor {
  final DocumentSnapshot<Map<String, dynamic>> lastDocument;

  const ReadingHistoryCursor(this.lastDocument);
}

// =========================================================
// MODEL HALAMAN RIWAYAT
// =========================================================

class ReadingHistoryPage {
  final List<Reading> readings;
  final ReadingHistoryCursor? nextCursor;

  const ReadingHistoryPage({
    required this.readings,
    required this.nextCursor,
  });

  bool get hasMore => nextCursor != null;
}

// =========================================================
// READING REPOSITORY
// =========================================================

class ReadingRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const List<String> _devices = [
    'ESP32_001',
    'ESP32_002',
  ];

  static const String _collection = 'fire-activity';

  static const Duration _retentionPeriod = Duration(days: 7);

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
            .collection(_collection)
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
  // 2. STREAM DATA LAMA
  // Dipertahankan sementara untuk kompatibilitas.
  // Jangan digunakan sebagai sumber utama dashboard baru.
  // =========================================================

  Stream<List<Reading>> getWebRecentReadings({
    int limitPerDevice = 5,
  }) async* {
    final controller = StreamController<List<Reading>>();
    final subscriptions = <StreamSubscription>[];
    final results = <String, List<Reading>>{};

    try {
      for (final id in _devices) {
        subscriptions.add(
          _firestore
              .collection(_collection)
              .where('deviceId', isEqualTo: id)
              .orderBy('timestamp', descending: true)
              .limit(limitPerDevice)
              .snapshots()
              .listen((snapshot) {
            results[id] =
                snapshot.docs.map(_convertDocument).toList();

            if (results.length == _devices.length &&
                !controller.isClosed) {
              final combined = results.values
                  .expand((items) => items)
                  .toList()
                ..sort(
                  (a, b) => b.timestamp.compareTo(a.timestamp),
                );

              controller.add(combined);
            }
          }, onError: (Object error, StackTrace stack) {
            if (!controller.isClosed) {
              controller.addError(error, stack);
            }
          }),
        );
      }

      yield* controller.stream;
    } finally {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
      await controller.close();
    }
  }

  Stream<List<Reading>> getReadings() {
    final sevenDaysAgo = Timestamp.fromDate(
      DateTime.now().subtract(_retentionPeriod),
    );

    return _firestore
        .collection(_collection)
        .where(
          'timestamp',
          isGreaterThanOrEqualTo: sevenDaysAgo,
        )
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
  // 3. RIWAYAT
  // Pagination Firestore.
  // Mendukung 20, 50, atau 100 data.
  // Filter perangkat dilakukan langsung di Firestore.
  // =========================================================

  Future<ReadingHistoryPage> getReadingsPage({
    int pageSize = 20,
    ReadingHistoryCursor? cursor,
    String? deviceId,
    bool newestFirst = true,
  }) async {
    if (pageSize < 1) {
      throw ArgumentError(
        'pageSize harus lebih dari 0',
      );
    }

    final sevenDaysAgo = Timestamp.fromDate(
      DateTime.now().subtract(_retentionPeriod),
    );

    Query<Map<String, dynamic>> query = _firestore
        .collection(_collection)
        .where(
          'timestamp',
          isGreaterThanOrEqualTo: sevenDaysAgo,
        );

    if (deviceId == null || deviceId == 'Semua perangkat') {
      query = query.where(
        'deviceId',
        whereIn: _devices,
      );
    } else if (_devices.contains(deviceId)) {
      query = query.where(
        'deviceId',
        isEqualTo: deviceId,
      );
    } else {
      return const ReadingHistoryPage(
        readings: [],
        nextCursor: null,
      );
    }

    // Gunakan index timestamp DESC yang sudah tersedia untuk kedua mode.
    // Mode Terlama mengambil bagian paling akhir dari query DESC
    // menggunakan limitToLast, lalu membalik hasil di aplikasi.
    query = query.orderBy('timestamp', descending: true);

    if (newestFirst) {
      if (cursor != null) {
        query = query.startAfterDocument(cursor.lastDocument);
      }

      final snapshot = await query.limit(pageSize).get();
      final readings = snapshot.docs.map(_convertDocument).toList();
      final hasMore = snapshot.docs.length == pageSize;

      return ReadingHistoryPage(
        readings: readings,
        nextCursor: hasMore && snapshot.docs.isNotEmpty
            ? ReadingHistoryCursor(snapshot.docs.last)
            : null,
      );
    }

    // Query tetap DESC agar memakai composite index yang sudah aktif.
    // limitToLast mengambil data paling lama; hasil dibalik agar ASC.
    if (cursor != null) {
      query = query.endBeforeDocument(cursor.lastDocument);
    }
    final snapshot = await query.limitToLast(pageSize).get();
    final readings = snapshot.docs
        .map(_convertDocument)
        .toList()
        .reversed
        .toList();
    final hasMore = snapshot.docs.length == pageSize;

    return ReadingHistoryPage(
      readings: readings,
      // Dalam hasil DESC, dokumen pertama adalah batas untuk halaman
      // yang lebih lama berikutnya.
      nextCursor: hasMore && snapshot.docs.isNotEmpty
          ? ReadingHistoryCursor(snapshot.docs.first)
          : null,
    );
  }

  // =========================================================
  // 4. LAPORAN BERDASARKAN WAKTU
  // Digunakan untuk periode 1 jam, 24 jam, dan 7 hari.
  // endDateTime bersifat eksklusif.
  // =========================================================

  Future<List<Reading>> getReadingsByTimestampRange({
    required DateTime startDateTime,
    required DateTime endDateTime,
    String? deviceId,
  }) async {
    if (!endDateTime.isAfter(startDateTime)) {
      throw ArgumentError(
        'Waktu akhir harus setelah waktu mulai',
      );
    }

    final start = Timestamp.fromDate(startDateTime);
    final end = Timestamp.fromDate(endDateTime);

    final devices = _getSelectedDevices(deviceId);

    if (devices.isEmpty) {
      return [];
    }

    final results = await Future.wait(
      devices.map((id) async {
        final snapshot = await _firestore
            .collection(_collection)
            .where(
              'deviceId',
              isEqualTo: id,
            )
            .where(
              'timestamp',
              isGreaterThanOrEqualTo: start,
            )
            .where(
              'timestamp',
              isLessThan: end,
            )
            .orderBy(
              'timestamp',
              descending: true,
            )
            .get();

        return snapshot.docs
            .map(_convertDocument)
            .toList();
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
  // 5. LAPORAN BERDASARKAN TANGGAL
  // Tanggal awal dan akhir bersifat inklusif.
  // =========================================================

  Future<List<Reading>> getReadingsByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? deviceId,
    int? limitPerDevice,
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

    if (!endDate.isBefore(startDate)) {
      // Rentang tanggal valid.
    } else {
      throw ArgumentError(
        'Tanggal akhir tidak boleh sebelum tanggal awal',
      );
    }

    final devices = _getSelectedDevices(deviceId);

    if (devices.isEmpty) {
      return [];
    }

    final results = await Future.wait(
      devices.map((id) async {
        final query = _firestore
            .collection(_collection)
            .where(
              'deviceId',
              isEqualTo: id,
            )
            .where(
              'timestamp',
              isGreaterThanOrEqualTo: start,
            )
            .where(
              'timestamp',
              isLessThan: end,
            )
            .orderBy(
              'timestamp',
              descending: true,
            );
        final snapshot = await (limitPerDevice == null ? query : query.limit(limitPerDevice)).get();

        return snapshot.docs
            .map(_convertDocument)
            .toList();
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
  // 6. PEMILIHAN PERANGKAT
  // Memastikan query hanya mengambil ESP32 yang terdaftar.
  // =========================================================

  List<String> _getSelectedDevices(String? deviceId) {
    if (deviceId == null || deviceId == 'Semua perangkat') {
      return _devices;
    }

    if (_devices.contains(deviceId)) {
      return [deviceId];
    }

    return [];
  }

  // =========================================================
  // 7. KONVERSI DOKUMEN FIRESTORE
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
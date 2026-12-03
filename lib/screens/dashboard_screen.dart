import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/reading.dart';
import '../repositories/reading_repository.dart';
import '../services/notification_service.dart';

part '../shared/dashboard_state.dart';
part '../shared/dashboard_report.dart';
part '../shared/dashboard_components.dart';
part 'web_dashboard_view.dart';
part 'mobile_dashboard_view.dart';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'local_store.dart';
import 'memory_store.dart';
import 'sqlite_store.dart';

/// sqflite is the real database. It is not available in Chrome, so on the web
/// (layout preview only) an in-memory store is used instead of crashing.
LocalStore createLocalStore() => kIsWeb ? MemoryStore() : SqliteStore();

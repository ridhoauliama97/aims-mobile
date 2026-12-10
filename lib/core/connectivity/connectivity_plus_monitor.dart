import 'package:connectivity_plus/connectivity_plus.dart';

import 'connectivity_monitor.dart';

class ConnectivityPlusMonitor implements ConnectivityMonitor {
  ConnectivityPlusMonitor({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Stream<bool> get onOnline => _connectivity.onConnectivityChanged
      .map(_hasConnection)
      .distinct();

  @override
  Future<bool> isOnline() async => _hasConnection(await _connectivity.checkConnectivity());

  bool _hasConnection(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);
}

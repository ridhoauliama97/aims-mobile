abstract interface class ConnectivityMonitor {
  Stream<bool> get onOnline;

  Future<bool> isOnline();
}

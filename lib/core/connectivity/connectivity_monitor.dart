import 'package:connectivity_plus/connectivity_plus.dart';

abstract interface class ConnectivityMonitor {
  Future<bool> get isOnline;
  Stream<bool> get onChanged;
}

class ConnectivityPlusMonitor implements ConnectivityMonitor {
  ConnectivityPlusMonitor([Connectivity? connectivity])
    : _c = connectivity ?? Connectivity();
  final Connectivity _c;

  bool _online(List<ConnectivityResult> r) =>
      r.any((e) => e != ConnectivityResult.none);

  @override
  Future<bool> get isOnline async => _online(await _c.checkConnectivity());

  @override
  Stream<bool> get onChanged =>
      _c.onConnectivityChanged.map(_online).distinct();
}

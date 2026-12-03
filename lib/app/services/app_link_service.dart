import 'package:app_links/app_links.dart';

abstract class AppLinkService {
  Future<Uri?> getInitialUri();
  Stream<Uri> uriLinkStream();
}

class DefaultAppLinkService implements AppLinkService {
  DefaultAppLinkService({AppLinks? appLinks})
    : _appLinks = appLinks ?? AppLinks();

  final AppLinks _appLinks;

  @override
  Future<Uri?> getInitialUri() {
    return _appLinks.getInitialLink();
  }

  @override
  Stream<Uri> uriLinkStream() {
    return _appLinks.uriLinkStream;
  }
}

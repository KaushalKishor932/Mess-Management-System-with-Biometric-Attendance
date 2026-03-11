enum Flavor {
  admin,
  user,
}

class AppConfig {
  static late Flavor flavor;
  
  static bool get isAdmin => flavor == Flavor.admin;
  static bool get isUser => flavor == Flavor.user;
}

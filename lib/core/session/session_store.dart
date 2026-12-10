abstract interface class SessionStore {
  Future<String?> readCookie();

  Future<void> writeCookie(String value);

  Future<void> clearCookie();

  Future<Map<String, dynamic>?> readProfile();

  Future<void> writeProfile(Map<String, dynamic> json);

  Future<void> clearProfile();
}

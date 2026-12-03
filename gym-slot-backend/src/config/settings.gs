/**
 * settings.gs
 * Konfigurasi yang bisa berubah antar environment.
 * Jangan hardcode secret di constants.gs.
 */

var Settings = (function () {
  /**
   * Mengambil ID Control Spreadsheet dari ScriptProperties.
   * Setup sekali oleh admin menggunakan setup_control.gs.
   */
  function getControlSpreadsheetId() {
    return PropertiesService.getScriptProperties()
      .getProperty('CONTROL_SPREADSHEET_ID');
  }

  /**
   * Mengatur ID Control Spreadsheet.
   * Panggil sekali setelah spreadsheet dibuat.
   */
  function setControlSpreadsheetId(id) {
    PropertiesService.getScriptProperties()
      .setProperty('CONTROL_SPREADSHEET_ID', id);
  }

  /**
   * Mengambil Google OAuth Client ID.
   * Harus sama dengan client ID yang digunakan Flutter.
   */
  function getGoogleClientId() {
    return PropertiesService.getScriptProperties()
      .getProperty('GOOGLE_CLIENT_ID');
  }

  /**
   * Mengatur Google OAuth Client ID.
   */
  function setGoogleClientId(clientId) {
    PropertiesService.getScriptProperties()
      .setProperty('GOOGLE_CLIENT_ID', clientId);
  }

  /**
   * Mengambil Google OAuth Client Secret.
   * Dibutuhkan untuk token exchange (authorization code flow).
   */
  function getGoogleClientSecret() {
    return PropertiesService.getScriptProperties()
      .getProperty('GOOGLE_CLIENT_SECRET');
  }

  /**
   * Mengatur Google OAuth Client Secret.
   * Simpan hanya di ScriptProperties, tidak di source code.
   */
  function setGoogleClientSecret(clientSecret) {
    PropertiesService.getScriptProperties()
      .setProperty('GOOGLE_CLIENT_SECRET', clientSecret);
  }

  /**
   * Mengambil Web App URL (untuk OAuth callback).
   */
  function getWebAppUrl() {
    return PropertiesService.getScriptProperties()
      .getProperty('WEB_APP_URL');
  }

  /**
   * Mengatur Web App URL.
   */
  function setWebAppUrl(url) {
    PropertiesService.getScriptProperties()
      .setProperty('WEB_APP_URL', url);
  }

  /**
   * Mengambil OAuth access token.
   */
  function oauthKey(name, ownerUserId) {
    if (!ownerUserId) throw Error('OAUTH_OWNER_REQUIRED');
    return 'OAUTH.' + name + '.' + ownerUserId;
  }

  function getOAuthAccessToken(ownerUserId) {
    return PropertiesService.getScriptProperties().getProperty(oauthKey('ACCESS_TOKEN', ownerUserId));
  }

  /**
   * Mengambil OAuth refresh token.
   */
  function getOAuthRefreshToken(ownerUserId) {
    return PropertiesService.getScriptProperties().getProperty(oauthKey('REFRESH_TOKEN', ownerUserId));
  }

  /**
   * Mengatur OAuth refresh token.
   * PERINGATAN: ScriptProperties bukan Secret Manager khusus.
   * Evaluasi risiko untuk produksi.
   */
  function setOAuthRefreshToken(token, ownerUserId) {
    PropertiesService.getScriptProperties().setProperty(oauthKey('REFRESH_TOKEN', ownerUserId), token);
  }

  /**
   * Mengatur access token, refresh token, dan expires_at sekaligus.
   */
  function setOAuthTokens(ownerUserId, accessToken, refreshToken, expiresAt) {
    var props = PropertiesService.getScriptProperties();
    props.setProperty(oauthKey('ACCESS_TOKEN', ownerUserId), accessToken);
    props.setProperty(oauthKey('REFRESH_TOKEN', ownerUserId), refreshToken || '');
    if (expiresAt) {
      props.setProperty(oauthKey('EXPIRES_AT', ownerUserId), String(expiresAt));
    }
  }

  /**
   * Menghapus semua token OAuth (disconnect).
   */
  function clearOAuthTokens(ownerUserId) {
    var props = PropertiesService.getScriptProperties();
    props.deleteProperty(oauthKey('ACCESS_TOKEN', ownerUserId));
    props.deleteProperty(oauthKey('REFRESH_TOKEN', ownerUserId));
    props.deleteProperty(oauthKey('EXPIRES_AT', ownerUserId));
  }

  /**
   * Mengecek apakah token masih berlaku.
   */
  function isTokenValid(ownerUserId) {
    var expiresAt = PropertiesService.getScriptProperties().getProperty(oauthKey('EXPIRES_AT', ownerUserId));
    if (!expiresAt) return false;
    return Number(expiresAt) > Date.now();
  }

  return {
    getControlSpreadsheetId: getControlSpreadsheetId,
    setControlSpreadsheetId: setControlSpreadsheetId,
    getGoogleClientId: getGoogleClientId,
    setGoogleClientId: setGoogleClientId,
    getGoogleClientSecret: getGoogleClientSecret,
    setGoogleClientSecret: setGoogleClientSecret,
    getWebAppUrl: getWebAppUrl,
    setWebAppUrl: setWebAppUrl,
    getOAuthAccessToken: getOAuthAccessToken,
    getOAuthRefreshToken: getOAuthRefreshToken,
    setOAuthRefreshToken: setOAuthRefreshToken,
    setOAuthTokens: setOAuthTokens,
    clearOAuthTokens: clearOAuthTokens,
    isTokenValid: isTokenValid,
  };
})();

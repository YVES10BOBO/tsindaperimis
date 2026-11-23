/// Izina rya app riri hamwe gusa: rihindure hano rihinduke hose muri app.
/// (Izina rigaragara munsi y'agashushanyo kuri telefoni rihindurwa muri
/// android/app/src/main/AndroidManifest.xml → android:label.)
class AppInfo {
  AppInfo._();

  static const String name = 'Genda Neza';
  static const String tagline =
      'Iga. Witoze. Tsinda.\nMenya amategeko, urinde ubuzima.';
  static const String version = '1.0.2';

  /// Integuza igaragara (Google Play isaba ko app idahagarariye Leta ivuga ko
  /// itari iya Leta kandi igaragaza inkomoko y'amakuru).
  static const String disclaimer =
      "Genda Neza ntabwo ari app ya Leta cyangwa y'urwego rwa Leta, kandi ntihagarariye Leta y'u Rwanda, "
      "Polisi y'u Rwanda cyangwa urundi rwego. Ni ubufasha bwigenga bwo kwiga. "
      "Amakuru yemewe aboneka kuri police.gov.rw, irembo.gov.rw na minijust.gov.rw.";
  static const String disclaimerShort =
      "Ntabwo ari app ya Leta. Ni ubufasha bwigenga bwo kwiga. Amakuru yemewe: police.gov.rw";

  /// Premium ihishwe kugeza kwishyura nyabyo (MTN MoMo / Airtel Money) bihujwe.
  /// Ubu ibirimo byose ni ubuntu; shyiramo `true` iyo kwishyura byakozwe.
  static const bool premiumEnabled = false;

  /// Utubuto two kumva amajwi (🔊) duhishwe ku bakoresha kugeza amajwi yafashwe.
  /// Shyiramo `true` iyo amajwi y'amasomo/ibibazo yashyizweho muri dashboard.
  static const bool audioEnabled = false;
}

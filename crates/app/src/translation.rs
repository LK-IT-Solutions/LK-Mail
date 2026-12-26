//! The app's language. Every text that QML shows goes through `qsTr()`; the German catalog
//! (`i18n/de.json`, kept current with `tools/i18n.py`) gives each source text its German text.
//! A text that the catalog does not have shows in English, as do the texts that Rust makes.

const GERMAN: &str = include_str!("../i18n/de.json");

unsafe extern "C" {
    fn hyperbox_app_install_catalog(json: *const std::ffi::c_char, length: usize);
}

/// Shows the app in German. `HYPERBOX_LANGUAGE=en` keeps the English source texts. Call after
/// the QGuiApplication exists and before the first QML loads, from the GUI thread.
pub fn install() {
    if std::env::var("HYPERBOX_LANGUAGE").is_ok_and(|language| language.starts_with("en")) {
        return;
    }
    // SAFETY: the app object exists, this is the GUI thread, and the catalog is a static string
    // that the call only reads.
    unsafe { hyperbox_app_install_catalog(GERMAN.as_ptr().cast(), GERMAN.len()) };
}

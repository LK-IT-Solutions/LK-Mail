#pragma once

#include <cstddef>

extern "C" {

// Shows the catalog's text for each `qsTr()` source text that it has. The catalog is a JSON
// object in UTF-8: "source": "text", or "source": ["for 1", "for any other count"] for a text
// with a count (`%n`). Call after the QGuiApplication exists and before the first QML loads,
// from the GUI thread.
void hyperbox_app_install_catalog(const char *json, size_t length);
}

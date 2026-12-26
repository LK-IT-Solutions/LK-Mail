#include "translation.h"

#include <QtCore/QByteArray>
#include <QtCore/QCoreApplication>
#include <QtCore/QHash>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QStringList>
#include <QtCore/QTranslator>

namespace {

// One catalog for every context: a source text has the same text wherever QML shows it. A text
// with two meanings in German gives its second one a disambiguation, `qsTr("Archive", "mailbox")`;
// the entry of that one is the source text, U+0004, then the disambiguation.
class Catalog final : public QTranslator {
public:
    Catalog(const QJsonObject &texts, QObject *parent) : QTranslator(parent)
    {
        m_texts.reserve(texts.size());
        for (auto it = texts.constBegin(); it != texts.constEnd(); ++it) {
            QStringList forms;
            if (it.value().isArray()) {
                const QJsonArray array = it.value().toArray();
                for (const auto &form : array)
                    forms.append(form.toString());
            } else {
                forms.append(it.value().toString());
            }
            m_texts.insert(it.key(), forms);
        }
    }

    bool isEmpty() const override { return m_texts.isEmpty(); }

    // Two forms: the first for exactly 1, the second for every other count. Qt puts the count
    // in place of `%n` afterwards. A null result makes Qt show the source text.
    QString translate(const char *, const char *sourceText, const char *disambiguation,
                      int n) const override
    {
        const QString source = QString::fromUtf8(sourceText);
        auto found = m_texts.constEnd();
        if (disambiguation && *disambiguation) {
            const QString entry = source + QLatin1Char('\x04') + QString::fromUtf8(disambiguation);
            found = m_texts.constFind(entry);
        }
        if (found == m_texts.constEnd())
            found = m_texts.constFind(source);
        if (found == m_texts.constEnd() || found->isEmpty())
            return {};
        const bool other = n >= 0 && n != 1 && found->size() > 1;
        return found->at(other ? 1 : 0);
    }

private:
    QHash<QString, QStringList> m_texts;
};

}

void hyperbox_app_install_catalog(const char *json, size_t length)
{
    const QByteArray bytes = QByteArray::fromRawData(json, qsizetype(length));
    const QJsonObject texts = QJsonDocument::fromJson(bytes).object();
    QCoreApplication::installTranslator(new Catalog(texts, QCoreApplication::instance()));
}

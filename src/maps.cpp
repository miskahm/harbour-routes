#include "maps.h"
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkProxy>
#include <QRegularExpression>
#include <QStorageInfo>

Maps::Maps(QString directory, QString manifest, quint16 port)
    : dir(directory)
    , serverPort(port)
{
    network.setProxy(QNetworkProxy::NoProxy);
    timeout.setSingleShot(true);
    timeout.setInterval(30000);
    connect(&timeout, &QTimer::timeout, this,
        [this] { stop("Map transfer timed out. Check the connection and retry."); });
    QFile file(manifest);
    if (file.open(QIODevice::ReadOnly)) {
        const QRegularExpression slug("^[a-z]{2,32}$"), digest("^[a-f0-9]{64}$");
        for (auto item : QJsonDocument::fromJson(file.readAll()).array()) {
            auto row = item.toObject();
            auto id = row.value("id").toString();
            if (slug.match(id).hasMatch() && digest.match(row.value("sha256").toString()).hasMatch()
                && row.value("bytes").toInt() > 20 && !row.value("name").toString().isEmpty())
                catalogue.insert(id, row.toVariantMap());
        }
    }
    if (catalogue.isEmpty())
        status = "No map catalogue installed";
}

QVariantList Maps::regions() const
{
    QVariantList rows;
    for (auto region : catalogue) {
        QFileInfo file(path(region.value("id").toString()));
        region.insert("installed", file.isFile());
        region.insert("sizeMatches", file.size() == region.value("bytes").toLongLong());
        rows.append(region);
    }
    return rows;
}

void Maps::download(QString id)
{
    if (reply || !catalogue.contains(id))
        return;
    expected = catalogue.value(id).value("bytes").toLongLong();
    QStorageInfo disk(dir);
    if (disk.isValid() && disk.bytesAvailable() < expected + 16 * 1024 * 1024) {
        stop("Not enough free space for this map");
        return;
    }
    output.reset(new QSaveFile(path(id)));
    if (!output->open(QIODevice::WriteOnly)) {
        stop("Cannot create map file");
        return;
    }
    current = id;
    status.clear();
    received = 0;
    hash.reset();
    // Only the loopback end of the user's SSH tunnel. Never forward via a system proxy.
    QNetworkRequest request(QUrl(QString("http://127.0.0.1:%1/%2.atlas").arg(serverPort).arg(id)));
#if QT_VERSION >= QT_VERSION_CHECK(5, 9, 0)
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);
#endif
    reply = network.get(request);
    reply->setReadBufferSize(256 * 1024);
    connect(reply, &QIODevice::readyRead, this, &Maps::consume);
    connect(reply, &QNetworkReply::finished, this, &Maps::finish);
    timeout.start();
    emit changed();
}

void Maps::consume()
{
    if (!reply || reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt() != 200)
        return stop("Map unavailable. Check the map server.");
    timeout.start();
    auto previous = received * 100 / expected;
    while (reply->bytesAvailable()) {
        auto chunk = reply->read(65536);
        if (chunk.isEmpty() || received + chunk.size() > expected)
            return stop("Unexpected map size");
        if (output->write(chunk) != chunk.size())
            return stop("Could not write map. Check free space.");
        received += chunk.size();
        hash.addData(chunk);
    }
    if (received * 100 / expected != previous)
        emit changed();
}

void Maps::finish()
{
    if (reply->error() != QNetworkReply::NoError)
        return stop("Cannot reach the map server. Start the Routes tunnel and retry.");
    consume();
    if (!reply)
        return;
    if (received != expected
        || hash.result().toHex() != catalogue.value(current).value("sha256").toByteArray())
        return stop("Map verification failed. Check the catalogue version.");
    if (!output->commit())
        return stop("Could not install map");
    stop(catalogue.value(current).value("name").toString() + " is ready offline");
    emit mapsChanged();
}

void Maps::stop(QString message)
{
    timeout.stop();
    if (reply) {
        reply->disconnect(this);
        if (reply->isRunning())
            reply->abort();
        reply->deleteLater();
        reply = nullptr;
    }
    output.reset();
    current.clear();
    status = message;
    emit changed();
}

void Maps::cancel()
{
    if (reply)
        stop("Download cancelled");
}

void Maps::remove(QString id)
{
    if (reply || !catalogue.contains(id))
        return;
    if (!QFile::remove(path(id)))
        return stop("Could not remove map");
    stop("Map removed. Workouts are unchanged.");
    emit mapsChanged();
}

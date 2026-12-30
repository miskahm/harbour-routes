#include "maps.h"
#include "mapsforge.h"
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>

#include <QRegularExpression>
#include <QStorageInfo>

Maps::Maps(QString directory, QString manifest, QUrl source)
    : dir(directory)
    , base(source)
{

    timeout.setSingleShot(true);
    timeout.setInterval(30000);
    connect(&timeout, &QTimer::timeout, this,
        [this] { stop("Map transfer timed out. Check the connection and retry."); });
    QFile file(manifest);
    if (file.open(QIODevice::ReadOnly)) {
        const QRegularExpression slug("^[a-z]{2,32}$");
        for (auto item : QJsonDocument::fromJson(file.readAll()).array()) {
            auto row = item.toObject();
            auto id = row.value("id").toString();
            if (slug.match(id).hasMatch() && row.value("bytes").toInt() > 20
                && !row.value("name").toString().isEmpty())
                catalogue.insert(id, row.toVariantMap());
        }
    }
    if (catalogue.isEmpty())
        status = "No map catalogue installed";
}

QString Maps::installedPath(QString id) const
{
    auto legacy = dir + "/" + id + ".atlas";
    return !QFileInfo::exists(path(id)) && QFileInfo::exists(legacy) ? legacy : path(id);
}

QVariantList Maps::regions() const
{
    QVariantList rows;
    for (auto region : catalogue) {
        QFileInfo file(installedPath(region.value("id").toString()));
        region.insert("installed", file.isFile());
        if (file.isFile())
            region.insert("bytes", file.size());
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
    header.clear();
    QNetworkRequest request(base.resolved(QUrl(id + ".map")));
    request.setRawHeader("User-Agent", "harbour-routes/0.3.0 (Sailfish OS)");
    request.setRawHeader("Accept-Encoding", "identity");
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
        return stop("Map unavailable. Try again later.");
    timeout.start();
    if (!received) {
        expected = reply->header(QNetworkRequest::ContentLengthHeader).toLongLong();
        if (expected < 100 || expected > 4LL * 1024 * 1024 * 1024)
            return stop("Invalid map size");
        QStorageInfo disk(dir);
        if (disk.isValid() && disk.bytesAvailable() < expected + 16 * 1024 * 1024)
            return stop("Not enough free space for this map");
    }
    auto previous = received * 100 / expected;
    while (reply->bytesAvailable()) {
        auto chunk = reply->read(65536);
        if (chunk.isEmpty() || received + chunk.size() > expected)
            return stop("Unexpected map size");
        if (output->write(chunk) != chunk.size())
            return stop("Could not write map. Check free space.");
        received += chunk.size();
        if (header.size() < 65536)
            header.append(chunk.left(65536 - header.size()));
    }
    if (received * 100 / expected != previous)
        emit changed();
}

void Maps::finish()
{
    if (reply->error() != QNetworkReply::NoError)
        return stop("Map download failed. Check your connection and retry.");
    consume();
    if (!reply)
        return;
    Mapsforge map;
    if (received != expected || !map.parse(header, received))
        return stop("Incomplete or invalid Mapsforge file");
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
    if (!QFile::remove(installedPath(id)))
        return stop("Could not remove map");
    stop("Map removed. Workouts are unchanged.");
    emit mapsChanged();
}

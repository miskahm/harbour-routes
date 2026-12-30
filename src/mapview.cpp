#include "mapview.h"
#include <QDataStream>
#include <QDir>
#include <QFile>
#include <QPainter>
#include <QStandardPaths>
#include <QtEndian>
#include <QtMath>
#include <zlib.h>

static QPointF project(const QVariantMap& fix)
{
    double lon = fix.value("lon").toDouble();
    double lat = qBound(-85., fix.value("lat").toDouble(), 85.);
    return { (lon + 180) * 4096 / 360, 2048 * (1 - asinh(tan(qDegreesToRadians(lat))) / M_PI) };
}
MapView::MapView() { reload(); }

void MapView::reload()
{
    index.clear();
    maps.clear();
    cachedScale = 0;
    QDir dir(QStandardPaths::writableLocation(QStandardPaths::AppDataLocation));
    for (const auto& file : dir.entryList(QStringList { "*.map" }, QDir::Files)) {
        QFile f(dir.filePath(file));
        Mapsforge map;
        if (f.open(QIODevice::ReadOnly) && map.parse(f.read(65536), f.size()))
            maps.insert(f.fileName(), map);
    }
    for (const auto& file : dir.entryList(QStringList { "*.atlas" }, QDir::Files)) {
        QFile f(dir.filePath(file));
        if (!f.open(QIODevice::ReadOnly))
            continue;
        QDataStream in(&f);
        quint32 signature, count;
        in >> signature >> count;
        if (in.status() != QDataStream::Ok || signature != 0x52544531 || count > 500000)
            continue;
        const auto size = f.size();
        for (quint32 i = 0; i < count; i++) {
            quint32 key, pos, len;
            in >> key >> pos >> len;
            if (in.status() != QDataStream::Ok || key >= 1u << 24 || pos < 8 + count * 12 || len < 5
                || len > 8388608 || qint64(pos) + len > size)
                break;
            // Border cells occur in both extracts. Prefer the denser one and draw it once.
            if (index.value(key).length < len)
                index.insert(key, Cell { f.fileName(), pos, len });
        }
    }
    update();
}

static QByteArray decompress(const QByteArray& data)
{
    if (data.size() < 5)
        return { };
    auto bytes = reinterpret_cast<const uchar*>(data.constData());
    uLongf length = qFromBigEndian<quint32>(bytes);
    if (!length || length > 16777216)
        return { };
    QByteArray result(int(length), Qt::Uninitialized);
    if (uncompress(reinterpret_cast<Bytef*>(result.data()), &length, bytes + 4, data.size() - 4) != Z_OK
        || length != uLongf(result.size()))
        return { };
    return result;
}

void MapView::setRegion(QVariantMap value)
{
    if (area == value)
        return;
    area = value;
    update();
    emit changed();
}
void MapView::setPoints(QVariantList value)
{
    if (track == value)
        return;
    track = value;
    path.clear();
    breaks.clear();
    for (auto point : track) {
        auto v = point.toMap();
        if (v.value("segment").toBool())
            breaks.append(path.size());
        path << project(v);
    }
    update();
    emit changed();
}
void MapView::setFollow(bool value)
{
    tracking = value;
    reset();
    emit changed();
}
void MapView::reset()
{
    manual = false;
    offset = { };
    scale = 0;
    update();
}
void MapView::zoom(int delta)
{
    if (scale <= 0)
        return;
    scale = qBound(128., scale * qPow(2., delta), 65536.);
    manual = true;
    update();
}
void MapView::moveBy(double dx, double dy)
{
    if (scale <= 0)
        return;
    offset -= QPointF(dx, dy) / scale;
    manual = true;
    update();
}
void MapView::render(QPainter& p, QSize size)
{
    p.fillRect(QRect(QPoint(), size), QColor("#1d1b19"));
    p.setRenderHint(QPainter::Antialiasing);
    QPointF half(size.width() / 2., size.height() / 2.);
    auto min = center - half / scale, max = center + half / scale;
    QVector<Feature> layers[10];
    QFile f;
    bool covered = false;
    for (auto it = maps.constBegin(); it != maps.constEnd(); ++it)
        covered |= it.value().render(it.key(), center, scale, size, layers);
    if (!index.isEmpty() && scale >= 220) {
        for (int x = qFloor(min.x()); x <= qFloor(max.x()); x++)
            for (int y = qFloor(min.y()); y <= qFloor(max.y()); y++) {
                if (x < 0 || y < 0 || x >= 4096 || y >= 4096)
                    continue;
                auto cell = index.value((x << 12) | y);
                if (!cell.length)
                    continue;
                if (f.fileName() != cell.path) {
                    f.close();
                    f.setFileName(cell.path);
                }
                if ((!f.isOpen() && !f.open(QIODevice::ReadOnly)) || !f.seek(cell.offset))
                    continue;
                auto raw = decompress(f.read(cell.length));
                covered |= !raw.isEmpty();
                QDataStream in(raw);
                while (!in.atEnd() && in.status() == QDataStream::Ok) {
                    quint8 layer;
                    QByteArray name;
                    quint16 count;
                    quint32 length;
                    in >> layer >> length;
                    if (length == 0xffffffffu)
                        length = 0;
                    if (in.status() != QDataStream::Ok || length > 4096)
                        break;
                    name.resize(int(length));
                    if (length && in.readRawData(name.data(), int(length)) != int(length))
                        break;
                    in >> count;
                    if (in.status() != QDataStream::Ok || layer >= 10 || !count
                        || in.device()->bytesAvailable() < 4 * count)
                        break;
                    if ((scale < 1400 && (layer == 4 || layer == 5))
                        || (scale < 512 && (layer == 6 || layer == 3 || layer == 8))) {
                        in.skipRawData(count * 4);
                        continue;
                    }
                    QPolygonF line;
                    for (int i = 0; i < count; i++) {
                        qint16 u, v;
                        in >> u >> v;
                        line << half + (QPointF(x + u / 8192., y + v / 8192.) - center) * scale;
                    }
                    auto box = line.boundingRect().adjusted(-3, -3, 3, 3);
                    if (box.intersects(QRectF(QPointF(), size)))
                        layers[layer].append({ line, QString::fromUtf8(name) });
                }
            }
    }
    const char* colors[]
        = { "#254037", "#25445e", "#5986ab", "#766e64", "#66635c", "#837f75", "#a8a195", "#c9ab7f" };
    const double widths[] = { 0, 0, 2, 2, 1.8, 2.4, 4, 6 };
    double factor = qBound(.55, qSqrt(scale / 4800.), 2.2);
    for (int k = 0; k < 8; k++) {
        if (k < 2) {
            p.setPen(Qt::NoPen);
            p.setBrush(QColor(colors[k]));
        } else {
            p.setBrush(Qt::NoBrush);
            p.setPen(QPen(QColor(colors[k]), widths[k] * factor, k == 4 ? Qt::DashLine : Qt::SolidLine,
                Qt::RoundCap, Qt::RoundJoin));
        }
        for (const auto& feat : layers[k]) {
            if (k < 2)
                p.drawPolygon(feat.line);
            else
                p.drawPolyline(feat.line);
        }
    }
    QFont font = p.font();
    font.setPixelSize(qBound(16, size.width() / 42, 32));
    p.setFont(font);
    QSet<QString> seen;
    QList<QRectF> labels;
    for (int k = 9; k >= 6; k--) {
        if (k < 8 && scale < 2200)
            continue;
        for (const auto& feat : layers[k]) {
            if (feat.name.isEmpty() || seen.contains(feat.name))
                continue;
            auto anchor = feat.line.at(feat.line.size() / 2);
            QRectF rect = p.fontMetrics().boundingRect(feat.name).adjusted(-7, -5, 7, 5);
            rect.moveCenter(anchor);
            if (!QRectF(QPointF(), size).contains(rect))
                continue;
            bool overlap = false;
            for (auto other : labels)
                if (rect.intersects(other)) {
                    overlap = true;
                    break;
                }
            if (overlap)
                continue;
            labels.append(rect);
            seen.insert(feat.name);
            p.setPen(Qt::NoPen);
            p.setBrush(QColor(19, 17, 16, 215));
            p.drawRoundedRect(rect, 5, 5);
            p.setPen(k >= 8 ? QColor("#ffe6bc") : QColor("#efebe2"));
            p.drawText(rect, Qt::AlignCenter, feat.name);
        }
    }
    if (!covered) {
        p.setPen(Qt::white);
        p.drawText(QRect(QPoint(), size), Qt::AlignTop | Qt::AlignHCenter,
            (index.isEmpty() && maps.isEmpty()) || scale >= 220 ? "Route only · no offline map"
                                                                : "Zoom in for streets");
    }
}
void MapView::paint(QPainter* p)
{
    QSize size(qRound(width()), qRound(height()));
    if (size.isEmpty())
        return;
    QPointF half(width() / 2, height() / 2);
    if (path.isEmpty() && area.isEmpty()) {
        p->fillRect(QRectF(0, 0, width(), height()), QColor("#1d1b19"));
        return;
    }
    auto box = path.boundingRect();
    QPointF focus = path.isEmpty() ? project(area) : tracking ? path.last() : box.center();
    if (!manual) {
        if (path.isEmpty())
            scale = 1024;
        else if (tracking)
            scale = 4096;
        else
            scale = qBound(1.,
                qMin(width() * .82 / qMax(1e-6, box.width()), height() * .76 / qMax(1e-6, box.height())),
                8192.);
    }
    center = focus + offset;
    if (cachedScale != scale || center != cachedCenter || background.size() != size) {
        background = QImage(size, QImage::Format_ARGB32_Premultiplied);
        QPainter map(&background);
        render(map, size);
        cachedCenter = center;
        cachedScale = scale;
    }
    p->drawImage(0, 0, background);
    p->setRenderHint(QPainter::Antialiasing);
    if (path.isEmpty()) {
        p->setPen(QPen(QColor("#eda100"), 3, Qt::DashLine));
        p->setBrush(Qt::NoBrush);
        p->drawEllipse(half - offset * scale, 24, 24);
        return;
    }
    QPolygonF screen;
    for (auto pt : path)
        screen << half + (pt - center) * scale;
    for (int pass = 0; pass < 2; pass++) {
        p->setPen(QPen(pass ? QColor("#2ec48c") : QColor("#0b2a1d"), pass ? 9 : 16, Qt::SolidLine,
            Qt::RoundCap, Qt::RoundJoin));
        for (int i = 0; i < breaks.size(); i++) {
            int start = breaks[i], end = breaks.value(i + 1, screen.size());
            p->drawPolyline(screen.constData() + start, end - start);
        }
    }
    p->setPen(QPen(QColor("#131110"), 4));
    p->setBrush(Qt::white);
    p->drawEllipse(screen.first(), 13, 13);
    p->setBrush(QColor("#eda100"));
    p->drawEllipse(screen.last(), 15, 15);
}

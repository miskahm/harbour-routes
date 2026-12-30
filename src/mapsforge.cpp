// Mapsforge v5 wire format:
// https://github.com/mapsforge/mapsforge/blob/master/docs/Specification-Binary-Map-File.md
#include "mapsforge.h"
#include <QFile>
#include <QtMath>

namespace {
struct Invalid { };
void check(bool valid)
{
    if (!valid)
        throw Invalid();
}

// Bounds are local to a single header, tile or way, including length-prefixed fields.
struct Reader {
    const char* p;
    const char* end;
    explicit Reader(const QByteArray& bytes)
        : p(bytes.constData())
        , end(p + bytes.size())
    {
    }
    const char* take(int n)
    {
        check(n >= 0 && n <= end - p);
        auto start = p;
        p += n;
        return start;
    }
    int byte() { return uchar(*take(1)); }
    quint64 number(int n)
    {
        quint64 result = 0;
        while (n--)
            result = (result << 8) | byte();
        return result;
    }
    int var(bool sign = false)
    {
        quint64 value = 0;
        for (int shift = 0; shift <= 28; shift += 7) {
            int b = byte();
            const bool last = !(b & 128);
            value |= quint64(b & (last && sign ? 63 : 127)) << shift;
            if (last) {
                check(value <= 0x7fffffff);
                return sign && (b & 64) ? -int(value) : int(value);
            }
        }
        throw Invalid();
    }
    QByteArray string()
    {
        int n = var();
        check(n <= 65535);
        return QByteArray(take(n), n);
    }
};

double tileY(double lat, double n) { return n * .5 * (1 - asinh(tan(qDegreesToRadians(lat))) / M_PI); }

int layerFor(const QByteArray& tag)
{
    if (tag.startsWith("highway=")) {
        auto h = tag.mid(8);
        if (h == "motorway" || h == "trunk" || h == "primary" || h == "secondary" || h == "tertiary")
            return 7;
        if (h == "residential" || h == "service" || h == "living_street" || h == "unclassified")
            return 6;
        if (h == "footway" || h == "pedestrian" || h == "cycleway")
            return 5;
        return 4;
    }
    if (tag == "natural=sea")
        return 1;
    if (tag == "natural=nosea")
        return 0;
    if (tag == "natural=water" || tag == "landuse=reservoir" || tag == "waterway=riverbank")
        return 1;
    if (tag == "natural=coastline" || tag.startsWith("waterway="))
        return 2;
    if (tag == "railway=rail")
        return 3;
    if (tag == "natural=wood" || tag == "landuse=forest" || tag == "leisure=park" || tag == "leisure=pitch")
        return 0;
    return -1;
}

void way(Reader in, const QVector<QByteArray>& tags, QPointF origin, QPointF center, double scale, QSize size,
    QVector<Feature>* layers, int& budget)
{
    in.take(2); // subtile bitmap
    int count = in.byte() & 15, layer = -1;
    int ids[15];
    for (int i = 0; i < count; ++i) {
        ids[i] = in.var();
        check(ids[i] < tags.size());
        layer = qMax(layer, layerFor(tags[ids[i]]));
    }
    if (layer < 0 || (scale < 1400 && (layer == 4 || layer == 5))
        || (scale < 512 && (layer == 3 || layer == 6)))
        return;
    for (int i = 0; i < count; ++i) {
        const auto& tag = tags[ids[i]];
        if (tag.endsWith("=%s"))
            in.string();
        else if (tag.endsWith("=%b"))
            in.take(1);
        else if (tag.endsWith("=%h"))
            in.take(2);
        else if (tag.endsWith("=%i") || tag.endsWith("=%f"))
            in.take(4);
    }
    int flags = in.byte();
    QString name;
    if (flags & 128)
        name = QString::fromUtf8(in.string().left(512)).section(QChar(13), 0, 0);
    if (flags & 64)
        in.string();
    if (flags & 32)
        in.string();
    if (flags & 16) {
        in.var(true);
        in.var(true);
    }
    int blocks = flags & 8 ? in.var() : 1;
    check(blocks <= 4096);
    while (blocks--) {
        int rings = in.var();
        check(rings <= 4096);
        for (int ring = 0; ring < rings; ++ring) {
            int nodes = in.var();
            check(nodes >= 2 && nodes <= 65536 && nodes <= budget);
            budget -= nodes;
            QPolygonF line;
            qint64 lat = 0, lon = 0, dy = 0, dx = 0;
            for (int i = 0; i < nodes; ++i) {
                if (i <= 1 || !(flags & 4))
                    dx = dy = 0;
                dy += in.var(true);
                dx += in.var(true);
                lat += dy;
                lon += dx;
                double y = origin.y() + lat / 1e6, x = origin.x() + lon / 1e6;
                check(qAbs(y) < 86 && qAbs(x) <= 181);
                if (!ring)
                    line << QPointF(size.width() / 2., size.height() / 2.)
                            + (QPointF((x + 180) * 4096 / 360, tileY(y, 4096)) - center) * scale;
            }
            if (!ring && line.boundingRect().adjusted(-3, -3, 3, 3).intersects(QRectF(QPointF(), size)))
                layers[layer].append({ line, name });
        }
    }
}
}

bool Mapsforge::parse(const QByteArray& header, qint64 fileSize)
{
    intervals.clear();
    tags.clear();
    try {
        Reader in(header);
        check(header.startsWith("mapsforge binary OSM"));
        in.take(20);
        quint64 length = in.number(4);
        check(length <= 65512 && length + 24 <= quint64(header.size()));
        in.end = in.p + length;
        const auto version = in.number(4);
        check(version >= 3 && version <= 5 && in.number(8) == quint64(fileSize));
        in.take(8);
        auto coord = [&] { return qint32(in.number(4)) / 1e6; };
        double south = coord(), west = coord(), north = coord(), east = coord();
        check(south >= -90 && north <= 90 && south < north && west >= -180 && east <= 180 && west < east);
        in.take(2);
        check(in.string() == "Mercator");
        int flags = in.byte();
        check(!(flags & 128));
        if (flags & 64)
            in.take(8);
        if (flags & 32)
            in.take(1);
        for (int bit : { 16, 8, 4 })
            if (flags & bit)
                in.string();
        for (int group = 0; group < 2; ++group) {
            int entries = in.number(2);
            check(entries <= 8192);
            while (entries--) {
                auto tag = in.string();
                if (group)
                    tags.append(tag);
            }
        }
        int count = in.byte();
        check(count && count <= 8);
        quint64 previous = length + 24;
        while (count--) {
            int base = in.byte(), low = in.byte(), high = in.byte();
            check(base <= 16 && low <= high && high <= 24);
            int n = 1 << base;
            // Polar bounds and 180 degrees are inclusive in the overview map.
            auto column = [n](double lon) { return qBound(0, qFloor((lon + 180) * n / 360), n - 1); };
            auto row = [n](double lat) {
                return qBound(0, qFloor(tileY(qBound(-85.05113, lat, 85.05113), n)), n - 1);
            };
            int x = column(west), y = row(north);
            int width = column(east) - x + 1, height = row(south) - y + 1;
            quint64 start = in.number(8), bytes = in.number(8);
            check(start >= previous && start <= quint64(fileSize) && bytes <= quint64(fileSize) - start
                && bytes >= quint64(width) * height * 5);
            intervals.append({ base, high - low + 1, x, y, width, height, qint64(start), qint64(bytes) });
            previous = start + bytes;
        }
        check(previous == quint64(fileSize) && in.p == in.end);
        return true;
    } catch (Invalid&) {
        intervals.clear();
        return false;
    }
}

bool Mapsforge::render(
    const QString& path, QPointF center, double scale, QSize size, QVector<Feature>* layers) const
{
    if (intervals.isEmpty() || (intervals.last().base <= 5 ? scale >= 220 : scale < 220))
        return false;
    const auto& zoom = intervals.last();
    double n = 1 << zoom.base;
    QPointF half(size.width() / 2., size.height() / 2.);
    auto min = (center - half / scale) * (n / 4096), max = (center + half / scale) * (n / 4096);
    QFile file(path);
    bool covered = false;
    int budget = 500000;
    int tiles = 0;
    for (int y = qMax(zoom.top, qFloor(min.y())); y <= qFloor(max.y()) && y < zoom.top + zoom.height; ++y)
        for (int x = qMax(zoom.left, qFloor(min.x())); x <= qFloor(max.x()) && x < zoom.left + zoom.width;
            ++x) {
            if (++tiles > 1024 || budget <= 0)
                return covered;
            if (!file.isOpen() && !file.open(QIODevice::ReadOnly))
                return false;
            try {
                qint64 index = qint64(y - zoom.top) * zoom.width + x - zoom.left;
                qint64 total = qint64(zoom.width) * zoom.height;
                check(file.seek(zoom.start + 5 * index));
                auto entry = file.read(10);
                Reader offsets(entry);
                quint64 start = offsets.number(5) & 0x7fffffffffULL;
                quint64 end = index + 1 == total ? quint64(zoom.length) : offsets.number(5) & 0x7fffffffffULL;
                if (start == end)
                    continue;
                check(start >= quint64(total * 5) && end <= quint64(zoom.length) && end > start
                    && end - start <= 8388608);
                check(file.seek(zoom.start + start));
                auto tile = file.read(end - start);
                Reader in(tile);
                qint64 ways = 0;
                for (int level = 0; level < zoom.levels; ++level) {
                    in.var();
                    ways += in.var();
                }
                check(ways < 100000);
                in.take(in.var());
                QPointF origin(x * 360. / n - 180, qRadiansToDegrees(atan(sinh(M_PI * (1 - 2 * y / n)))));
                while (ways--) {
                    int length = in.var();
                    Reader part = in;
                    in.take(length);
                    part.end = in.p;
                    way(part, tags, origin, center, scale, size, layers, budget);
                }
                covered = true;
            } catch (Invalid&) {
                continue;
            }
        }
    return covered;
}

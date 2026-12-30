// Convert a regional OSM PBF into independently compressed Web Mercator cells.
#include <QDataStream>
#include <QFile>
#include <QMap>
#include <QPolygonF>
#include <QtMath>
#include <cstdio>
#include <osmium/handler/node_locations_for_ways.hpp>
#include <osmium/index/map/sparse_mem_array.hpp>
#include <osmium/io/pbf_input.hpp>
#include <osmium/visitor.hpp>

struct Atlas : osmium::handler::Handler {
    QMap<int, QByteArray> cells;
    static QPointF project(osmium::Location loc)
    {
        return { (loc.lon() + 180) * 4096 / 360,
            2048 * (1 - asinh(tan(qDegreesToRadians(loc.lat()))) / M_PI) };
    }
    void add(int layer, const QByteArray& name, const QPolygonF& pts)
    {
        auto box = pts.boundingRect();
        // Keep long coastlines and road relations local.
        if (box.width() > 1.5 || box.height() > 1.5) {
            if (pts.size() <= 2)
                return;
            int m = pts.size() / 2;
            if (layer == 1)
                layer = 2;
            if (layer == 0)
                return;
            add(layer, name, pts.mid(0, m + 1));
            add(layer, name, pts.mid(m));
            return;
        }
        for (int x = qFloor(box.left() - .005); x <= qFloor(box.right() + .005); ++x)
            for (int y = qFloor(box.top() - .005); y <= qFloor(box.bottom() + .005); ++y) {
                auto& cell = cells[(x << 12) | y];
                QDataStream out(&cell, QIODevice::Append);
                out << quint8(layer) << name << quint16(pts.size());
                for (auto p : pts)
                    out << qint16(qRound((p.x() - x) * 8192)) << qint16(qRound((p.y() - y) * 8192));
            }
    }
    void node(const osmium::Node& n)
    {
        auto place = n.tags()["place"];
        if (!place || !n.tags()["name"])
            return;
        QByteArray kind(place);
        if (kind == "city" || kind == "town" || kind == "village" || kind == "suburb"
            || kind == "neighbourhood") {
            QPolygonF p;
            p << project(n.location());
            add(kind == "town" || kind == "city" ? 9 : 8, n.tags()["name"], p);
        }
    }
    void way(const osmium::Way& w)
    {
        const auto& t = w.tags();
        int layer = -1;
        if (t["highway"]) {
            QByteArray h(t["highway"]);
            layer = h == "motorway" || h == "trunk" || h == "primary" || h == "secondary" || h == "tertiary"
                ? 7
                : h == "residential" || h == "unclassified" || h == "living_street" || h == "service" ? 6
                : h == "cycleway" || h == "footway" || h == "pedestrian"                              ? 5
                                                                                                      : 4;
        } else if (t.has_tag("natural", "water") || t.has_tag("landuse", "reservoir"))
            layer = w.is_closed() ? 1 : 2;
        else if (t.has_tag("natural", "coastline") || t.has_tag("waterway", "river")
            || t.has_tag("waterway", "stream"))
            layer = 2;
        else if (t.has_tag("railway", "rail"))
            layer = 3;
        else if (w.is_closed()
            && (t.has_tag("leisure", "park") || t.has_tag("natural", "wood") || t.has_tag("landuse", "forest")
                || t.has_tag("leisure", "pitch")))
            layer = 0;
        if (layer < 0 || w.nodes().size() < 2 || w.nodes().size() > 65535)
            return;
        QPolygonF p;
        for (auto& n : w.nodes()) {
            if (!n.location().valid())
                return;
            p << project(n.location());
        }
        add(layer, layer >= 6 || layer == 1 ? t["name"] : nullptr, p);
    }
    void save(QString path)
    {
        QFile f(path);
        if (!f.open(QIODevice::WriteOnly))
            throw std::runtime_error("Cannot write atlas");
        QDataStream out(&f);
        out << quint32(0x52544531) << quint32(cells.size());
        quint32 offset = 8 + cells.size() * 12;
        for (auto it = cells.begin(); it != cells.end(); ++it) {
            it.value() = qCompress(it.value(), 3);
            out << quint32(it.key()) << offset << quint32(it.value().size());
            offset += it.value().size();
        }
        for (auto& data : cells)
            if (f.write(data) != data.size())
                throw std::runtime_error("Write error");
        fprintf(stderr, "%d cells, %u bytes\n", cells.size(), offset);
    }
};
int main(int argc, char** argv)
{
    if (argc != 3)
        return 1;
    using Index = osmium::index::map::SparseMemArray<osmium::unsigned_object_id_type, osmium::Location>;
    Index index;
    osmium::handler::NodeLocationsForWays<Index> handler(index);
    handler.ignore_errors();
    osmium::io::Reader reader(argv[1], osmium::osm_entity_bits::node | osmium::osm_entity_bits::way);
    Atlas atlas;
    osmium::apply(reader, handler, atlas);
    reader.close();
    atlas.save(argv[2]);
}

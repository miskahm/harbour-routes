#include "mapview.h"
#include <QDir>
#include <QGuiApplication>
#include <QPainter>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <cassert>
int main(int argc, char** argv)
{
    QTemporaryDir tmp;
    qputenv("XDG_DATA_HOME", tmp.path().toUtf8());
    QGuiApplication app(argc, argv);
    QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dir);
    QDir source(argv[1]);
    for (const auto& file : source.entryList(QStringList { "*.atlas", "*.map" }, QDir::Files))
        assert(QFile::link(source.absoluteFilePath(file), dir + "/" + file));
    assert(!source.entryList(QStringList { "*.atlas", "*.map" }, QDir::Files).isEmpty());
    MapView view;
    view.setWidth(920);
    view.setHeight(700);
    view.setPoints({ QVariantMap { { "lat", 60.17 }, { "lon", 24.94 }, { "segment", true } },
        QVariantMap { { "lat", 60.173 }, { "lon", 24.941 } },
        QVariantMap { { "lat", 60.174 }, { "lon", 24.945 } } });
    QImage image(920, 700, QImage::Format_ARGB32_Premultiplied);
    QPainter painter(&image);
    view.paint(&painter);
    painter.end();
    assert(image.save(argv[2]));
    if (QFile::exists(dir + "/world@world.map")) {
        // A wide track fits below the detailed street layer's minimum scale.
        view.setPoints({ QVariantMap { { "lat", 59.4 }, { "lon", 24.7 }, { "segment", true } },
            QVariantMap { { "lat", 60.2 }, { "lon", 24.9 } } });
        QPainter world(&image);
        view.paint(&world);
        world.end();
        assert(image.save("build/world-test.png"));
        int water = 0;
        for (int y=0; y<image.height(); ++y)
            for (int x=0; x<image.width(); ++x)
                water += image.pixel(x,y) == 0xff25445e;
        assert(water > 10000);
    }
    struct City {
        const char* country;
        double lat, lon;
    };
    for (auto city : { City { "asia@china@macau",22.194,113.542 }, City { "denmark", 55.676, 12.57 }, City { "estonia", 59.437, 24.75 },
             City { "finland", 60.17, 24.94 }, City { "iceland", 64.146, -21.94 },
             City { "latvia", 56.95, 24.11 }, City { "lithuania", 54.687, 25.28 },
             City { "norway", 59.914, 10.75 }, City { "sweden", 59.33, 18.06 } }) {
        auto path = dir + "/" + city.country + ".atlas";
        if (!QFile::exists(path)) path = dir + "/" + city.country + ".map";
        if (!QFile::exists(path))
            continue;
        view.setPoints({ QVariantMap { { "lat", city.lat }, { "lon", city.lon }, { "segment", true } } });
        auto pixels = [&] {
            QPainter p(&image);
            view.paint(&p);
            p.end();
            int painted = 0;
            for (int y = 100; y < image.height(); y++)
                for (int x = 0; x < image.width(); x++)
                    painted += image.pixel(x, y) != 0xff1d1b19;
            return painted;
        };
        assert(pixels() > 10000);
        if (path.endsWith(".map")) assert(image.save(QString("build/") + city.country + ".png"));
        assert(QFile::remove(path));
        view.reload();
        assert(pixels() < 2000);
        fprintf(stderr, "Rendered and removed %s\n", city.country);
    }
}

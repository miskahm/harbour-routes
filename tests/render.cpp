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
    assert(QFile::link(QFileInfo(argv[1]).absoluteFilePath(), dir + "/finland.atlas"));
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
}

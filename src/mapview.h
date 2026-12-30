#pragma once
#include "mapsforge.h"
#include <QHash>
#include <QImage>
#include <QPolygonF>
#include <QQuickPaintedItem>
#include <QSet>
#include <QVariant>

class MapView : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(QVariantList points READ points WRITE setPoints NOTIFY changed)
    Q_PROPERTY(QVariantMap region READ region WRITE setRegion NOTIFY changed)
    Q_PROPERTY(bool follow READ follow WRITE setFollow NOTIFY changed)
public:
    MapView();
    void paint(QPainter* painter) override;
    QVariantList points() const { return track; }
    QVariantMap region() const { return area; }
    bool follow() const { return tracking; }
    void setPoints(QVariantList value);
    void setRegion(QVariantMap value);
    void setFollow(bool value);
    Q_INVOKABLE void zoom(int delta);
    Q_INVOKABLE void moveBy(double dx, double dy);
    Q_INVOKABLE void reset();
    Q_INVOKABLE void reload();
signals:
    void changed();

private:
    void render(QPainter& p, QSize size);
    QVariantList track;
    QVariantMap area;
    QPolygonF path;
    QList<int> breaks;
    bool tracking = false, manual = false;
    QPointF center, offset;
    double scale = 0;
    QImage background;
    QPointF cachedCenter;
    double cachedScale = 0;
    struct Cell {
        QString path;
        quint32 offset = 0, length = 0;
    };
    QHash<int, Cell> index;
    QMap<QString, Mapsforge> maps;
};

#pragma once
#include <QPolygonF>
#include <QString>
#include <QVector>

struct Feature {
    QPolygonF line;
    QString name;
};

// Read only visible vector tiles, leaving the full country file on disk.
class Mapsforge {
public:
    bool parse(const QByteArray& header, qint64 fileSize);
    bool render(
        const QString& path, QPointF center, double scale, QSize size, QVector<Feature>* layers) const;

private:
    struct Interval {
        int base, levels, left, top, width, height;
        qint64 start, length;
    };
    QVector<Interval> intervals;
    QVector<QByteArray> tags;
};

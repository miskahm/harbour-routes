#pragma once
#include <QDate>
#include <QDir>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QMap>
#include <QObject>
#include <QSaveFile>
#include <QStandardPaths>
#include <QVariant>

// Each app owns exactly one replaceable snapshot. Never import into ring tables.
class Exchange : public QObject {
    Q_OBJECT
public:
    explicit Exchange(bool ring,
        QString folder = QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation) + "/Routes")
        : dir(folder)
        , own(ring ? "oura" : "workouts")
        , peer(ring ? "workouts" : "oura")
    {
    }
    Q_INVOKABLE QString publishWorkouts(QVariantList history)
    {
        if (own != "workouts")
            return "Wrong source";
        QJsonArray rows;
        for (auto record : history) {
            auto item = record.toMap();
            QJsonObject row;
            for (QString key : QStringList { "sport", "date", "time", "ms", "meters" })
                row.insert(key, QJsonValue::fromVariant(item.value(key)));
            rows.append(row);
        }
        return publish(rows);
    }
    Q_INVOKABLE QString publishRing(QString summary, bool demo)
    {
        if (own != "oura" || demo)
            return "Live ring data required";
        auto root = QJsonDocument::fromJson(summary.toUtf8()).object();
        QMap<QString, QJsonObject> days;
        auto activity = root.value("activity_daily").toObject();
        for (auto key : activity.keys()) {
            auto item = activity.value(key).toObject();
            for (QString field : QStringList { "steps", "active_kcal" })
                if (item.value(field).isDouble())
                    days[key].insert(field, item.value(field));
        }
        for (auto value : root.value("nights").toArray()) {
            auto night = value.toObject();
            auto day = night.value("wake_ymd").toString(night.value("ymd").toString());
            auto score = night.value("sleep_score").toObject().value("score");
            if (score.isDouble())
                days[day].insert("sleep", score);
        }
        QJsonArray rows;
        for (auto day : days.keys()) {
            if (!QDate::fromString(day, Qt::ISODate).isValid())
                continue;
            days[day].insert("date", day);
            rows.prepend(days[day]);
        }
        if (rows.isEmpty())
            return "No ring data available";
        return publish(rows);
    }
    Q_INVOKABLE QVariantMap read()
    {
        QFile file(path(peer));
        if (!file.exists())
            return { { "status", "No snapshot from " + peer + " yet" } };
        QFileInfo info(file);
        if (!info.isFile() || info.isSymLink() || info.size() > limit)
            return { { "status", "Invalid snapshot" } };
        if (!file.open(QIODevice::ReadOnly))
            return { { "status", file.errorString() } };
        auto obj = QJsonDocument::fromJson(file.read(limit + 1)).object();
        double updated = obj.value("updated").toDouble(-1);
        if (updated < 0 || updated > 253402300799999. || file.size() > limit
            || obj.value("version").toInt() != 1 || obj.value("source").toString() != peer
            || !obj.value("rows").isArray())
            return { { "status", "Invalid snapshot" } };
        QVariantList rows;
        for (auto v : obj.value("rows").toArray()) {
            auto r = v.toObject();
            auto date = r.value("date").toString();
            if (date.size() != 10 || !QDate::fromString(date, Qt::ISODate).isValid())
                continue;
            if (peer == "workouts") {
                if (!QStringList { "Run", "Walk", "Ride", "Hike" }.contains(r.value("sport").toString())
                    || !QTime::fromString(r.value("time").toString(), "HH:mm").isValid()
                    || r.value("meters").toDouble(-1) < 0 || r.value("ms").toDouble(-1) < 0)
                    continue;
            } else {
                for (QString field : QStringList { "sleep", "steps", "active_kcal" })
                    if (r.value(field).toDouble(-1) < 0
                        || r.value(field).toDouble() > (field == "sleep" ? 100 : 1000000))
                        r.remove(field);
            }
            QVariantMap row { { "date", date } };
            const QStringList fields = peer == "workouts" ? QStringList { "time", "ms", "sport", "meters" }
                                                          : QStringList { "sleep", "steps", "active_kcal" };
            for (const auto& field : fields)
                if (r.contains(field))
                    row.insert(field, r.value(field).toVariant());
            if (row.size() > 1)
                rows.append(row);
        }
        return { { "status",
                     "Shared " + QDateTime::fromMSecsSinceEpoch(qint64(updated)).toString("dd MMM HH:mm") },
            { "rows", rows } };
    }
    Q_INVOKABLE QString withdraw()
    {
        QFile f(path(own));
        return !f.exists() || f.remove() ? "Shared file removed" : f.errorString();
    }

private:
    static const int limit = 4194304;
    QString dir, own, peer;
    QString path(QString source) const { return dir + "/" + source + "-v1.json"; }
    QString publish(QJsonArray rows)
    {
        QJsonObject obj { { "source", own }, { "version", 1 },
            { "updated", double(QDateTime::currentMSecsSinceEpoch()) }, { "rows", rows } };
        auto bytes = QJsonDocument(obj).toJson(QJsonDocument::Compact);
        if (bytes.size() > limit)
            return "Snapshot too large";
        QDir().mkpath(dir);
        QSaveFile file(path(own));
        if (!file.open(QIODevice::WriteOnly) || !file.setPermissions(QFile::ReadOwner | QFile::WriteOwner)
            || file.write(bytes) != bytes.size() || !file.commit())
            return "Cannot share • " + file.errorString();
        return QString("Shared %1 summaries").arg(rows.size());
    }
};

#include "tracker.h"
#include <QDateTime>
#include <QDir>
#include <QSaveFile>
#include <QSqlError>
#include <QStandardPaths>
#include <QUuid>
#include <QXmlStreamWriter>
#include <QtMath>

static qint64 now() { return QDateTime::currentMSecsSinceEpoch(); }

static bool validInterval(int km) { return km == 0 || km == 1 || km == 5 || km == 10; }

Tracker::Tracker(QString path)
{
    db = QSqlDatabase::addDatabase("QSQLITE", QUuid::createUuid().toString());
    db.setDatabaseName(path);
    if (!db.open()) {
        report(db.lastError().text());
        return;
    }
    if (!query("CREATE TABLE IF NOT EXISTS workouts(id INTEGER PRIMARY KEY AUTOINCREMENT, sport TEXT, "
               "started INTEGER, ms INTEGER DEFAULT 0, meters REAL DEFAULT 0, saved INTEGER DEFAULT 0)")
            .isActive()
        || !query("CREATE TABLE IF NOT EXISTS fixes(workout INTEGER, stamp INTEGER, lat REAL, lon REAL, "
                  "segment INTEGER, ms INTEGER, meters REAL, PRIMARY KEY(workout,stamp))")
            .isActive())
        return;
    if (query("CREATE TABLE IF NOT EXISTS preferences(name TEXT PRIMARY KEY, value INTEGER)").isActive()) {
        auto pref = query("SELECT value FROM preferences WHERE name='sounds'");
        if (pref.next())
            audible = pref.value(0).toBool();
        auto interval = query("SELECT value FROM preferences WHERE name='milestoneKm'");
        if (interval.next() && validInterval(interval.value(0).toInt()))
            intervalKm = interval.value(0).toInt();
    }
    startTimer.setTimerType(Qt::PreciseTimer);
    connect(&startTimer, &QTimer::timeout, this, [this] {
        --remaining;
        if (remaining == 0) {
            startTimer.stop();
            begin("Run");
        } else {
            play("tick");
        }
        emit countdownChanged();
    });
    auto q = query("SELECT id,sport,ms,meters FROM workouts WHERE saved=0");
    if (!q.isActive())
        return;
    if (q.next()) {
        current = q.value(0).toInt();
        type = q.value(1).toString();
        duration = q.value(2).toLongLong();
        meters = q.value(3).toDouble();
        report("Recovered workout • paused");
    }
    refresh();
    ready = true;
    connect(&tick, &QTimer::timeout, this, [this] {
        if (elapsed() / 10000 > duration / 10000 && !checkpoint())
            pause();
        emit changed();
    });
}

Tracker::~Tracker()
{
    if (active)
        checkpoint();
    auto name = db.connectionName();
    db = QSqlDatabase();
    QSqlDatabase::removeDatabase(name);
}

QSqlQuery Tracker::query(QString sql, QVariantList args)
{
    QSqlQuery q(db);
    if (q.prepare(sql)) {
        for (auto v : args)
            q.addBindValue(v);
        if (q.exec())
            return q;
    }
    report("Storage error • " + q.lastError().text());
    return q;
}

void Tracker::report(QString text)
{
    status = text;
    emit messageChanged();
}

void Tracker::refresh()
{
    QVariantList result;
    auto q = query(
        "SELECT id,sport,started,ms,meters FROM workouts WHERE saved=1 ORDER BY started DESC,id DESC");
    while (q.next()) {
        auto date = QDateTime::fromMSecsSinceEpoch(q.value(2).toLongLong());
        result.append(QVariantMap { { "id", q.value(0) }, { "sport", q.value(1) },
            { "date", date.toString("yyyy-MM-dd") }, { "time", date.toString("HH:mm") }, { "ms", q.value(3) },
            { "meters", q.value(4) },
            { "recent",
                date.date() >= QDate::currentDate().addDays(-6) && date.date() <= QDate::currentDate() } });
    }
    records = result;
    emit historyChanged();
}

qint64 Tracker::elapsed() const { return duration + (active ? clock.elapsed() : 0); }
QVariantMap Tracker::live() const
{
    return { { "id", current }, { "sport", type }, { "ms", elapsed() }, { "meters", meters },
        { "accuracy", active && lastSignal && now() - lastSignal < 15000 ? precision : 0 } };
}

void Tracker::setSounds(bool enabled)
{
    if (enabled == audible)
        return;
    if (!query("INSERT OR REPLACE INTO preferences(name,value) VALUES('sounds',?)", { int(enabled) }).isActive())
        return;
    audible = enabled;
    emit soundsChanged();
}

void Tracker::setMilestoneKm(int km)
{
    if (!validInterval(km) || km == intervalKm)
        return;
    if (!query("INSERT OR REPLACE INTO preferences(name,value) VALUES('milestoneKm',?)", { km }).isActive())
        return;
    intervalKm = km;
    emit milestoneKmChanged();
}

void Tracker::play(const QString& name)
{
    if (audible)
        emit cue(name);
}

void Tracker::cancelStart()
{
    if (!remaining)
        return;
    startTimer.stop();
    remaining = 0;
    emit countdownChanged();
}

void Tracker::start(QString sport)
{
    if (!ready || current || remaining || !QStringList { "Run", "Walk", "Ride", "Hike" }.contains(sport))
        return;
    if (sport == "Run") {
        remaining = 3;
        startTimer.start(1000);
        emit countdownChanged();
        play("tick");
        return;
    }
    begin(sport);
}

void Tracker::begin(QString sport)
{
    auto q = query("INSERT INTO workouts(sport,started) VALUES(?,?)", { sport, now() });
    if (!q.isActive())
        return;
    current = q.lastInsertId().toInt();
    type = sport;
    duration = lastTime = 0;
    meters = 0;
    resume();
}
void Tracker::resume()
{
    if (!current || active)
        return;
    report("");
    newSegment = true;
    lastSignal = 0;
    began = now();
    active = true;
    clock.start();
    tick.start(1000);
    play("go");
    emit stateChanged();
    emit changed();
}
bool Tracker::checkpoint()
{
    if (active)
        duration += clock.restart();
    return query("UPDATE workouts SET ms=?,meters=? WHERE id=?", { duration, meters, current }).isActive();
}
void Tracker::pause()
{
    if (!active)
        return;
    checkpoint();
    active = false;
    tick.stop();
    play("pause");
    emit stateChanged();
    emit changed();
}
bool Tracker::finish(bool save)
{
    if (!current)
        return false;
    pause();
    if (save) {
        if (!query("UPDATE workouts SET saved=1,ms=?,meters=? WHERE id=?", { duration, meters, current })
                .isActive())
            return false;
    } else if (!erase(current))
        return false;
    if (save)
        play("save");
    current = 0;
    approximate.clear();
    duration = 0;
    meters = 0;
    type.clear();
    report("");
    refresh();
    emit changed();
    return true;
}
bool Tracker::remove(int id)
{
    if (id <= 0 || id == current || !erase(id))
        return false;
    refresh();
    return true;
}
bool Tracker::erase(int id)
{
    if (!db.transaction()) {
        report(db.lastError().text());
        return false;
    }
    if (!query("DELETE FROM fixes WHERE workout=?", { id }).isActive()
        || !query("DELETE FROM workouts WHERE id=?", { id }).isActive() || !db.commit()) {
        db.rollback();
        report("Could not remove workout");
        return false;
    }
    return true;
}

void Tracker::fix(double lat, double lon, double accuracy, qint64 stamp)
{
    if (!active || !qIsFinite(lat) || !qIsFinite(lon) || qAbs(lat) > 90 || qAbs(lon) > 180
        || !(accuracy > 0 && accuracy <= 10000) || stamp < began - 1500 || stamp <= lastTime
        || qAbs(now() - stamp) > 15000)
        return;
    if (accuracy > 40) {
        approximate = { { "lat", lat }, { "lon", lon } };
        return;
    }
    double seconds = (stamp - lastTime) / 1000.;
    bool segment = newSegment || seconds > 30;
    double step = 0;
    if (!segment) {
        double a = qPow(qSin(qDegreesToRadians(lat - latitude) / 2), 2)
            + qCos(qDegreesToRadians(lat)) * qCos(qDegreesToRadians(latitude))
                * qPow(qSin(qDegreesToRadians(lon - longitude) / 2), 2);
        step = 12742000 * qAsin(qSqrt(qMin(1., a)));
        if (step > seconds * (type == "Ride" ? 35 : 12) + 3)
            return;
    }
    precision = accuracy;
    lastSignal = now();
    if (!segment && step < qMax(3., accuracy * .6))
        return;
    if (!db.transaction()) {
        pause();
        report(db.lastError().text());
        return;
    }
    const double previous = meters;
    meters += step;
    if (!checkpoint()
        || !query("INSERT INTO fixes VALUES(?,?,?,?,?,?,?)",
            { current, stamp, lat, lon, int(segment), duration, meters })
            .isActive()
        || !db.commit()) {
        db.rollback();
        meters = previous;
        pause();
        report("GPS storage failed • paused");
        return;
    }
    latitude = lat;
    longitude = lon;
    lastTime = stamp;
    newSegment = false;
    emit pointAdded();

    // Compare committed distances so recovery and changes to sound settings never replay old milestones.
    if (intervalKm > 0) {
        const int km = int(meters / 1000);
        if (km / intervalKm > int(previous / 1000) / intervalKm) {
            const int milestone = km - km % intervalKm;
            play(milestone % 10 == 0 ? "km10" : milestone % 5 == 0 ? "km5" : "km");
        }
    }
    report("");
    emit changed();
}

QVariantList Tracker::points(int id)
{
    auto q = query("SELECT lat,lon,segment,ms,meters FROM fixes WHERE workout=? ORDER BY stamp", { id });
    QVariantList result;
    while (q.next())
        result.append(QVariantMap { { "lat", q.value(0) }, { "lon", q.value(1) }, { "segment", q.value(2) },
            { "ms", q.value(3) }, { "meters", q.value(4) } });
    return result;
}

QString Tracker::exportGpx(int id)
{
    auto q = query("SELECT stamp,lat,lon,segment FROM fixes WHERE workout=? ORDER BY stamp", { id });
    if (!q.next())
        return "No GPS points to export";
    auto folder = QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation) + "/Routes";
    QDir().mkpath(folder);
    QSaveFile file(folder + "/route-" + QString::number(id) + "-" + QString::number(now()) + ".gpx");
    if (!file.open(QIODevice::WriteOnly))
        return file.errorString();
    QXmlStreamWriter xml(&file);
    xml.writeStartDocument();
    xml.writeStartElement("gpx");
    xml.writeDefaultNamespace("http://www.topografix.com/GPX/1/1");
    xml.writeAttribute("version", "1.1");
    xml.writeAttribute("creator", "Routes");
    xml.writeStartElement("trk");
    bool first = true;
    do {
        if (first || q.value(3).toBool()) {
            if (!first)
                xml.writeEndElement();
            xml.writeStartElement("trkseg");
            first = false;
        }
        xml.writeStartElement("trkpt");
        xml.writeAttribute("lat", QString::number(q.value(1).toDouble(), 'f', 7));
        xml.writeAttribute("lon", QString::number(q.value(2).toDouble(), 'f', 7));
        xml.writeTextElement(
            "time", QDateTime::fromMSecsSinceEpoch(q.value(0).toLongLong()).toUTC().toString(Qt::ISODate));
        xml.writeEndElement();
    } while (q.next());
    xml.writeEndDocument();
    return file.commit() ? file.fileName() : file.errorString();
}

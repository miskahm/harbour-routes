#include "exchange.h"
#include "tracker.h"
#include <QCoreApplication>
#include <QTemporaryDir>
#include <QEventLoop>
#include <QThread>
#include <QXmlStreamReader>
#include <cassert>

int main(int argc, char** argv)
{
    QTemporaryDir tmp;
    assert(tmp.isValid());
    qputenv("HOME", tmp.path().toUtf8());
    qputenv("XDG_CONFIG_HOME", tmp.path().toUtf8());
    QCoreApplication app(argc, argv);
    QString db = tmp.filePath("test.db");
    int id;
    {
        Tracker t(db);
        QStringList sounds;
        QList<int> counts;
        QObject::connect(&t, &Tracker::cue, [&](QString sound) { sounds << sound; });
        QObject::connect(&t, &Tracker::countdownChanged, [&] { counts << t.countdown(); });
        t.setSounds(false);
        t.start("Run");
        t.start("Walk");
        assert(t.countdown() == 3 && !t.running() && t.live()["id"].toInt() == 0);
        t.cancelStart();
        assert(!t.countdown() && !t.running() && sounds.isEmpty() && t.history().isEmpty());
        t.setSounds(true);
        counts.clear();
        QEventLoop loop;
        QObject::connect(&t, &Tracker::stateChanged, &loop, &QEventLoop::quit);
        QTimer::singleShot(5000, &loop, &QEventLoop::quit);
        QElapsedTimer elapsed;
        elapsed.start();
        t.start("Run");
        loop.exec();
        assert(t.running() && elapsed.elapsed() >= 2990 && t.live()["ms"].toInt() < 250);
        assert((counts == QList<int>{3, 2, 1, 0}));
        assert((sounds == QStringList{"tick", "tick", "tick", "go"}));
        id = t.live()["id"].toInt();
        qint64 time = QDateTime::currentMSecsSinceEpoch();
        t.fix(60, 25, 90, time);
        assert(t.region().contains("lat"));
        t.fix(60, 25, 5, time - 60000);
        assert(t.points(id).isEmpty());
        t.fix(60, 25, 5, time);
        t.fix(60, 25.00001, 5, time + 1000);
        t.fix(60, 26, 5, time + 2000);
        t.fix(60, 25.0002, 5, time + 3000);
        assert(t.points(id).size() == 2);
        double distance = t.live()["meters"].toDouble();
        assert(distance > 11 && distance < 11.2);
        t.pause();
        auto ms = t.live()["ms"];
        QThread::msleep(10);
        t.fix(61, 25, 5, time + 4000);
        assert(t.live()["ms"] == ms);
        t.resume();
        assert(t.running() && t.countdown() == 0);
        assert((sounds.mid(4) == QStringList{"pause", "go"}));
        t.setSounds(false);
        t.fix(61, 26, 5, time + 5000);
        assert(t.live()["meters"].toDouble() == distance);
        assert(t.points(id).size() == 3);
    }
    Tracker t(db);
    assert(!t.running() && t.live()["id"] == id && t.history().isEmpty());
    assert(!t.sounds());
    t.setSounds(true);
    QString lastCue;
    QObject::connect(&t, &Tracker::cue, [&](QString sound) { lastCue = sound; });
    assert(t.finish(true));
    assert(lastCue == "save");
    assert(t.history().size() == 1);
    QString path = t.exportGpx(id);
    assert(path.startsWith(tmp.path()));
    QFile file(path);
    assert(file.open(QIODevice::ReadOnly));
    QXmlStreamReader xml(&file);
    int pts = 0, segs = 0;
    while (!xml.atEnd()) {
        xml.readNext();
        if (!xml.isStartElement())
            continue;
        pts += xml.name() == "trkpt";
        segs += xml.name() == "trkseg";
    }
    assert(!xml.hasError() && pts == 3 && segs == 2);
    Exchange ring(true, tmp.path()), routes(false, tmp.path());
    for (int i = 0; i < 2; ++i) {
        routes.publishWorkouts(t.history());
        assert(ring.read()["rows"].toList().size() == 1);
        assert(ring.read()["rows"].toList()[0].toMap().size() == 5);
    }
    QString sample
        = R"({"activity_daily":{"2026-12-24":{"steps":500,"active_kcal":33}},"nights":[{"wake_ymd":"2026-12-24","sleep_score":{"score":83}}]})";
    ring.publishRing(sample, true);
    assert(routes.read()["rows"].isNull());
    ring.publishRing(sample, false);
    auto day = routes.read()["rows"].toList().first().toMap();
    assert(day["sleep"] == 83 && day["steps"] == 500 && day.size() == 4);
    ring.withdraw();
    assert(routes.read()["rows"].isNull());
    t.start("Walk");
    assert(t.finish(false) && t.history().size() == 1);
    assert(t.remove(id) && t.history().isEmpty() && t.points(id).isEmpty());
    routes.publishWorkouts(t.history());
    assert(ring.read()["rows"].toList().isEmpty());
}

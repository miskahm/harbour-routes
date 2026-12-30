#pragma once
#include <QElapsedTimer>
#include <QObject>
#include <QSqlDatabase>
#include <QSqlQuery>
#include <QTimer>
#include <QVariant>

class Tracker : public QObject {
    Q_OBJECT
    Q_PROPERTY(int countdown READ countdown NOTIFY countdownChanged)
    Q_PROPERTY(bool sounds READ sounds WRITE setSounds NOTIFY soundsChanged)
    Q_PROPERTY(int milestoneKm READ milestoneKm WRITE setMilestoneKm NOTIFY milestoneKmChanged)
    Q_PROPERTY(bool running READ running NOTIFY stateChanged)
    Q_PROPERTY(QVariantMap region READ region NOTIFY changed)
    Q_PROPERTY(QVariantMap live READ live NOTIFY changed)
    Q_PROPERTY(QVariantList history READ history NOTIFY historyChanged)
    Q_PROPERTY(QString message READ message NOTIFY messageChanged)
public:
    explicit Tracker(QString path);
    ~Tracker();
    int countdown() const { return remaining; }
    bool sounds() const { return audible; }
    void setSounds(bool enabled);
    int milestoneKm() const { return intervalKm; }
    void setMilestoneKm(int km);
    Q_INVOKABLE void cancelStart();
    bool running() const { return active; }
    QVariantMap region() const { return approximate; }
    QVariantMap live() const;
    QVariantList history() const { return records; }
    QString message() const { return status; }
    Q_INVOKABLE void refresh();
    Q_INVOKABLE void start(QString sport);
    Q_INVOKABLE void pause();
    Q_INVOKABLE void resume();
    Q_INVOKABLE bool finish(bool save);
    Q_INVOKABLE bool remove(int id);
    Q_INVOKABLE QVariantList points(int id);
    Q_INVOKABLE QString exportGpx(int id);
    void fix(double lat, double lon, double accuracy, qint64 timestamp);
    void report(QString text);
signals:
    void countdownChanged();
    void soundsChanged();
    void milestoneKmChanged();
    void cue(QString sound);
    void stateChanged();
    void changed();
    void historyChanged();
    void pointAdded();
    void messageChanged();

private:
    bool erase(int id);
    void begin(QString sport);
    void play(const QString& name);
    QSqlQuery query(QString sql, QVariantList args = { });
    bool checkpoint();
    qint64 elapsed() const;
    QSqlDatabase db;
    QElapsedTimer clock;
    QTimer tick, startTimer;
    int remaining = 0;
    bool audible = true;
    int intervalKm = 1;
    bool active = false, newSegment = true, ready = false;
    int current = 0;
    qint64 duration = 0, lastTime = 0, lastSignal = 0, began = 0;
    double meters = 0, latitude = 0, longitude = 0, precision = 0;
    QString type, status;
    QVariantList records;
    QVariantMap approximate;
};

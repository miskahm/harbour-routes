#pragma once
#include <QCryptographicHash>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QSaveFile>
#include <QTimer>
#include <QVariant>

class Maps : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList regions READ regions NOTIFY mapsChanged)
    Q_PROPERTY(QString active READ active NOTIFY changed)
    Q_PROPERTY(QString message READ message NOTIFY changed)
    Q_PROPERTY(double progress READ progress NOTIFY changed)

public:
    Maps(QString directory, QString catalogue, quint16 port = 38764);
    QVariantList regions() const;
    QString active() const { return current; }
    QString message() const { return status; }
    double progress() const { return current.isEmpty() ? 0 : double(received) / expected; }
    Q_INVOKABLE void download(QString id);
    Q_INVOKABLE void cancel();
    Q_INVOKABLE void remove(QString id);
signals:
    void mapsChanged();
    void changed();

private:
    void consume();
    void finish();
    void stop(QString message);
    QString path(QString id) const { return dir + "/" + id + ".atlas"; }
    QString dir, current, status;
    quint16 serverPort;
    QMap<QString, QVariantMap> catalogue;
    QNetworkAccessManager network;
    QNetworkReply* reply = nullptr;
    QTimer timeout;
    QScopedPointer<QSaveFile> output;
    QCryptographicHash hash { QCryptographicHash::Sha256 };
    qint64 expected = 0, received = 0;
};

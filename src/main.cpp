#include "mapview.h"
#include "exchange.h"
#include "tracker.h"
#include <QGeoPositionInfoSource>
#include <QGuiApplication>
#include <QQmlContext>
#include <QQuickView>
#include <QSettings>
#include <backgroundactivity.h>
#include <sailfishapp.h>
#include <sys/stat.h>

int main(int argc, char** argv)
{
    umask(0077);
    QScopedPointer<QGuiApplication> app(SailfishApp::application(argc, argv));
    app->setApplicationName("harbour-routes");
    app->setOrganizationName("harbour-routes");
    auto dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dir);
    Tracker tracker(dir + "/routes.db");
    Exchange exchange(false);
    BackgroundActivity keep;
    auto gps = QGeoPositionInfoSource::createDefaultSource(&tracker);
    if (gps) {
        gps->setUpdateInterval(qMax(1000, gps->minimumUpdateInterval()));
        gps->setPreferredPositioningMethods(QGeoPositionInfoSource::AllPositioningMethods);
        QObject::connect(
            gps, &QGeoPositionInfoSource::positionUpdated, &tracker, [&](const QGeoPositionInfo& info) {
                if (!info.isValid())
                    return;
                auto p = info.coordinate();
                tracker.fix(p.latitude(), p.longitude(), info.attribute(QGeoPositionInfo::HorizontalAccuracy),
                    info.timestamp().toMSecsSinceEpoch());
            });
        QObject::connect(gps,
            static_cast<void (QGeoPositionInfoSource::*)(QGeoPositionInfoSource::Error)>(
                &QGeoPositionInfoSource::error),
            &tracker, [&](QGeoPositionInfoSource::Error) {
                if (tracker.running())
                    tracker.report("Check Location access and GPS settings");
            });
    }
    QObject::connect(&tracker, &Tracker::stateChanged, &tracker, [&] {
        if (tracker.running()) {
            keep.run();
            QSettings location("/var/lib/location/location.conf", QSettings::IniFormat);
            if (!location.value("location/enabled", true).toBool()
                || !location.value("location/gps/enabled", true).toBool())
                tracker.report("Location or GPS is off. Enable positioning in Settings to record a route.");
            if (gps)
                gps->startUpdates();
            else
                tracker.report("GPS source unavailable");
        } else {
            if (gps)
                gps->stopUpdates();
            keep.stop();
        }
    });
    QObject::connect(app.data(), &QCoreApplication::aboutToQuit, &tracker, &Tracker::pause);
    qmlRegisterType<MapView>("Routes", 1, 0, "OfflineMap");
    QScopedPointer<QQuickView> view(SailfishApp::createView());
    view->rootContext()->setContextProperty("tracker", &tracker);
    view->rootContext()->setContextProperty("exchange", &exchange);
    view->setTitle("Routes");
    view->setSource(SailfishApp::pathTo("qml/harbour-routes.qml"));
    if (view->status() == QQuickView::Error)
        return 1;
    view->show();
    return app->exec();
}

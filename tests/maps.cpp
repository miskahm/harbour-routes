#include "maps.h"
#include <QCoreApplication>
#include <QEventLoop>
#include <QTcpServer>
#include <QTcpSocket>
#include <QTemporaryDir>
#include <cassert>

int main(int argc, char** argv)
{
    QCoreApplication app(argc, argv);
    QTemporaryDir tmp;
    QTcpServer server;
    assert(tmp.isValid() && server.listen(QHostAddress::LocalHost));
    QByteArray data(600000, 'm');
    auto digest = QCryptographicHash::hash(data, QCryptographicHash::Sha256).toHex();
    QFile manifest(tmp.filePath("maps.json"));
    assert(manifest.open(QIODevice::WriteOnly));
    manifest.write("[{\"name\":\"Test\",\"id\":\"test\",\"bytes\":600000,\"sha256\":\"" + digest
        + "\"},"
          "{\"name\":\"Other\",\"id\":\"../other\",\"bytes\":600000,\"sha256\":\""
        + digest + "\"}]");
    manifest.close();
    Maps maps(tmp.path(), manifest.fileName(), server.serverPort());
    assert(maps.regions().size() == 1);
    maps.download("../other");
    assert(maps.active().isEmpty());
    auto path = tmp.filePath("test.atlas");
    int changes = 0;
    QObject::connect(&maps, &Maps::mapsChanged, [&] { changes++; });
    QByteArray response;
    bool stall = false;
    QObject::connect(&server, &QTcpServer::newConnection, [&] {
        auto socket = server.nextPendingConnection();
        QObject::connect(socket, &QTcpSocket::readyRead, socket, [&, socket] {
            if (!socket->canReadLine())
                return;
            assert(socket->readLine().startsWith("GET /test.atlas HTTP/"));
            socket->readAll();
            socket->write(response);
            if (!stall)
                socket->disconnectFromHost();
        });
    });
    auto transfer = [&](QByteArray body, bool cancel = false, int status = 200) {
        stall = cancel;
        response = "HTTP/1.1 " + QByteArray::number(status) + " Test\r\nConnection: close\r\n"
            + (status == 302 ? "Location: /wrong\r\n" : "")
            + "Content-Length: " + QByteArray::number(cancel ? data.size() : body.size()) + "\r\n\r\n" + body;
        QEventLoop loop;
        QObject::connect(&maps, &Maps::changed, &loop, [&] {
            if (maps.active().isEmpty())
                loop.quit();
            else if (cancel && maps.progress() > 0)
                maps.cancel();
        });
        QTimer::singleShot(5000, &loop, &QEventLoop::quit);
        maps.download("test");
        assert(maps.active() == "test");
        maps.download("test");
        maps.remove("test");
        loop.exec();
        assert(maps.active().isEmpty());
    };
    transfer(data);
    assert(changes == 1 && maps.regions().first().toMap()["installed"].toBool());
    transfer(data.left(50000), true);
    assert(maps.message().contains("cancelled"));
    transfer(data.left(100));
    transfer(QByteArray(data.size(), 'x'));
    transfer(data + "!");
    transfer(data, false, 302);
    transfer("missing", false, 404);
    QFile saved(path);
    assert(changes == 1 && saved.open(QIODevice::ReadOnly) && saved.readAll() == data);
    saved.close();
    maps.remove("test");
    assert(changes == 2 && !saved.exists());
    server.close();
    transfer(data);
    assert(!saved.exists() && changes == 2);
}

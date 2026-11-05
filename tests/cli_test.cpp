#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QProcess>
#include <QTest>

class CliTest : public QObject
{
    Q_OBJECT
private slots:
    void routesToRunningInstance() {
        const QString binary=qEnvironmentVariable("SHOTTER_BINARY");
        QVERIFY(!binary.isEmpty());
        QProcess server;
        server.setProcessChannelMode(QProcess::MergedChannels);
        server.start(binary,{"--reopen"});
        QVERIFY(server.waitForStarted());
        auto *bus=QDBusConnection::sessionBus().interface();
        QTRY_VERIFY_WITH_TIMEOUT(bus->isServiceRegistered("cc.shotter.Shotter").value(),10000);
        auto command=[&](const QStringList &args, int expected=0) {
            QProcess process;
            process.start(binary,args);
            QVERIFY(process.waitForFinished(10000));
            QCOMPARE(process.exitCode(),expected);
            QCOMPARE(server.state(),QProcess::Running);
        };
        command({"--tool-arrow"});
        command({"--close"});
        command({"--reopen"});
        command({"--action","tool-select"});
        command({"--action","does-not-exist"},2);
        command({"--capture-area","--capture-screen"},2);
        QProcess quit;
        quit.start(binary,{"--quit"});
        QVERIFY(quit.waitForFinished(10000));
        QCOMPARE(quit.exitCode(),0);
        QVERIFY(server.waitForFinished(10000));
        QCOMPARE(server.exitCode(),0);
        const QByteArray log=server.readAll();
        QVERIFY2(!log.contains("QML error") && !log.contains("ReferenceError") && !log.contains("TypeError"),log.constData());
    }
};
QTEST_GUILESS_MAIN(CliTest)
#include "cli_test.moc"

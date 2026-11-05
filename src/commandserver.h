#pragma once

#include <QObject>
#include <QStringList>

class AppController;

// One action vocabulary for command-line flags and same-session IPC.
class CommandServer final : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "cc.shotter.Commands")
public:
    explicit CommandServer(AppController *controller);
    static QStringList actions();
public slots:
    bool execute(const QString &action, const QString &argument);
private:
    AppController *m_controller;
};

#include "appcontroller.h"
#include "commandserver.h"
#include "editorplacement.h"

#include <LayerShellQt/Window>

#include <QAction>
#include <QApplication>
#include <QCommandLineParser>
#include <QDebug>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusInterface>
#include <QDBusReply>
#include <QFileInfo>
#include <QCursor>
#include <QIcon>
#include <QMenu>
#include <QQmlApplicationEngine>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlError>
#include <QPainter>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QScreen>
#include <QSystemTrayIcon>
#include <QTimer>
#include <algorithm>
#include <cstdio>

static QIcon makeIcon()
{
    QPixmap pixmap(64, 64);
    pixmap.fill(Qt::transparent);
    QPainter painter(&pixmap);
    painter.setRenderHint(QPainter::Antialiasing);
    painter.setBrush(QColor(QStringLiteral("#23465e")));
    painter.setPen(Qt::NoPen);
    painter.drawRoundedRect(QRectF(5, 5, 54, 54), 15, 15);
    QFont font = painter.font();
    font.setBold(true);
    font.setPixelSize(38);
    painter.setFont(font);
    painter.setPen(Qt::white);
    painter.drawText(pixmap.rect(), Qt::AlignCenter, QStringLiteral("S"));
    return QIcon(pixmap);
}

int main(int argc, char *argv[])
{
    // No client-side titlebars; the editor itself is a layer-shell surface.
    qputenv("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1");
    QCoreApplication::setAttribute(Qt::AA_ShareOpenGLContexts);
    QApplication app(argc, argv);
    QQuickStyle::setStyle(QStringLiteral("Basic"));
    QFont applicationFont = app.font();
    applicationFont.setFamilies({QStringLiteral("Inter"), QStringLiteral("Noto Sans"), QStringLiteral("sans-serif")});
    applicationFont.setPointSizeF(10.5);
    app.setFont(applicationFont);
    QCoreApplication::setOrganizationName(QStringLiteral("Shotter"));
    QCoreApplication::setApplicationName(QStringLiteral("Shotter"));
    QCoreApplication::setApplicationVersion(QStringLiteral("0.1.0"));
    QCommandLineParser parser;
    parser.setApplicationDescription(QObject::tr("Fast, precise screenshots for Wayland"));
    parser.addHelpOption();
    parser.addVersionOption();
    for (const QString &action : CommandServer::actions())
        parser.addOption(QCommandLineOption(action, QStringLiteral("Run %1 in the existing Shotter instance.").arg(action)));
    parser.addOption(QCommandLineOption("action", "Run a named action (see --list-actions).", "name"));
    parser.addOption(QCommandLineOption("list-actions", "List every compositor-bindable command."));
    parser.addPositionalArgument(QStringLiteral("file-or-url"), QObject::tr("Image file or shotter:// command to open."), QStringLiteral("[file-or-url]"));
    parser.process(app);
    if (parser.isSet("list-actions")) {
        std::printf("%s\n", qPrintable(CommandServer::actions().join('\n')));
        return 0;
    }
    QStringList requested;
    for (const QString &action : CommandServer::actions())
        if (parser.isSet(action)) requested << action;
    if (parser.isSet("action")) requested << parser.value("action");
    QString argument;
    if (parser.positionalArguments().size() > 1 || requested.size() > 1) parser.showHelp(2);
    if (!parser.positionalArguments().isEmpty()) {
        argument = parser.positionalArguments().first();
        const QMap<QString, QString> urls {{"shotter://grab/fullscreen", "capture-screen"},
            {"shotter://grab/area", "capture-area"}, {"shotter://grab/window", "capture-window"},
            {"shotter://grab/repeat", "repeat-area"}, {"shotter://ocr", "ocr"}};
        if (urls.contains(argument) && requested.isEmpty()) { requested << urls.value(argument); argument.clear(); }
        else {
            if (!requested.isEmpty() && requested.first() != "open") parser.showHelp(2);
            if (requested.isEmpty()) requested << "open";
            if (!argument.startsWith("file:")) argument = QFileInfo(argument).absoluteFilePath();
        }
    }
    if (!requested.isEmpty() && !CommandServer::actions().contains(requested.first())) {
        qCritical() << "Unknown action:" << requested.first();
        return 2;
    }
    QApplication::setQuitOnLastWindowClosed(false);
    QApplication::setWindowIcon(makeIcon());

    AppController controller;
    CommandServer commands(&controller);
    auto bus = QDBusConnection::sessionBus();
    if (!bus.isConnected()) { qCritical() << "A session D-Bus is required for command routing."; return 1; }
    if (!bus.registerService("cc.shotter.Shotter")) {
        QDBusInterface remote("cc.shotter.Shotter", "/Commands", "cc.shotter.Commands", bus);
        if (requested.isEmpty()) return remote.isValid() ? 0 : 1;
        const QDBusReply<bool> reply = remote.call("execute", requested.first(), argument);
        if (!reply.isValid() || !reply.value()) { qCritical() << "Command failed:" << reply.error().message(); return 1; }
        return 0;
    }
    if (!bus.registerObject("/Commands", &commands, QDBusConnection::ExportAllSlots)) return 1;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("controller"), &controller);
    QObject::connect(&engine, &QQmlApplicationEngine::warnings, &app, [](const QList<QQmlError> &warnings) {
        for (const QQmlError &warning : warnings)
            qCritical().noquote() << warning.toString();
    });
    const QUrl mainUrl(QStringLiteral("qrc:/qt/qml/Shotter/qml/Main.qml"));
    QQmlComponent mainComponent(&engine);
    mainComponent.loadUrl(mainUrl);
    if (mainComponent.isError()) {
        for (const QQmlError &error : mainComponent.errors()) {
            const QByteArray message = error.toString().toUtf8();
            std::fprintf(stderr, "shotter: QML error: %s\n", message.constData());
        }
        std::fflush(stderr);
    }
    QObject *rootObject = mainComponent.create(engine.rootContext());
    if (!rootObject) {
        for (const QQmlError &error : mainComponent.errors()) {
            const QByteArray message = error.toString().toUtf8();
            std::fprintf(stderr, "shotter: QML create error: %s\n", message.constData());
        }
        std::fflush(stderr);
        qCritical() << "Shotter UI did not instantiate from" << mainUrl;
        return 1;
    }
    rootObject->setParent(&engine);
    if (auto *editorWindow = qobject_cast<QQuickWindow *>(rootObject);
        editorWindow && QGuiApplication::platformName().contains(QStringLiteral("wayland"))) {
        QScreen *screen = QGuiApplication::screenAt(QCursor::pos());
        if (!screen)
            screen = QGuiApplication::primaryScreen();
        auto *layer = LayerShellQt::Window::get(editorWindow);
        layer->setScope(QStringLiteral("shotter-editor"));
        layer->setLayer(LayerShellQt::Window::LayerTop);
        layer->setAnchors({}); // No anchors: centered, never tiled.
        layer->setExclusiveZone(-1); // Do not reserve any desktop space.
        layer->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityOnDemand);
        layer->setActivateOnShow(true);
        layer->setCloseOnDismissed(false);
        layer->setWantsToBeOnActiveScreen(true);
        const auto resizeForScreen = [editorWindow, layer](QScreen *target) {
            const QSize size = editorSizeForOutput(target ? target->geometry().size() : QSize(1920,1080));
            editorWindow->resize(size);
            layer->setDesiredSize(size);
        };
        resizeForScreen(screen);
        // The compositor resolves the active output on mapping. Recompute the size
        // if it differs from Qt's initial screen or changes after hotplug/scaling.
        QObject::connect(editorWindow, &QWindow::screenChanged, editorWindow, resizeForScreen);
        const auto watchScreen = [editorWindow, resizeForScreen](QScreen *candidate) {
            QObject::connect(candidate, &QScreen::geometryChanged, editorWindow,
                             [editorWindow, candidate, resizeForScreen] {
                if (editorWindow->screen() == candidate) resizeForScreen(candidate);
            });
        };
        for (QScreen *candidate : QGuiApplication::screens()) watchScreen(candidate);
        QObject::connect(&app, &QGuiApplication::screenAdded, editorWindow, watchScreen);
        QObject::connect(&controller, &AppController::editorScreenRequested, editorWindow,
                         [editorWindow, layer, resizeForScreen](const QString &screenName) {
            if (screenName.isEmpty()) {
                layer->setWantsToBeOnActiveScreen(true);
                resizeForScreen(editorWindow->screen());
                return;
            }
            QScreen *target = nullptr;
            for (QScreen *candidate : QGuiApplication::screens()) {
                if (candidate->name() == screenName) {
                    target = candidate;
                    break;
                }
            }
            if (!target)
                return;
            layer->setScreen(target);
            resizeForScreen(target);
        });
    }

    if (auto *thumbnailWindow = rootObject->findChild<QQuickWindow *>(QStringLiteral("shotterThumbnail"));
        thumbnailWindow && QGuiApplication::platformName().contains(QStringLiteral("wayland"))) {
        QScreen *screen = QGuiApplication::screenAt(QCursor::pos());
        if (!screen)
            screen = QGuiApplication::primaryScreen();
        auto *layer = LayerShellQt::Window::get(thumbnailWindow);
        layer->setScreen(screen);
        layer->setScope(QStringLiteral("shotter-thumbnail"));
        layer->setLayer(LayerShellQt::Window::LayerOverlay);
        LayerShellQt::Window::Anchors anchors;
        anchors.setFlag(LayerShellQt::Window::AnchorBottom);
        anchors.setFlag(LayerShellQt::Window::AnchorRight);
        layer->setAnchors(anchors);
        layer->setMargins(QMargins(0, 0, 28, 28));
        layer->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityOnDemand);
        layer->setExclusiveZone(-1);
        layer->setDesiredSize(QSize(258, 210));
        layer->setCloseOnDismissed(false);
        QObject::connect(&controller, &AppController::editorScreenRequested, thumbnailWindow,
                         [layer](const QString &screenName) {
            for (QScreen *candidate : QGuiApplication::screens()) {
                if (candidate->name() == screenName) {
                    layer->setScreen(candidate);
                    break;
                }
            }
        });
    }

    QSystemTrayIcon tray(makeIcon());
    tray.setToolTip(QStringLiteral("Shotter"));
    QMenu menu;
    auto addAction = [&menu](const QString &label, const QObject *receiver, auto slot) {
        QAction *action = menu.addAction(label);
        QObject::connect(action, &QAction::triggered, receiver, slot);
        return action;
    };
    addAction(QObject::tr("Reopen Shotter"), &controller, &AppController::reopenEditor);
    menu.addSeparator();
    addAction(QObject::tr("Capture Screen"), &controller, &AppController::captureScreen);
    addAction(QObject::tr("Capture Area"), &controller, &AppController::captureArea);
    addAction(QObject::tr("Scrolling Capture"), &controller, &AppController::startScrollingCapture);
    addAction(QObject::tr("Recognize Text"), &commands, [&commands] { commands.execute("ocr", {}); });
    addAction(QObject::tr("Recognize QR Code"), &commands, [&commands] { commands.execute("qr", {}); });
    QMenu *more = menu.addMenu(QObject::tr("More"));
    QAction *repeat = more->addAction(QObject::tr("Repeat Area Capture"));
    QObject::connect(repeat, &QAction::triggered, &controller, &AppController::repeatArea);
    QAction *window = more->addAction(QObject::tr("Capture Any Window"));
    QObject::connect(window, &QAction::triggered, &controller, &AppController::captureWindow);
    QAction *delay = more->addAction(QObject::tr("Delayed Screenshot (3s)"));
    QObject::connect(delay, &QAction::triggered, &controller, [&controller] { controller.captureDelayed(3); });
    more->addSeparator();
    QAction *open = more->addAction(QObject::tr("Open File"));
    QObject::connect(open, &QAction::triggered, &controller, &AppController::openFile);
    QAction *clipboard = more->addAction(QObject::tr("Load From Clipboard"));
    QObject::connect(clipboard, &QAction::triggered, &controller, &AppController::loadClipboard);
    menu.addSeparator();
    addAction(QObject::tr("Settings"), &controller, [&controller] { controller.setSettingsVisible(true); });
    addAction(QObject::tr("Quit"), &app, &QApplication::quit);
    tray.setContextMenu(&menu);
    QObject::connect(&tray, &QSystemTrayIcon::activated, &controller, [&controller](QSystemTrayIcon::ActivationReason reason) {
        if (reason == QSystemTrayIcon::Trigger)
            controller.captureArea();
    });
    controller.setTrayIcon(&tray);
    tray.show();

    // Shottr is a tray utility: an ordinary launch stays out of the way until
    // the tray menu, a capture command, or an image explicitly opens the editor.
    controller.setEditorVisible(false);
    if (!requested.isEmpty()) commands.execute(requested.first(), argument);
    return app.exec();
}

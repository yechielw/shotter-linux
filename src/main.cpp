#include "appcontroller.h"

#include <QAction>
#include <QApplication>
#include <QCommandLineParser>
#include <QDebug>
#include <QIcon>
#include <QMenu>
#include <QQmlApplicationEngine>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlError>
#include <QPainter>
#include <QSystemTrayIcon>
#include <QTimer>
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
    QCoreApplication::setAttribute(Qt::AA_ShareOpenGLContexts);
    QApplication app(argc, argv);
    QCoreApplication::setOrganizationName(QStringLiteral("Shotter"));
    QCoreApplication::setApplicationName(QStringLiteral("Shotter"));
    QCoreApplication::setApplicationVersion(QStringLiteral("0.1.0"));
    QCommandLineParser parser;
    parser.setApplicationDescription(QObject::tr("Fast, precise screenshots for Wayland"));
    parser.addHelpOption();
    parser.addVersionOption();
    const QCommandLineOption screenOption(QStringLiteral("capture-screen"), QObject::tr("Capture the complete desktop."));
    const QCommandLineOption areaOption(QStringLiteral("capture-area"), QObject::tr("Select an area using layer-shell overlays."));
    const QCommandLineOption windowOption(QStringLiteral("capture-window"), QObject::tr("Select and capture a window."));
    const QCommandLineOption repeatOption(QStringLiteral("repeat-area"), QObject::tr("Repeat the last area capture."));
    const QCommandLineOption ocrOption(QStringLiteral("ocr"), QObject::tr("Select an area and copy recognized text."));
    parser.addOptions({screenOption, areaOption, windowOption, repeatOption, ocrOption});
    parser.addPositionalArgument(QStringLiteral("file-or-url"), QObject::tr("Image file or shotter:// command to open."), QStringLiteral("[file-or-url]"));
    parser.process(app);
    QApplication::setQuitOnLastWindowClosed(false);
    QApplication::setWindowIcon(makeIcon());

    AppController controller;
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

    QSystemTrayIcon tray(makeIcon());
    tray.setToolTip(QStringLiteral("Shotter"));
    QMenu menu;
    auto addAction = [&menu](const QString &label, const QObject *receiver, auto slot) {
        QAction *action = menu.addAction(label);
        QObject::connect(action, &QAction::triggered, receiver, slot);
        return action;
    };
    addAction(QObject::tr("Reopen Shotter"), &controller, [&controller] { controller.setEditorVisible(true); emit controller.focusEditorRequested(); });
    menu.addSeparator();
    addAction(QObject::tr("Capture Screen"), &controller, &AppController::captureScreen);
    addAction(QObject::tr("Capture Area"), &controller, &AppController::captureArea);
    addAction(QObject::tr("Scrolling Capture"), &controller, &AppController::startScrollingCapture);
    addAction(QObject::tr("Recognize Text / QR"), &controller, &AppController::recognizeText);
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

    const bool hasCommand = parser.isSet(screenOption) || parser.isSet(areaOption) || parser.isSet(windowOption)
        || parser.isSet(repeatOption) || parser.isSet(ocrOption) || !parser.positionalArguments().isEmpty();
    controller.setEditorVisible(!hasCommand);
    QTimer::singleShot(0, &controller, [&controller, &parser, screenOption, areaOption, windowOption, repeatOption, ocrOption] {
        if (parser.isSet(screenOption)) controller.captureScreen();
        else if (parser.isSet(areaOption)) controller.captureArea();
        else if (parser.isSet(windowOption)) controller.captureWindow();
        else if (parser.isSet(repeatOption)) controller.repeatArea();
        else if (parser.isSet(ocrOption)) {
            QObject::connect(&controller, &AppController::currentImageChanged, &controller, &AppController::recognizeText, Qt::SingleShotConnection);
            controller.captureArea();
        } else if (!parser.positionalArguments().isEmpty()) {
            const QString argument = parser.positionalArguments().constFirst();
            if (argument == QStringLiteral("shotter://grab/fullscreen")) controller.captureScreen();
            else if (argument == QStringLiteral("shotter://grab/area")) controller.captureArea();
            else if (argument == QStringLiteral("shotter://grab/repeat")) controller.repeatArea();
            else if (argument == QStringLiteral("shotter://grab/window")) controller.captureWindow();
            else if (argument == QStringLiteral("shotter://ocr")) {
                QObject::connect(&controller, &AppController::currentImageChanged, &controller, &AppController::recognizeText, Qt::SingleShotConnection);
                controller.captureArea();
            } else controller.openPath(argument);
        }
    });
    return app.exec();
}

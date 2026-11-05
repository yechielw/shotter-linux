#include "commandserver.h"
#include "appcontroller.h"
#include <QCoreApplication>
#include <QTimer>
#include <memory>

CommandServer::CommandServer(AppController *controller) : QObject(controller), m_controller(controller) {}

QStringList CommandServer::actions()
{
    return {"capture-screen", "capture-area", "capture-window", "repeat-area", "capture-delayed",
            "scrolling-capture", "scroll-add", "scroll-finish", "scroll-cancel", "ocr", "qr",
            "reopen", "close", "settings", "quit", "open", "clipboard",
            "copy", "copy-selection", "save", "save-as", "pin", "upload", "print", "add-capture",
            "toggle-snapping", "toggle-similar-snapping",
            "extract-text", "dismiss-ocr", "extract-qr", "undo", "redo", "delete", "duplicate", "select-all",
            "deselect", "selection-actions", "crop", "uncrop", "rasterize", "resize", "backdrop",
            "zoom-in", "zoom-out", "zoom-fit", "zoom-100", "zoom-selection",
            "selection-top-left", "selection-bottom-right", "copy-color", "copy-text-color",
            "copy-average-color", "nudge-left", "nudge-right", "nudge-up", "nudge-down",
            "selection-wider", "selection-narrower", "selection-taller", "selection-shorter",
            "selection-expand", "selection-shrink",
            "tool-select", "tool-arrow", "tool-text", "tool-ruler", "tool-rect", "tool-ellipse",
            "tool-freehand", "tool-highlight", "tool-pixelate", "tool-erase", "tool-spotlight",
            "tool-counter", "tool-magnifier", "tool-line", "tool-color"};
}

bool CommandServer::execute(const QString &action, const QString &argument)
{
    if (!actions().contains(action)) return false;
    // Return to the IPC caller before starting interactive/long-running work.
    QTimer::singleShot(0, this, [this, action, argument] {
        auto *c = m_controller;
        if (action == "capture-screen") c->captureScreen();
        else if (action == "capture-area") c->captureArea();
        else if (action == "capture-window") c->captureWindow();
        else if (action == "repeat-area") c->repeatArea();
        else if (action == "capture-delayed") c->captureDelayed(3);
        else if (action == "scrolling-capture") c->startScrollingCapture();
        else if (action == "scroll-add") c->scrollAddFrame();
        else if (action == "scroll-finish") c->finishScrollingCapture();
        else if (action == "scroll-cancel") c->cancelScrollingCapture();
        else if (action == "ocr" || action == "qr") {
            if (c->busy()) return;
            // documentLoaded fires only on successful capture, not on editor mutations.
            const auto connection = std::make_shared<QMetaObject::Connection>();
            *connection = connect(c, &AppController::documentLoaded, this, [c, action, connection] {
                disconnect(*connection);
                if (action == "ocr") c->recognizeText(); else c->recognizeQr();
            });
            // A cancelled capture must not leave recognition armed for a later image.
            connect(c, &AppController::captureFinished, this, [connection] { disconnect(*connection); }, Qt::SingleShotConnection);
            c->captureArea();
        }
        else if (action == "reopen") c->reopenEditor();
        else if (action == "close") c->setEditorVisible(false);
        else if (action == "settings") c->setSettingsVisible(true);
        else if (action == "quit") QCoreApplication::quit();
        else if (action == "open") { if (argument.isEmpty()) c->openFile(); else c->openPath(argument); }
        else if (action == "clipboard") c->loadClipboard();
        else {
            c->reopenEditor();
            emit c->editorActionRequested(action);
        }
    });
    return true;
}

#include "appcontroller.h"
#include <QClipboard>
#include <QGuiApplication>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QWindow>
#include <QFile>
#include <QTemporaryDir>
#include <QTest>
#include <QtQuickTest/quicktest.h>

class EditorTestSetup : public QObject
{
    Q_OBJECT
public:
    AppController controller;
    QTemporaryDir ocrBin;
    QByteArray realPath;
    Q_INVOKABLE void useRecognitionStubs(bool enabled) {
        if (enabled) {
            realPath = qgetenv("PATH");
            for (const auto &name : {"tesseract", "zbarimg"}) {
                const QString program = ocrBin.filePath(name);
                if (!QFile::exists(program)) QFile::link(qEnvironmentVariable("SHOTTER_OCR_STUB"), program);
            }
            qputenv("PATH", ocrBin.path().toUtf8());
            qputenv("SHOTTER_OCR_STUB_MODE", "dimensions");
        } else {
            qputenv("PATH", realPath);
            qunsetenv("SHOTTER_OCR_STUB_MODE");
        }
    }
    Q_INVOKABLE void recognizeFixture(QObject *popup = nullptr) {
        const QString program = ocrBin.filePath("tesseract");
        if (!QFile::exists(program)) QFile::link(qEnvironmentVariable("SHOTTER_OCR_STUB"), program);
        const auto path = qgetenv("PATH");
        qputenv("PATH", ocrBin.path().toUtf8());
        if (popup) QMetaObject::invokeMethod(popup, "open");
        else controller.recognizeText();
        qputenv("PATH", path);
    }
    Q_INVOKABLE void loadFixture() {
        QImage source(480,320,QImage::Format_ARGB32);
        source.fill(Qt::white);
        source.setPixelColor(479,319,Qt::blue);
        QGuiApplication::clipboard()->setImage(source);
        controller.loadClipboard();
        controller.setSetting("editor/keepOpenAfterExport",true);
    }
    Q_INVOKABLE QSize clipboardSize() const { return QGuiApplication::clipboard()->image().size(); }
    Q_INVOKABLE QString clipboardText() const { return QGuiApplication::clipboard()->text(); }
    Q_INVOKABLE QColor clipboardPixel(int x,int y) const { return QGuiApplication::clipboard()->image().pixelColor(x,y); }
    Q_INVOKABLE void clearClipboard() { QGuiApplication::clipboard()->clear(); }
    Q_INVOKABLE void pressKey(QObject *window, int key, int modifiers=0) {
        QTest::keyClick(qobject_cast<QWindow *>(window),static_cast<Qt::Key>(key),static_cast<Qt::KeyboardModifiers>(modifiers));
    }
    Q_INVOKABLE bool saveReview(QObject *window, const QString &path = "editor-review.png") {
        return qobject_cast<QQuickWindow *>(window)->grabWindow().save(path);
    }
public slots:
    void applicationAvailable() { QQuickStyle::setStyle("Basic"); }
    void qmlEngineAvailable(QQmlEngine *engine) {
        engine->rootContext()->setContextProperty("controller", &controller);
        engine->rootContext()->setContextProperty("fixture", this);
    }
};

QUICK_TEST_MAIN_WITH_SETUP(editor, EditorTestSetup)
#include "editor_setup.moc"

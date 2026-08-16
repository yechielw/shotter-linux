#include "appcontroller.h"

#include <LayerShellQt/Window>

#include <QClipboard>
#include <QCoreApplication>
#include <QDateTime>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
#include <QDBusObjectPath>
#include <QDesktopServices>
#include <QDir>
#include <QFileDialog>
#include <QGuiApplication>
#include <QImageReader>
#include <QImageWriter>
#include <QLinearGradient>
#include <QPainter>
#include <QPainterPath>
#include <QProcess>
#include <QQmlContext>
#include <QQuickItem>
#include <QQuickItemGrabResult>
#include <QQuickView>
#include <QQuickWindow>
#include <QRegularExpression>
#include <QScreen>
#include <QStandardPaths>
#include <QSystemTrayIcon>
#include <QTimer>
#include <QUuid>

#include <algorithm>

namespace {
constexpr auto kPortalService = "org.freedesktop.portal.Desktop";
constexpr auto kPortalPath = "/org/freedesktop/portal/desktop";
constexpr auto kScreenshotInterface = "org.freedesktop.portal.Screenshot";

QString fromLocalUri(const QString &uri)
{
    const QUrl url(uri);
    return url.isLocalFile() ? url.toLocalFile() : QString();
}
}

AppController::AppController(QObject *parent)
    : QObject(parent)
    , m_settings(QStringLiteral("Shotter"), QStringLiteral("Shotter"))
{
    m_cacheDir = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
    if (m_cacheDir.isEmpty() || !QDir().mkpath(m_cacheDir) || !QFileInfo(m_cacheDir).isWritable()) {
        m_cacheDir = QDir::tempPath() + QStringLiteral("/shotter-") + QString::number(QCoreApplication::applicationPid());
        QDir().mkpath(m_cacheDir);
    }
    m_captureBackend = QStandardPaths::findExecutable(QStringLiteral("grim")).isEmpty()
        ? QStringLiteral("XDG Desktop Portal")
        : QStringLiteral("Wayland screencopy + Layer Shell");
}

AppController::~AppController()
{
    cancelScrollingCapture();
    closeAreaOverlays();
    qDeleteAll(m_pins);
}

QUrl AppController::currentImage() const { return m_currentImage; }
QSize AppController::imageSize() const { return m_imageSize; }
QString AppController::status() const { return m_status; }
bool AppController::busy() const { return m_busy; }
bool AppController::settingsVisible() const { return m_settingsVisible; }
QString AppController::captureBackend() const { return m_captureBackend; }
QString AppController::defaultFolder() const
{
    return m_settings.value(QStringLiteral("save/folder"), QStandardPaths::writableLocation(QStandardPaths::PicturesLocation)).toString();
}
bool AppController::thumbnailAfterArea() const
{
    return m_settings.value(QStringLiteral("capture/thumbnailAfterArea"), false).toBool();
}
bool AppController::editorVisible() const { return m_editorVisible; }

void AppController::setSettingsVisible(bool visible)
{
    if (m_settingsVisible == visible)
        return;
    m_settingsVisible = visible;
    emit settingsVisibleChanged();
}

void AppController::setEditorVisible(bool visible)
{
    if (m_editorVisible == visible)
        return;
    m_editorVisible = visible;
    emit editorVisibleChanged();
}

void AppController::setTrayIcon(QSystemTrayIcon *tray) { m_tray = tray; }

QString AppController::newCapturePath(const QString &suffix) const
{
    return m_cacheDir + QStringLiteral("/capture-")
        + QDateTime::currentDateTimeUtc().toString(QStringLiteral("yyyyMMdd-hhmmss-zzz-"))
        + QUuid::createUuid().toString(QUuid::Id128).left(6) + QLatin1Char('.') + suffix;
}

bool AppController::runProcess(const QString &program, const QStringList &arguments, QByteArray *standardOutput, int timeout)
{
    QProcess process;
    process.start(program, arguments);
    if (!process.waitForStarted(3000)) {
        setStatus(tr("Could not start %1").arg(program));
        return false;
    }
    if (!process.waitForFinished(timeout)) {
        process.kill();
        setStatus(tr("%1 timed out").arg(program));
        return false;
    }
    if (standardOutput)
        *standardOutput = process.readAllStandardOutput();
    if (process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0) {
        const QString error = QString::fromUtf8(process.readAllStandardError()).trimmed();
        setStatus(error.isEmpty() ? tr("%1 failed").arg(program) : error);
        return false;
    }
    return true;
}

bool AppController::captureWithGrim(const QStringList &arguments, const QString &path)
{
    const QString grim = QStandardPaths::findExecutable(QStringLiteral("grim"));
    if (grim.isEmpty())
        return false;
    QStringList args = arguments;
    args << path;
    return runProcess(grim, args) && QFileInfo(path).size() > 0;
}

void AppController::captureScreen()
{
    setBusy(true);
    setEditorVisible(false);
    QTimer::singleShot(140, this, [this] {
        const QString path = newCapturePath();
        if (captureWithGrim({}, path)) {
            loadImage(path);
            setBusy(false);
            return;
        }
        captureWithPortal();
    });
}

void AppController::captureArea()
{
    setBusy(true);
    setEditorVisible(false);
    QTimer::singleShot(140, this, &AppController::startAreaOverlays);
}

void AppController::startAreaOverlays()
{
    m_screenCaptures.clear();
    const QString grim = QStandardPaths::findExecutable(QStringLiteral("grim"));
    if (grim.isEmpty()) {
        setStatus(tr("This compositor does not expose screencopy; opening the secure portal instead."));
        captureWithPortal();
        return;
    }

    for (QScreen *screen : QGuiApplication::screens()) {
        const QString path = newCapturePath();
        if (!captureWithGrim({QStringLiteral("-o"), screen->name()}, path))
            continue;
        m_screenCaptures.push_back({screen->name(), path, screen->geometry().size()});

        auto *view = new QQuickView;
        view->setColor(Qt::transparent);
        view->setResizeMode(QQuickView::SizeRootObjectToView);
        view->setScreen(screen);
        view->rootContext()->setContextProperty(QStringLiteral("controller"), this);
        view->rootContext()->setContextProperty(QStringLiteral("captureSource"), QUrl::fromLocalFile(path));
        view->rootContext()->setContextProperty(QStringLiteral("captureScreenName"), screen->name());
        view->setSource(QUrl(QStringLiteral("qrc:/qt/qml/Shotter/qml/CaptureOverlay.qml")));

        if (QGuiApplication::platformName().contains(QStringLiteral("wayland"))) {
            auto *layer = LayerShellQt::Window::get(view);
            layer->setScreen(screen);
            layer->setScope(QStringLiteral("shotter-area-capture"));
            layer->setLayer(LayerShellQt::Window::LayerOverlay);
            LayerShellQt::Window::Anchors anchors;
            anchors.setFlag(LayerShellQt::Window::AnchorTop);
            anchors.setFlag(LayerShellQt::Window::AnchorBottom);
            anchors.setFlag(LayerShellQt::Window::AnchorLeft);
            anchors.setFlag(LayerShellQt::Window::AnchorRight);
            layer->setAnchors(anchors);
            layer->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityExclusive);
            layer->setExclusiveZone(-1);
            layer->setDesiredSize(screen->geometry().size());
        } else {
            view->setFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint);
            view->setGeometry(screen->geometry());
        }
        m_overlays.push_back(view);
        view->show();
    }

    if (m_overlays.isEmpty()) {
        setBusy(false);
        captureWithPortal();
    } else {
        setBusy(false);
        setStatus(tr("Drag to select • Shift makes a square • Esc cancels"));
    }
}

void AppController::completeArea(const QString &screenName, qreal x, qreal y, qreal width, qreal height,
                                 qreal viewWidth, qreal viewHeight)
{
    const auto it = std::find_if(m_screenCaptures.cbegin(), m_screenCaptures.cend(), [&screenName](const ScreenCapture &capture) {
        return capture.screenName == screenName;
    });
    if (it == m_screenCaptures.cend()) {
        cancelArea();
        return;
    }
    QImage image(it->filePath);
    const QRect crop = mapDisplayRect(x, y, width, height, viewWidth, viewHeight, image);
    m_lastArea = QRectF(x / viewWidth, y / viewHeight, width / viewWidth, height / viewHeight);
    m_lastAreaScreen = screenName;
    closeAreaOverlays();
    if (crop.isEmpty()) {
        setStatus(tr("Selection was too small"));
        return;
    }
    setImage(image.copy(crop));
    if (thumbnailAfterArea())
        emit thumbnailRequested(m_currentImage);
    else {
        setEditorVisible(true);
        emit focusEditorRequested();
    }
}

void AppController::cancelArea()
{
    closeAreaOverlays();
    setBusy(false);
    setStatus(tr("Capture cancelled"));
}

void AppController::closeAreaOverlays()
{
    const auto overlays = std::exchange(m_overlays, {});
    for (QQuickView *view : overlays) {
        view->hide();
        view->deleteLater();
    }
    m_screenCaptures.clear();
}

void AppController::repeatArea()
{
    if (m_lastArea.isEmpty() || m_lastAreaScreen.isEmpty()) {
        captureArea();
        return;
    }
    QScreen *screen = nullptr;
    for (QScreen *candidate : QGuiApplication::screens())
        if (candidate->name() == m_lastAreaScreen)
            screen = candidate;
    if (!screen) {
        captureArea();
        return;
    }
    setEditorVisible(false);
    QTimer::singleShot(140, this, [this, screen] {
        const QString path = newCapturePath();
        if (!captureWithGrim({QStringLiteral("-o"), screen->name()}, path)) {
            captureArea();
            return;
        }
        QImage image(path);
        const QRectF normalized = m_lastArea;
        const QRect crop(qRound(normalized.x() * image.width()), qRound(normalized.y() * image.height()),
                         qRound(normalized.width() * image.width()), qRound(normalized.height() * image.height()));
        setImage(image.copy(crop.intersected(image.rect())));
        setEditorVisible(true);
        emit focusEditorRequested();
    });
}

void AppController::captureWindow()
{
    const QString slurp = QStandardPaths::findExecutable(QStringLiteral("slurp"));
    if (slurp.isEmpty()) {
        setStatus(tr("Window capture requires slurp on this compositor"));
        captureWithPortal();
        return;
    }
    setEditorVisible(false);
    QByteArray geometry;
    if (!runProcess(slurp, {QStringLiteral("-w"), QStringLiteral("-f"), QStringLiteral("%g")}, &geometry))
        return;
    const QString path = newCapturePath();
    if (captureWithGrim({QStringLiteral("-g"), QString::fromUtf8(geometry).trimmed()}, path))
        loadImage(path);
}

void AppController::captureDelayed(int seconds)
{
    seconds = std::clamp(seconds, 1, 60);
    setEditorVisible(false);
    setStatus(tr("Capturing in %1 seconds…").arg(seconds));
    QTimer::singleShot(seconds * 1000, this, &AppController::captureScreen);
}

void AppController::captureWithPortal()
{
    QDBusInterface portal(QString::fromLatin1(kPortalService), QString::fromLatin1(kPortalPath),
                          QString::fromLatin1(kScreenshotInterface), QDBusConnection::sessionBus());
    if (!portal.isValid()) {
        setBusy(false);
        setStatus(tr("No screenshot portal is available"));
        return;
    }
    QVariantMap options;
    options.insert(QStringLiteral("interactive"), false);
    options.insert(QStringLiteral("modal"), true);
    options.insert(QStringLiteral("handle_token"), QStringLiteral("shotter_%1").arg(QUuid::createUuid().toString(QUuid::Id128)));
    const QDBusMessage reply = portal.call(QStringLiteral("Screenshot"), QString(), options);
    if (reply.type() == QDBusMessage::ErrorMessage || reply.arguments().isEmpty()) {
        setBusy(false);
        setStatus(tr("Screenshot portal request failed: %1").arg(reply.errorMessage()));
        return;
    }
    const QDBusObjectPath handle = qvariant_cast<QDBusObjectPath>(reply.arguments().first());
    m_portalRequestPath = handle.path();
    QDBusConnection::sessionBus().connect(QString::fromLatin1(kPortalService), m_portalRequestPath,
                                           QStringLiteral("org.freedesktop.portal.Request"), QStringLiteral("Response"),
                                           this, SLOT(portalResponse(uint,QVariantMap)));
}

void AppController::portalResponse(uint response, const QVariantMap &results)
{
    if (!m_portalRequestPath.isEmpty())
        QDBusConnection::sessionBus().disconnect(QString::fromLatin1(kPortalService), m_portalRequestPath,
                                                  QStringLiteral("org.freedesktop.portal.Request"), QStringLiteral("Response"),
                                                  this, SLOT(portalResponse(uint,QVariantMap)));
    m_portalRequestPath.clear();
    setBusy(false);
    if (response != 0) {
        setStatus(response == 1 ? tr("Capture cancelled") : tr("The screenshot portal failed"));
        return;
    }
    const QString path = fromLocalUri(results.value(QStringLiteral("uri")).toString());
    if (path.isEmpty()) {
        setStatus(tr("The screenshot portal returned no image"));
        return;
    }
    loadImage(path);
}

void AppController::loadImage(const QString &path, bool fromArea)
{
    QImageReader reader(path);
    reader.setAutoTransform(true);
    const QImage image = reader.read();
    if (image.isNull()) {
        setStatus(tr("Could not open image: %1").arg(reader.errorString()));
        return;
    }
    if (m_appendAfterCapture && !m_appendBase.isEmpty()) {
        const QImage base(m_appendBase);
        const int spacing = 24;
        QImage joined(base.width() + spacing + image.width(), std::max(base.height(), image.height()), QImage::Format_ARGB32_Premultiplied);
        joined.fill(QColor(QStringLiteral("#edf0f2")));
        QPainter painter(&joined);
        painter.drawImage(0, 0, base);
        painter.drawImage(base.width() + spacing, 0, image);
        painter.end();
        m_appendAfterCapture = false;
        m_appendBase.clear();
        setImage(joined);
    } else {
        m_currentPath = path;
        m_currentImage = QUrl::fromLocalFile(path);
        m_imageSize = image.size();
        emit currentImageChanged();
    }
    setBusy(false);
    if (m_settings.value(QStringLiteral("capture/autoCopy"), false).toBool())
        copyCurrent();
    if (m_settings.value(QStringLiteral("capture/autoSave"), false).toBool())
        saveCurrent();
    if (!fromArea || !thumbnailAfterArea()) {
        setEditorVisible(true);
        emit focusEditorRequested();
    }
    setStatus(tr("Captured %1 × %2 px").arg(m_imageSize.width()).arg(m_imageSize.height()));
}

void AppController::setImage(const QImage &image)
{
    if (image.isNull())
        return;
    const QString path = newCapturePath();
    if (!image.save(path, "PNG")) {
        setStatus(tr("Could not cache the edited image"));
        return;
    }
    m_currentPath = path;
    m_currentImage = QUrl::fromLocalFile(path);
    m_imageSize = image.size();
    emit currentImageChanged();
}

QImage AppController::currentImageData() const { return QImage(m_currentPath); }

void AppController::openFile()
{
    const QString path = QFileDialog::getOpenFileName(nullptr, tr("Open image"), QString(), tr("Images (*.png *.jpg *.jpeg *.webp *.bmp)"));
    if (!path.isEmpty())
        loadImage(path);
}

void AppController::openPath(const QString &pathOrUrl)
{
    const QUrl url(pathOrUrl);
    const QString path = url.isLocalFile() ? url.toLocalFile() : pathOrUrl;
    if (QFileInfo(path).isFile())
        loadImage(path);
    else
        setStatus(tr("Image file does not exist: %1").arg(path));
}

void AppController::loadClipboard()
{
    const QImage image = QGuiApplication::clipboard()->image();
    if (image.isNull()) {
        setStatus(tr("The clipboard does not contain an image"));
        return;
    }
    setImage(image);
    setEditorVisible(true);
    emit focusEditorRequested();
}

void AppController::copyCurrent()
{
    const QImage image = currentImageData();
    if (image.isNull())
        return;
    QGuiApplication::clipboard()->setImage(image);
    setStatus(tr("Image copied to the clipboard"));
}

QString AppController::saveImage(const QImage &image, bool chooseName)
{
    if (image.isNull())
        return {};
    QString folder = defaultFolder();
    QDir().mkpath(folder);
    const QString automaticName = QStringLiteral("Screenshot %1.png").arg(QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd 'at' HH.mm.ss")));
    QString path = QDir(folder).filePath(automaticName);
    if (chooseName)
        path = QFileDialog::getSaveFileName(nullptr, tr("Save screenshot"), path, tr("PNG image (*.png);;JPEG image (*.jpg *.jpeg);;WebP image (*.webp)"));
    if (path.isEmpty())
        return {};
    QByteArray format = QFileInfo(path).suffix().toLower().toLatin1();
    if (format == "jpg")
        format = "jpeg";
    if (!image.save(path, format.constData(), m_settings.value(QStringLiteral("save/quality"), 92).toInt())) {
        setStatus(tr("Could not save %1").arg(path));
        return {};
    }
    setStatus(tr("Saved %1").arg(QDir::toNativeSeparators(path)));
    return path;
}

void AppController::saveCurrent() { saveImage(currentImageData(), false); }
void AppController::saveAs() { saveImage(currentImageData(), true); }
void AppController::pinCurrent() { if (!m_currentPath.isEmpty()) createPin(m_currentPath); }

void AppController::exportItem(QObject *object, const QString &action)
{
    auto *item = qobject_cast<QQuickItem *>(object);
    if (!item) {
        setStatus(tr("Nothing to export"));
        return;
    }
    const auto result = item->grabToImage();
    connect(result.data(), &QQuickItemGrabResult::ready, this, [this, result, action] {
        finishExport(result->image(), action);
    });
}

void AppController::finishExport(const QImage &image, const QString &action)
{
    if (action == QStringLiteral("copy")) {
        QGuiApplication::clipboard()->setImage(image);
        setStatus(tr("Image copied to the clipboard"));
    } else if (action == QStringLiteral("save")) {
        saveImage(image, false);
    } else if (action == QStringLiteral("saveAs")) {
        saveImage(image, true);
    } else if (action == QStringLiteral("pin")) {
        const QString path = newCapturePath();
        image.save(path, "PNG");
        createPin(path);
    }
}

QRect AppController::mapDisplayRect(qreal x, qreal y, qreal width, qreal height, qreal displayWidth, qreal displayHeight, const QImage &image) const
{
    if (displayWidth <= 0 || displayHeight <= 0 || image.isNull())
        return {};
    QRect rect(qRound(x * image.width() / displayWidth), qRound(y * image.height() / displayHeight),
               qRound(width * image.width() / displayWidth), qRound(height * image.height() / displayHeight));
    return rect.normalized().intersected(image.rect());
}

void AppController::cropCurrent(qreal x, qreal y, qreal width, qreal height, qreal displayWidth, qreal displayHeight)
{
    const QImage image = currentImageData();
    const QRect rect = mapDisplayRect(x, y, width, height, displayWidth, displayHeight, image);
    if (!rect.isEmpty()) {
        setImage(image.copy(rect));
        setStatus(tr("Cropped to %1 × %2 px").arg(rect.width()).arg(rect.height()));
    }
}

void AppController::pixelate(qreal x, qreal y, qreal width, qreal height, qreal displayWidth, qreal displayHeight, int blockSize)
{
    QImage image = currentImageData().convertToFormat(QImage::Format_ARGB32_Premultiplied);
    const QRect rect = mapDisplayRect(x, y, width, height, displayWidth, displayHeight, image);
    if (rect.isEmpty())
        return;
    blockSize = std::clamp(blockSize, 3, 64);
    QPainter painter(&image);
    painter.setRenderHint(QPainter::SmoothPixmapTransform, false);
    const QSize tiny(std::max(1, rect.width() / blockSize), std::max(1, rect.height() / blockSize));
    const QImage pixels = image.copy(rect).scaled(tiny, Qt::IgnoreAspectRatio, Qt::FastTransformation)
                                      .scaled(rect.size(), Qt::IgnoreAspectRatio, Qt::FastTransformation);
    painter.drawImage(rect.topLeft(), pixels);
    painter.end();
    setImage(image);
    setStatus(tr("Selection pixelated"));
}

void AppController::erase(qreal x, qreal y, qreal width, qreal height, qreal displayWidth, qreal displayHeight)
{
    QImage image = currentImageData().convertToFormat(QImage::Format_ARGB32_Premultiplied);
    const QRect rect = mapDisplayRect(x, y, width, height, displayWidth, displayHeight, image);
    if (rect.isEmpty())
        return;
    QColor fill(Qt::white);
    QList<QColor> samples;
    const int step = std::max(1, (rect.width() + rect.height()) / 80);
    for (int xx = rect.left(); xx <= rect.right(); xx += step) {
        if (rect.top() > 0) samples << image.pixelColor(xx, rect.top() - 1);
        if (rect.bottom() + 1 < image.height()) samples << image.pixelColor(xx, rect.bottom() + 1);
    }
    for (int yy = rect.top(); yy <= rect.bottom(); yy += step) {
        if (rect.left() > 0) samples << image.pixelColor(rect.left() - 1, yy);
        if (rect.right() + 1 < image.width()) samples << image.pixelColor(rect.right() + 1, yy);
    }
    if (!samples.isEmpty()) {
        qint64 r = 0, g = 0, b = 0;
        for (const QColor &sample : samples) { r += sample.red(); g += sample.green(); b += sample.blue(); }
        fill = QColor(int(r / samples.size()), int(g / samples.size()), int(b / samples.size()));
    }
    QPainter painter(&image);
    painter.fillRect(rect, fill);
    painter.end();
    setImage(image);
    setStatus(tr("Selection erased"));
}

void AppController::resizeImage(int width, int height)
{
    const QImage image = currentImageData();
    if (image.isNull() || width < 1 || height < 1)
        return;
    setImage(image.scaled(width, height, Qt::IgnoreAspectRatio, Qt::SmoothTransformation));
    setStatus(tr("Resized to %1 × %2 px").arg(width).arg(height));
}

void AppController::applyBackdrop(const QString &firstColor, const QString &secondColor, int padding, int radius, int shadow)
{
    const QImage source = currentImageData().convertToFormat(QImage::Format_ARGB32_Premultiplied);
    if (source.isNull())
        return;
    padding = std::clamp(padding, 0, 300);
    radius = std::clamp(radius, 0, 100);
    shadow = std::clamp(shadow, 0, 100);
    const int shadowRoom = shadow > 0 ? 30 : 0;
    QImage output(source.width() + 2 * (padding + shadowRoom), source.height() + 2 * (padding + shadowRoom), QImage::Format_ARGB32_Premultiplied);
    QPainter painter(&output);
    QLinearGradient gradient(0, 0, output.width(), output.height());
    gradient.setColorAt(0, QColor(firstColor));
    gradient.setColorAt(1, QColor(secondColor));
    painter.fillRect(output.rect(), gradient);
    const QRect target(padding + shadowRoom, padding + shadowRoom, source.width(), source.height());
    if (shadow > 0) {
        for (int i = 24; i > 0; --i) {
            const int alpha = qRound((shadow / 100.0) * (24 - i) * 0.45);
            painter.setBrush(QColor(0, 0, 0, alpha));
            painter.setPen(Qt::NoPen);
            painter.drawRoundedRect(target.translated(0, i / 2).adjusted(-i / 3, -i / 3, i / 3, i / 3), radius + i / 3, radius + i / 3);
        }
    }
    QPainterPath clip;
    clip.addRoundedRect(target, radius, radius);
    painter.setClipPath(clip);
    painter.drawImage(target, source);
    painter.end();
    setImage(output);
    setStatus(tr("Backdrop applied"));
}

QString AppController::pixelColor(qreal x, qreal y, qreal displayWidth, qreal displayHeight) const
{
    const QImage image = currentImageData();
    if (image.isNull() || displayWidth <= 0 || displayHeight <= 0)
        return QStringLiteral("#000000");
    const int px = std::clamp(qRound(x * image.width() / displayWidth), 0, image.width() - 1);
    const int py = std::clamp(qRound(y * image.height() / displayHeight), 0, image.height() - 1);
    return image.pixelColor(px, py).name(QColor::HexRgb).toUpper();
}

void AppController::recognizeText()
{
    if (m_currentPath.isEmpty())
        return;
    const QString tesseract = QStandardPaths::findExecutable(QStringLiteral("tesseract"));
    if (tesseract.isEmpty()) {
        setStatus(tr("Install Tesseract to use OCR"));
        return;
    }
    QByteArray output;
    const QString language = m_settings.value(QStringLiteral("ocr/language"), QStringLiteral("eng")).toString();
    if (runProcess(tesseract, {m_currentPath, QStringLiteral("stdout"), QStringLiteral("-l"), language}, &output, 120000)) {
        const QString text = QString::fromUtf8(output).trimmed();
        QGuiApplication::clipboard()->setText(text);
        setStatus(text.isEmpty() ? tr("No text found") : tr("Recognized text copied to the clipboard"));
    }
}

void AppController::recognizeQr()
{
    if (m_currentPath.isEmpty())
        return;
    const QString zbar = QStandardPaths::findExecutable(QStringLiteral("zbarimg"));
    if (zbar.isEmpty()) {
        setStatus(tr("Install zbar to recognize QR codes"));
        return;
    }
    QByteArray output;
    if (runProcess(zbar, {QStringLiteral("--quiet"), QStringLiteral("--raw"), m_currentPath}, &output)) {
        const QString text = QString::fromUtf8(output).trimmed();
        QGuiApplication::clipboard()->setText(text);
        setStatus(text.isEmpty() ? tr("No QR code found") : tr("QR value copied to the clipboard"));
    }
}

void AppController::appendCapture()
{
    if (m_currentPath.isEmpty()) {
        captureArea();
        return;
    }
    m_appendBase = m_currentPath;
    m_appendAfterCapture = true;
    captureArea();
}

void AppController::startScrollingCapture()
{
    if (!m_scrollPanel.isNull()) {
        m_scrollPanel->show();
        return;
    }
    if (QStandardPaths::findExecutable(QStringLiteral("grim")).isEmpty()) {
        setStatus(tr("Manual scrolling capture requires the Wayland screencopy protocol"));
        return;
    }
    QScreen *screen = QGuiApplication::primaryScreen();
    if (!screen)
        return;
    m_scrollFrames.clear();
    m_scrollScreenName = screen->name();
    setEditorVisible(false);
    const QString firstPath = newCapturePath();
    if (!captureWithGrim({QStringLiteral("-o"), m_scrollScreenName}, firstPath))
        return;
    m_scrollFrames.push_back(QImage(firstPath));

    auto *view = new QQuickView;
    m_scrollPanel = view;
    view->setColor(Qt::transparent);
    view->setResizeMode(QQuickView::SizeRootObjectToView);
    view->setScreen(screen);
    view->rootContext()->setContextProperty(QStringLiteral("controller"), this);
    view->setSource(QUrl(QStringLiteral("qrc:/qt/qml/Shotter/qml/ScrollingPanel.qml")));
    const QSize panelSize(310, 132);
    if (QGuiApplication::platformName().contains(QStringLiteral("wayland"))) {
        auto *layer = LayerShellQt::Window::get(view);
        layer->setScreen(screen);
        layer->setScope(QStringLiteral("shotter-scrolling-capture"));
        layer->setLayer(LayerShellQt::Window::LayerOverlay);
        LayerShellQt::Window::Anchors anchors;
        anchors.setFlag(LayerShellQt::Window::AnchorBottom);
        anchors.setFlag(LayerShellQt::Window::AnchorRight);
        layer->setAnchors(anchors);
        layer->setMargins(QMargins(0, 0, 24, 24));
        layer->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityOnDemand);
        layer->setExclusiveZone(-1);
        layer->setDesiredSize(panelSize);
    } else {
        view->setFlags(Qt::Tool | Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint);
        view->resize(panelSize);
    }
    view->show();
    setStatus(tr("Scroll the content, then capture each next viewport"));
}

void AppController::scrollAddFrame()
{
    if (m_scrollPanel.isNull() || m_scrollScreenName.isEmpty())
        return;
    m_scrollPanel->hide();
    QTimer::singleShot(160, this, [this] {
        const QString path = newCapturePath();
        if (captureWithGrim({QStringLiteral("-o"), m_scrollScreenName}, path)) {
            const QImage frame(path);
            if (!frame.isNull()) {
                m_scrollFrames.push_back(frame);
                setStatus(tr("Captured viewport %1").arg(m_scrollFrames.size()));
            }
        }
        if (m_scrollPanel)
            m_scrollPanel->show();
    });
}

static int findVerticalOverlap(const QImage &topImage, const QImage &bottomImage)
{
    if (topImage.isNull() || bottomImage.isNull())
        return 0;
    const int targetWidth = std::min({512, topImage.width(), bottomImage.width()});
    const QImage top = topImage.scaledToWidth(targetWidth, Qt::FastTransformation).convertToFormat(QImage::Format_RGB32);
    const QImage bottom = bottomImage.scaledToWidth(targetWidth, Qt::FastTransformation).convertToFormat(QImage::Format_RGB32);
    const qreal scale = qreal(topImage.width()) / targetWidth;
    const int maximum = int(std::min(top.height(), bottom.height()) * 0.92);
    const int minimum = std::min(32, maximum);
    double bestScore = 1e9;
    int bestOverlap = 0;
    for (int overlap = minimum; overlap <= maximum; overlap += 3) {
        double error = 0;
        int count = 0;
        const int bands[] = {1, overlap / 3, (overlap * 2) / 3, overlap - 2};
        for (int band : bands) {
            const int topY = top.height() - overlap + band;
            const int bottomY = band;
            if (topY < 0 || topY >= top.height() || bottomY < 0 || bottomY >= bottom.height())
                continue;
            for (int x = 0; x < targetWidth; x += 5) {
                const QColor a(top.pixel(x, topY));
                const QColor b(bottom.pixel(x, bottomY));
                error += std::abs(a.red() - b.red()) + std::abs(a.green() - b.green()) + std::abs(a.blue() - b.blue());
                count += 3;
            }
        }
        const double score = count ? error / count : 1e9;
        if (score < bestScore) {
            bestScore = score;
            bestOverlap = overlap;
        }
    }
    return bestScore < 24.0 ? qRound(bestOverlap * scale) : 0;
}

void AppController::finishScrollingCapture()
{
    if (m_scrollFrames.isEmpty()) {
        cancelScrollingCapture();
        return;
    }
    if (m_scrollPanel) {
        m_scrollPanel->hide();
        m_scrollPanel->deleteLater();
        m_scrollPanel = nullptr;
    }
    QImage stitched = m_scrollFrames.constFirst();
    const int maxHeight = m_settings.value(QStringLiteral("scroll/maxHeight"), 20000).toInt();
    for (int index = 1; index < m_scrollFrames.size() && stitched.height() < maxHeight; ++index) {
        QImage next = m_scrollFrames.at(index);
        if (next.width() != stitched.width())
            next = next.scaledToWidth(stitched.width(), Qt::SmoothTransformation);
        const int overlap = std::clamp(findVerticalOverlap(stitched, next), 0, next.height() - 1);
        const int appendHeight = next.height() - overlap;
        const int resultHeight = std::min(maxHeight, stitched.height() + appendHeight);
        QImage result(stitched.width(), resultHeight, QImage::Format_ARGB32_Premultiplied);
        result.fill(Qt::white);
        QPainter painter(&result);
        painter.drawImage(0, 0, stitched);
        const int available = resultHeight - stitched.height();
        if (available > 0)
            painter.drawImage(QRect(0, stitched.height(), next.width(), available), next,
                              QRect(0, overlap, next.width(), available));
        painter.end();
        stitched = result;
    }
    m_scrollFrames.clear();
    m_scrollScreenName.clear();
    setImage(stitched);
    setEditorVisible(true);
    emit focusEditorRequested();
    setStatus(tr("Scrolling capture stitched to %1 × %2 px").arg(stitched.width()).arg(stitched.height()));
}

void AppController::cancelScrollingCapture()
{
    if (m_scrollPanel) {
        m_scrollPanel->hide();
        m_scrollPanel->deleteLater();
        m_scrollPanel = nullptr;
    }
    m_scrollFrames.clear();
    m_scrollScreenName.clear();
    setStatus(tr("Scrolling capture cancelled"));
}

void AppController::uploadCurrent()
{
    const QString endpoint = m_settings.value(QStringLiteral("upload/endpoint")).toString();
    const QString bucket = m_settings.value(QStringLiteral("upload/bucket")).toString();
    const QString access = m_settings.value(QStringLiteral("upload/accessKey")).toString();
    const QString secret = m_settings.value(QStringLiteral("upload/secretKey")).toString();
    const QString region = m_settings.value(QStringLiteral("upload/region"), QStringLiteral("us-east-1")).toString();
    if (endpoint.isEmpty() || bucket.isEmpty() || access.isEmpty() || secret.isEmpty() || m_currentPath.isEmpty()) {
        setStatus(tr("Configure S3-compatible uploading in Settings first"));
        setSettingsVisible(true);
        return;
    }
    const QString name = QFileInfo(m_currentPath).fileName();
    QString normalizedEndpoint = endpoint.trimmed();
    normalizedEndpoint.remove(QRegularExpression(QStringLiteral("/+$")));
    const QString url = normalizedEndpoint + QLatin1Char('/') + bucket + QLatin1Char('/') + name;
    const QString curl = QStandardPaths::findExecutable(QStringLiteral("curl"));
    QByteArray output;
    if (!curl.isEmpty() && runProcess(curl, {QStringLiteral("--fail"), QStringLiteral("--silent"), QStringLiteral("--show-error"),
                                             QStringLiteral("--aws-sigv4"), QStringLiteral("aws:amz:%1:s3").arg(region),
                                             QStringLiteral("--user"), access + QLatin1Char(':') + secret,
                                             QStringLiteral("-H"), QStringLiteral("Content-Type: image/png"),
                                             QStringLiteral("-T"), m_currentPath, url}, &output, 120000)) {
        QGuiApplication::clipboard()->setText(url);
        setStatus(tr("Upload URL copied to the clipboard"));
    }
}

QVariant AppController::setting(const QString &key, const QVariant &fallback) const { return m_settings.value(key, fallback); }

void AppController::setSetting(const QString &key, const QVariant &value)
{
    m_settings.setValue(key, value);
    m_settings.sync();
    emit settingsChanged();
}

void AppController::createPin(const QString &path)
{
    QImage image(path);
    if (image.isNull())
        return;
    auto *view = new QQuickView;
    view->setColor(Qt::transparent);
    view->setResizeMode(QQuickView::SizeRootObjectToView);
    view->rootContext()->setContextProperty(QStringLiteral("controller"), this);
    view->rootContext()->setContextProperty(QStringLiteral("pinSource"), QUrl::fromLocalFile(path));
    view->rootContext()->setContextProperty(QStringLiteral("pinNaturalSize"), image.size());
    view->setSource(QUrl(QStringLiteral("qrc:/qt/qml/Shotter/qml/PinWindow.qml")));
    const QSize screenSize = QGuiApplication::primaryScreen()->availableGeometry().size();
    QSize size = image.size();
    size.scale(QSize(screenSize.width() / 2, screenSize.height() / 2), Qt::KeepAspectRatio);
    size += QSize(12, 36);
    if (QGuiApplication::platformName().contains(QStringLiteral("wayland"))) {
        auto *layer = LayerShellQt::Window::get(view);
        layer->setScope(QStringLiteral("shotter-pin"));
        layer->setLayer(LayerShellQt::Window::LayerOverlay);
        LayerShellQt::Window::Anchors anchors;
        anchors.setFlag(LayerShellQt::Window::AnchorTop);
        anchors.setFlag(LayerShellQt::Window::AnchorRight);
        layer->setAnchors(anchors);
        layer->setMargins(QMargins(0, 52 + 18 * m_pins.size(), 24 + 18 * m_pins.size(), 0));
        layer->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityOnDemand);
        layer->setExclusiveZone(-1);
        layer->setDesiredSize(size);
    } else {
        view->setFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint);
        view->resize(size);
    }
    connect(view, &QObject::destroyed, this, [this, view] { m_pins.removeAll(view); });
    m_pins.push_back(view);
    view->show();
    setStatus(tr("Screenshot pinned"));
}

void AppController::movePin(QObject *object, int dx, int dy)
{
    auto *window = qobject_cast<QQuickWindow *>(object);
    if (!window)
        return;
    if (QGuiApplication::platformName().contains(QStringLiteral("wayland"))) {
        auto *layer = LayerShellQt::Window::get(window);
        QMargins margins = layer->margins();
        margins.setRight(std::max(0, margins.right() - dx));
        margins.setTop(std::max(0, margins.top() + dy));
        layer->setMargins(margins);
    } else {
        window->setPosition(window->position() + QPoint(dx, dy));
    }
}

void AppController::setStatus(const QString &message)
{
    m_status = message;
    emit statusChanged();
    if (m_tray && !message.isEmpty())
        m_tray->showMessage(QStringLiteral("Shotter"), message, QSystemTrayIcon::Information, 1800);
}

void AppController::setBusy(bool busy)
{
    if (m_busy == busy)
        return;
    m_busy = busy;
    emit busyChanged();
}

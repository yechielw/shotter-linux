#pragma once

#include <QColor>
#include <QImage>
#include <QObject>
#include <QPointer>
#include <QRect>
#include <QSettings>
#include <QSize>
#include <QUrl>
#include <QVariantMap>

class QQuickItem;
class QQuickView;
class QScreen;
class QSystemTrayIcon;
class QProcess;

class AppController final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QUrl currentImage READ currentImage NOTIFY currentImageChanged)
    Q_PROPERTY(QSize imageSize READ imageSize NOTIFY currentImageChanged)
    Q_PROPERTY(QString status READ status NOTIFY statusChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(bool settingsVisible READ settingsVisible WRITE setSettingsVisible NOTIFY settingsVisibleChanged)
    Q_PROPERTY(QString captureBackend READ captureBackend NOTIFY captureBackendChanged)
    Q_PROPERTY(QString defaultFolder READ defaultFolder NOTIFY settingsChanged)
    Q_PROPERTY(bool thumbnailAfterArea READ thumbnailAfterArea NOTIFY settingsChanged)
    Q_PROPERTY(bool editorVisible READ editorVisible WRITE setEditorVisible NOTIFY editorVisibleChanged)
    Q_PROPERTY(QVariantList ocrWords READ ocrWords NOTIFY ocrChanged)
    Q_PROPERTY(bool ocrBusy READ ocrBusy NOTIFY ocrChanged)
    Q_PROPERTY(QStringList ocrLanguages READ ocrLanguages WRITE setOcrLanguages NOTIFY settingsChanged)
    Q_PROPERTY(QStringList availableOcrLanguages READ availableOcrLanguages NOTIFY ocrLanguagesAvailableChanged)

public:
    explicit AppController(QObject *parent = nullptr);
    ~AppController() override;

    QUrl currentImage() const;
    QSize imageSize() const;
    QString status() const;
    bool busy() const;
    bool settingsVisible() const;
    QString captureBackend() const;
    QString defaultFolder() const;
    bool thumbnailAfterArea() const;
    bool editorVisible() const;
    QVariantList ocrWords() const { return m_ocrWords; }
    bool ocrBusy() const;
    QStringList ocrLanguages() const;
    void setOcrLanguages(const QStringList &languages);
    QStringList availableOcrLanguages() const { return m_availableOcrLanguages; }
    Q_INVOKABLE void refreshOcrLanguages();
    Q_INVOKABLE void dismissOcr();

    void setSettingsVisible(bool visible);
    void setEditorVisible(bool visible);
    void setTrayIcon(QSystemTrayIcon *tray);

    Q_INVOKABLE void captureScreen();
    Q_INVOKABLE void captureArea();
    Q_INVOKABLE void captureWindow();
    Q_INVOKABLE void captureDelayed(int seconds = 3);
    Q_INVOKABLE void repeatArea();
    Q_INVOKABLE void startScrollingCapture();
    Q_INVOKABLE void scrollAddFrame();
    Q_INVOKABLE void finishScrollingCapture();
    Q_INVOKABLE void cancelScrollingCapture();
    Q_INVOKABLE void appendCapture();
    Q_INVOKABLE void openFile();
    Q_INVOKABLE void openPath(const QString &pathOrUrl);
    Q_INVOKABLE void loadClipboard();
    Q_INVOKABLE void reopenEditor();
    Q_INVOKABLE bool restoreImage(const QUrl &source);
    Q_INVOKABLE void copyCurrent();
    Q_INVOKABLE void saveCurrent();
    Q_INVOKABLE void saveAs();
    Q_INVOKABLE void pinCurrent();
    Q_INVOKABLE void exportItem(QObject *item, const QString &action);
    Q_INVOKABLE void exportRegion(QObject *item, qreal x, qreal y, qreal width, qreal height, const QString &action = QStringLiteral("copy"));
    Q_INVOKABLE void cropCurrent(qreal x, qreal y, qreal width, qreal height, qreal displayWidth, qreal displayHeight);
    Q_INVOKABLE void pixelate(qreal x, qreal y, qreal width, qreal height, qreal displayWidth, qreal displayHeight, int blockSize = 10);
    Q_INVOKABLE void erase(qreal x, qreal y, qreal width, qreal height, qreal displayWidth, qreal displayHeight);
    Q_INVOKABLE void resizeImage(int width, int height);
    Q_INVOKABLE void applyBackdrop(const QString &firstColor, const QString &secondColor, int padding, int radius, int shadow);
    Q_INVOKABLE QString pixelColor(qreal x, qreal y, qreal displayWidth, qreal displayHeight) const;
    Q_INVOKABLE QString copyPixelColor(qreal x, qreal y, qreal displayWidth, qreal displayHeight);
    Q_INVOKABLE QString copyDarkestColor(qreal x, qreal y, qreal displayWidth, qreal displayHeight);
    Q_INVOKABLE QString copyAverageColor(qreal x, qreal y, qreal width, qreal height, qreal displayWidth, qreal displayHeight);
    Q_INVOKABLE void copyText(const QString &text);
    Q_INVOKABLE void recognizeText(const QRectF &region = {});
    Q_INVOKABLE void recognizeQr(const QRectF &region = {});
    Q_INVOKABLE void uploadCurrent();
    Q_INVOKABLE QVariant setting(const QString &key, const QVariant &fallback = {}) const;
    Q_INVOKABLE void setSetting(const QString &key, const QVariant &value);
    Q_INVOKABLE void previewArea(const QString &screenName, qreal x, qreal y, qreal width, qreal height);
    Q_INVOKABLE void completeArea(const QString &screenName, qreal x, qreal y, qreal width, qreal height, qreal viewWidth, qreal viewHeight);
    Q_INVOKABLE void cancelArea();
    Q_INVOKABLE void movePin(QObject *window, int dx, int dy);
    Q_INVOKABLE void resizePin(QObject *window, qreal factor);

signals:
    void ocrChanged();
    void ocrLanguagesAvailableChanged();
    void currentImageChanged();
    void documentLoaded();
    void captureFinished();
    void editorActionRequested(const QString &action);
    void rasterized();
    void statusChanged();
    void busyChanged();
    void settingsVisibleChanged();
    void settingsChanged();
    void editorVisibleChanged();
    void captureBackendChanged();
    void imageReady();
    void thumbnailRequested(const QUrl &source);
    void focusEditorRequested();
    void editorScreenRequested(const QString &screenName);

private slots:
    void portalResponse(uint response, const QVariantMap &results);

private:
    struct ScreenCapture {
        QString screenName;
        QString filePath;
        QSize logicalSize;
        QRect logicalGeometry;
    };

    QString newCapturePath(const QString &suffix = QStringLiteral("png")) const;
    bool runProcess(const QString &program, const QStringList &arguments, QByteArray *standardOutput = nullptr, int timeout = 30000);
    bool captureWithGrim(const QStringList &arguments, const QString &path);
    void captureWithPortal();
    void startAreaOverlays();
    void closeAreaOverlays();
    void loadImage(const QString &path, bool fromArea = false);
    void setImage(const QImage &image);
    void setStatus(const QString &message);
    void setBusy(bool busy);
    void finishExport(const QImage &image, const QString &action);
    void uploadImage(const QString &path);
    QString saveImage(const QImage &image, bool chooseName);
    void createPin(const QString &path);
    QRect mapDisplayRect(qreal x, qreal y, qreal width, qreal height, qreal displayWidth, qreal displayHeight, const QImage &image) const;
    QImage composeArea(const QRectF &globalRect) const;
    QImage currentImageData() const;
    QString formattedColor(const QColor &color) const;
    QScreen *activeScreen() const;
    QScreen *screenByName(const QString &screenName) const;
    void showEditorOnScreen(const QString &screenName = {});

    QUrl m_currentImage;
    QVariantList m_ocrWords;
    QStringList m_availableOcrLanguages;
    QPointer<QProcess> m_ocrProcess;
    QImage m_imageData;
    QSize m_imageSize;
    QString m_currentPath;
    QString m_status;
    QString m_captureBackend;
    QString m_cacheDir;
    bool m_busy = false;
    bool m_settingsVisible = false;
    bool m_editorVisible = false;
    QSettings m_settings;
    QPointer<QSystemTrayIcon> m_tray;
    QList<QQuickView *> m_overlays;
    QList<QQuickView *> m_pins;
    QPointer<QQuickView> m_scrollPanel;
    QList<QImage> m_scrollFrames;
    QString m_scrollScreenName;
    QList<ScreenCapture> m_screenCaptures;
    QRectF m_lastArea;
    QString m_lastAreaScreen;
    bool m_appendAfterCapture = false;
    QString m_appendBase;
    QString m_portalRequestPath;
    QString m_pendingEditorScreenName;
};

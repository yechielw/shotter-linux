#include "appcontroller.h"

#include <QClipboard>
#include <QGuiApplication>
#include <QImage>
#include <QSignalSpy>
#include <QTest>

class ImageOpsTest final : public QObject
{
    Q_OBJECT

private slots:
    void cropMapsDisplayCoordinates();
    void pixelateKeepsDimensions();
    void backdropAddsPadding();
    void colorCopyUsesTextClipboard();
    void precisionColorSampling();
};

void ImageOpsTest::cropMapsDisplayCoordinates()
{
    QImage source(100, 80, QImage::Format_ARGB32);
    source.fill(Qt::red);
    QGuiApplication::clipboard()->setImage(source);
    AppController controller;
    controller.loadClipboard();
    controller.cropCurrent(20, 10, 80, 40, 200, 160);
    QCOMPARE(controller.imageSize(), QSize(40, 20));
}

void ImageOpsTest::pixelateKeepsDimensions()
{
    QImage source(120, 90, QImage::Format_ARGB32);
    for (int y = 0; y < source.height(); ++y)
        for (int x = 0; x < source.width(); ++x)
            source.setPixelColor(x, y, QColor(x % 255, y % 255, (x + y) % 255));
    QGuiApplication::clipboard()->setImage(source);
    AppController controller;
    controller.loadClipboard();
    controller.pixelate(20, 20, 50, 40, 120, 90, 8);
    QCOMPARE(controller.imageSize(), source.size());
}

void ImageOpsTest::backdropAddsPadding()
{
    QImage source(100, 50, QImage::Format_ARGB32);
    source.fill(Qt::blue);
    QGuiApplication::clipboard()->setImage(source);
    AppController controller;
    controller.loadClipboard();
    controller.applyBackdrop(QStringLiteral("#ff0000"), QStringLiteral("#0000ff"), 20, 8, 0);
    QCOMPARE(controller.imageSize(), QSize(140, 90));
}

void ImageOpsTest::colorCopyUsesTextClipboard()
{
    AppController controller;
    controller.copyText(QStringLiteral("#12ABEF"));
    QCOMPARE(QGuiApplication::clipboard()->text(), QStringLiteral("#12ABEF"));
}

void ImageOpsTest::precisionColorSampling()
{
    QImage source(2, 1, QImage::Format_ARGB32);
    source.setPixelColor(0, 0, Qt::red);
    source.setPixelColor(1, 0, Qt::blue);
    QGuiApplication::clipboard()->setImage(source);
    AppController controller;
    controller.loadClipboard();
    controller.setSetting(QStringLiteral("color/format"), QStringLiteral("RGB"));
    QCOMPARE(controller.copyDarkestColor(0, 0, 2, 1), QStringLiteral("#0000FF"));
    QCOMPARE(QGuiApplication::clipboard()->text(), QStringLiteral("rgb(0, 0, 255)"));
    QCOMPARE(controller.copyAverageColor(0, 0, 2, 1, 2, 1), QStringLiteral("#7F007F"));
    QCOMPARE(QGuiApplication::clipboard()->text(), QStringLiteral("rgb(127, 0, 127)"));
    controller.setSetting(QStringLiteral("color/format"), QStringLiteral("HEX"));
}

QTEST_MAIN(ImageOpsTest)
#include "imageops_test.moc"

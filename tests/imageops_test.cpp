#include "appcontroller.h"
#include "editorplacement.h"
#include "ocr.h"

#include <QClipboard>
#include <QGuiApplication>
#include <QImage>
#include <QSignalSpy>
#include <QTest>
#include <QFile>
#include <QTemporaryDir>
#include <QScopeGuard>

class ImageOpsTest final : public QObject
{
    Q_OBJECT

private slots:
    void cropMapsDisplayCoordinates();
    void pixelateKeepsDimensions();
    void backdropAddsPadding();
    void colorCopyUsesTextClipboard();
    void precisionColorSampling();
    void editorUsesQuarterOfLogicalOutput_data();
    void editorUsesQuarterOfLogicalOutput();
    void reopenRequestsCompositorActiveOutput();
    void ocrParsesPositionedUnicodeWords();
    void ocrSelectsLanguagesWithoutOverwritingClipboard();
};

void ImageOpsTest::ocrParsesPositionedUnicodeWords()
{
    const QByteArray tsv = "level\tpage_num\tblock_num\tpar_num\tline_num\tword_num\tleft\ttop\twidth\theight\tconf\ttext\n"
        "4\t1\t1\t1\t1\t0\t0\t0\t100\t20\t-1\t\n"
        "5\t1\t1\t1\t1\t1\t10\t12\t40\t20\t95\tHello\n"
        "5\t1\t1\t1\t2\t1\t55\t42\t40\t20\t95\tשלום\n"
        "5\t1\t1\t1\t2\t2\tbad\t42\t40\t20\t95\tInvalid\n";
    const auto words = parseOcrTsv(tsv, QRect(100, 200, 200, 100));
    QCOMPARE(words.size(), 2);
    QCOMPARE(words[0].toMap()["x"].toInt(), 110);
    QCOMPARE(words[1].toMap()["y"].toInt(), 242);
    QCOMPARE(words[1].toMap()["text"].toString(), QString::fromUtf8("שלום"));
    QVERIFY(words[0].toMap()["line"] != words[1].toMap()["line"]);
}

void ImageOpsTest::ocrSelectsLanguagesWithoutOverwritingClipboard()
{
    QTemporaryDir bin;
    QVERIFY(bin.isValid());
    QVERIFY(QFile::link(qEnvironmentVariable("SHOTTER_OCR_STUB"), bin.filePath("tesseract")));
    const auto oldPath = qgetenv("PATH");
    const auto restorePath = qScopeGuard([oldPath] { qputenv("PATH", oldPath); qunsetenv("SHOTTER_OCR_STUB_MODE"); });
    qputenv("PATH", bin.path().toUtf8());
    AppController controller;
    controller.setSetting("ocr/languages", QVariant());
    controller.setSetting("ocr/language", "eng+heb");
    QCOMPARE(controller.ocrLanguages(), (QStringList{"eng", "heb"}));
    controller.setOcrLanguages({"eng", "heb", "eng"});
    controller.setOcrLanguages({});
    QCOMPARE(controller.ocrLanguages(), (QStringList{"eng", "heb"}));
    AppController reopened;
    QCOMPARE(reopened.ocrLanguages(), controller.ocrLanguages());
    controller.refreshOcrLanguages();
    QCOMPARE(controller.availableOcrLanguages(), (QStringList{"eng", "heb"}));
    QImage source(480, 320, QImage::Format_ARGB32); source.fill(Qt::white);
    QGuiApplication::clipboard()->setImage(source);
    controller.loadClipboard();
    QGuiApplication::clipboard()->setText("unchanged");
    controller.recognizeText(QRectF(100, 100, 200, 100));
    QVERIFY(controller.ocrBusy());
    QTRY_VERIFY(!controller.ocrBusy());
    QCOMPARE(controller.ocrWords().size(), 2);
    QCOMPARE(controller.ocrWords()[0].toMap()["text"].toString(), QString("eng+heb"));
    QCOMPARE(controller.ocrWords()[0].toMap()["x"].toInt(), 110);
    QCOMPARE(QGuiApplication::clipboard()->text(), QString("unchanged"));
    controller.recognizeText();
    controller.dismissOcr();
    QTest::qWait(180);
    QVERIFY(!controller.ocrBusy());
    QVERIFY(controller.ocrWords().isEmpty());
    controller.recognizeText();
    controller.resizeImage(240, 160); // A stale result must not overlay a changed document.
    QTest::qWait(180);
    QVERIFY(controller.ocrWords().isEmpty());
    qputenv("SHOTTER_OCR_STUB_MODE", "fail");
    controller.recognizeText();
    QTRY_VERIFY(!controller.ocrBusy());
    QVERIFY(controller.ocrWords().isEmpty());
    QVERIFY(controller.status().contains("failed"));
    QCOMPARE(QGuiApplication::clipboard()->text(), QString("unchanged"));
    controller.setOcrLanguages({"eng"});
}

void ImageOpsTest::editorUsesQuarterOfLogicalOutput_data()
{
    QTest::addColumn<QSize>("output");
    QTest::addColumn<QSize>("editor");
    QTest::newRow("1080p") << QSize(1920,1080) << QSize(960,540);
    QTest::newRow("laptop") << QSize(1366,768) << QSize(683,384);
    QTest::newRow("scaled-4k-logical") << QSize(2560,1440) << QSize(1280,720);
    QTest::newRow("portrait") << QSize(1080,1920) << QSize(540,960);
}

void ImageOpsTest::editorUsesQuarterOfLogicalOutput()
{
    QFETCH(QSize, output);
    QFETCH(QSize, editor);
    QCOMPARE(editorSizeForOutput(output),editor);
}

void ImageOpsTest::reopenRequestsCompositorActiveOutput()
{
    AppController controller;
    QSignalSpy requested(&controller,&AppController::editorScreenRequested);
    controller.reopenEditor();
    QCOMPARE(requested.count(),1);
    QVERIFY(requested.first().first().toString().isEmpty());
}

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

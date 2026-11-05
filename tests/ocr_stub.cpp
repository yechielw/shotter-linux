#include <QCoreApplication>
#include <QTextStream>
#include <QTimer>
#include <QImage>

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    const auto args = app.arguments();
    if (args.contains("--raw")) {
        const QImage input(args.last());
        if (input.isNull()) return 1;
        QTextStream(stdout) << "qr-region:" << input.width() << "x" << input.height() << "\n";
        return 0;
    }
    if (args.contains("--list-langs")) {
        QTextStream(stdout) << "List of available languages (3):\neng\nheb\nosd\n";
        return 0;
    }
    if (args.size() != 6 || args[2] != "stdout" || args[3] != "-l" || args[5] != "tsv") return 1;
    QTimer::singleShot(100, &app, [&] {
        if (qEnvironmentVariable("SHOTTER_OCR_STUB_MODE") == "fail") {
            QTextStream(stderr) << "Missing traineddata";
            app.exit(1);
            return;
        }
        const QImage input(args[1]);
        const QString text = qEnvironmentVariable("SHOTTER_OCR_STUB_MODE") == "dimensions"
            ? QString("input:%1x%2").arg(input.width()).arg(input.height()) : args[4];
        QTextStream(stdout) << "5\t1\t1\t1\t1\t1\t10\t12\t40\t20\t95\t" << text << "\n"
                           << "5\t1\t1\t1\t1\t2\t55\t12\t40\t20\t95\tשלום\n";
        app.quit();
    });
    return app.exec();
}

#include <QCoreApplication>
#include <QTextStream>
#include <QTimer>

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    const auto args = app.arguments();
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
        QTextStream(stdout) << "5\t1\t1\t1\t1\t1\t10\t12\t40\t20\t95\t" << args[4] << "\n"
                           << "5\t1\t1\t1\t1\t2\t55\t12\t40\t20\t95\tשלום\n";
        app.quit();
    });
    return app.exec();
}

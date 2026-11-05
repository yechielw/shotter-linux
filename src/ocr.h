#pragma once

#include <QRect>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

// Tesseract's level-5 TSV rows are words, in recognition/reading order.
// Keep that order (including RTL), and translate crops back into image pixels.
inline QVariantList parseOcrTsv(const QByteArray &tsv, const QRect &crop)
{
    QVariantList words;
    for (const auto &row : QString::fromUtf8(tsv).split('\n')) {
        const auto fields = row.split('\t');
        if (fields.size() < 12 || fields[0] != "5") continue;
        bool valid[5];
        const int x = fields[6].toInt(&valid[0]), y = fields[7].toInt(&valid[1]);
        const int w = fields[8].toInt(&valid[2]), h = fields[9].toInt(&valid[3]);
        const double confidence = fields[10].toDouble(&valid[4]);
        if (!valid[0] || !valid[1] || !valid[2] || !valid[3] || !valid[4]
            || !(confidence >= 0) || x < 0 || y < 0 || w <= 0 || h <= 0
            || x >= crop.width() || y >= crop.height()) continue;
        const QString text = fields.mid(11).join('\t').trimmed();
        if (text.isEmpty()) continue;
        words.append(QVariantMap{{"text", text}, {"x", x + crop.x()}, {"y", y + crop.y()},
            {"width", qMin(w, crop.width() - x)}, {"height", qMin(h, crop.height() - y)},
            {"line", fields.mid(1, 4).join(':')}});
    }
    return words;
}

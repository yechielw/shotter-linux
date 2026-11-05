#pragma once

#include <QSize>
#include <algorithm>

// QScreen sizes are logical pixels, including on mixed-DPI desktops.
inline QSize editorSizeForOutput(const QSize &output)
{
    return {std::max(1, output.width() / 2), std::max(1, output.height() / 2)};
}

cmake_minimum_required(VERSION 3.24)

project(shotter VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.7 REQUIRED COMPONENTS Core Gui Quick QuickControls2 DBus Svg Widgets)
find_package(LayerShellQt REQUIRED)

qt_standard_project_setup(REQUIRES 6.7)

qt_add_executable(shotter
    src/main.cpp
    src/appcontroller.cpp
    src/appcontroller.h
)

qt_add_qml_module(shotter
    URI Shotter
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/AnnotationCanvas.qml
        qml/CaptureOverlay.qml
        qml/PinWindow.qml
        qml/ScrollingPanel.qml
        qml/SettingsWindow.qml
        qml/ThumbnailWindow.qml
        qml/components/ShotterButton.qml
        qml/components/ShotterMenu.qml
        qml/components/ShotterMenuItem.qml
        qml/components/ToolbarIcon.qml
        qml/components/ToolButton.qml
        qml/components/Toast.qml
    RESOURCES
        qml/assets/icons/append@2x.png
        qml/assets/icons/arrow@2x.png
        qml/assets/icons/back@2x.png
        qml/assets/icons/close@2x.png
        qml/assets/icons/copy@2x.png
        qml/assets/icons/counter@2x.png
        qml/assets/icons/edit@2x.png
        qml/assets/icons/ellipse@2x.png
        qml/assets/icons/erase@2x.png
        qml/assets/icons/filled@2x.png
        qml/assets/icons/freehand@2x.png
        qml/assets/icons/highlight@2x.png
        qml/assets/icons/line@2x.png
        qml/assets/icons/magnifier@2x.png
        qml/assets/icons/menu@2x.png
        qml/assets/icons/more@2x.png
        qml/assets/icons/ocr@2x.png
        qml/assets/icons/outline@2x.png
        qml/assets/icons/pin@2x.png
        qml/assets/icons/pixelate@2x.png
        qml/assets/icons/pref-about@2x.png
        qml/assets/icons/pref-advanced@2x.png
        qml/assets/icons/pref-general@2x.png
        qml/assets/icons/pref-hotkeys@2x.png
        qml/assets/icons/pref-upload@2x.png
        qml/assets/icons/preview-grip@2x.png
        qml/assets/icons/rect@2x.png
        qml/assets/icons/ruler@2x.png
        qml/assets/icons/save@2x.png
        qml/assets/icons/select@2x.png
        qml/assets/icons/sketch@2x.png
        qml/assets/icons/spotlight@2x.png
        qml/assets/icons/text@2x.png
        qml/assets/icons/translucent@2x.png
        qml/assets/icons/upload@2x.png
)

target_link_libraries(shotter PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::DBus
    Qt6::Svg
    Qt6::Widgets
    LayerShellQt::Interface
)

install(TARGETS shotter RUNTIME DESTINATION bin)
install(FILES data/cc.shotter.Shotter.desktop DESTINATION share/applications)
install(FILES data/cc.shotter.Shotter.metainfo.xml DESTINATION share/metainfo)

include(CTest)
if(BUILD_TESTING)
    find_package(Qt6 REQUIRED COMPONENTS Test)
    qt_add_executable(imageops-test
        tests/imageops_test.cpp
        src/appcontroller.cpp
        src/appcontroller.h
    )
    target_include_directories(imageops-test PRIVATE src)
    target_link_libraries(imageops-test PRIVATE
        Qt6::Core Qt6::Gui Qt6::Quick Qt6::DBus Qt6::Widgets Qt6::Test LayerShellQt::Interface
    )
    add_test(NAME imageops COMMAND imageops-test -platform offscreen)
endif()

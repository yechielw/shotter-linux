cmake_minimum_required(VERSION 3.24)

project(shotter VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.7 REQUIRED COMPONENTS Core Gui Quick QuickControls2 DBus Svg Widgets PrintSupport)
find_package(LayerShellQt REQUIRED)

qt_standard_project_setup(REQUIRES 6.7)

qt_add_executable(shotter
    src/main.cpp
    src/editorplacement.h
    src/commandserver.cpp
    src/commandserver.h
    src/appcontroller.cpp
    src/appcontroller.h
)

qt_add_qml_module(shotter
    URI Shotter
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/AnnotationCanvas.qml
        qml/OcrOverlay.qml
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
    Qt6::PrintSupport
    LayerShellQt::Interface
)

install(TARGETS shotter RUNTIME DESTINATION bin)
install(FILES data/cc.shotter.Shotter.desktop DESTINATION share/applications)
install(FILES data/cc.shotter.Shotter.metainfo.xml DESTINATION share/metainfo)

include(CTest)
if(BUILD_TESTING)
    find_package(Qt6 REQUIRED COMPONENTS Test QuickTest)
    qt_add_executable(ocr-stub tests/ocr_stub.cpp)
    target_link_libraries(ocr-stub PRIVATE Qt6::Core Qt6::Gui)
    qt_add_executable(imageops-test
        tests/imageops_test.cpp
        src/appcontroller.cpp
        src/appcontroller.h
    )
    target_include_directories(imageops-test PRIVATE src)
    target_link_libraries(imageops-test PRIVATE
        Qt6::Core Qt6::Gui Qt6::Quick Qt6::DBus Qt6::Widgets Qt6::PrintSupport Qt6::Test LayerShellQt::Interface
    )
    add_test(NAME imageops COMMAND imageops-test -platform offscreen)
    set_tests_properties(imageops PROPERTIES ENVIRONMENT "XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/imageops-config;SHOTTER_OCR_STUB=$<TARGET_FILE:ocr-stub>")
    qt_add_executable(editor-test tests/editor_setup.cpp src/appcontroller.cpp src/appcontroller.h)
    target_include_directories(editor-test PRIVATE src)
    target_link_libraries(editor-test PRIVATE Qt6::Core Qt6::Gui Qt6::Quick Qt6::QuickControls2 Qt6::QuickTest Qt6::DBus Qt6::Widgets Qt6::PrintSupport Qt6::Test LayerShellQt::Interface)
    add_test(NAME editor COMMAND editor-test -platform offscreen -input ${CMAKE_CURRENT_SOURCE_DIR}/tests/qml)
    set_tests_properties(editor PROPERTIES ENVIRONMENT "QT_QUICK_BACKEND=software;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/editor-config;SHOTTER_OCR_STUB=$<TARGET_FILE:ocr-stub>")
    find_program(DBUS_RUN_SESSION dbus-run-session)
    if(DBUS_RUN_SESSION)
        qt_add_executable(cli-test tests/cli_test.cpp)
        target_link_libraries(cli-test PRIVATE Qt6::Core Qt6::DBus Qt6::Test)
        add_test(NAME cli COMMAND ${DBUS_RUN_SESSION} --config-file=${CMAKE_CURRENT_SOURCE_DIR}/tests/session.conf -- $<TARGET_FILE:cli-test>)
        set_tests_properties(cli PROPERTIES ENVIRONMENT "SHOTTER_BINARY=$<TARGET_FILE:shotter>;QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/cli-config")
    endif()
endif()

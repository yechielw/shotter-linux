import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"

Window {
    id: root
    width: 720
    height: 570
    minimumWidth: 650
    minimumHeight: 500
    title: "Shotter Settings"
    color: "#f8f8f8"
    onClosing: close => { close.accepted=false; controller.settingsVisible=false }

    property int tab: 0
    property var tabs: [
        {label:"General", icon:"pref-general"}, {label:"Hotkeys", icon:"pref-hotkeys"}, {label:"Uploading", icon:"pref-upload"}, {label:"Advanced", icon:"pref-advanced"}, {label:"About", icon:"pref-about"}
    ]

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 104; color: "#fcfcfc"; border.color: "#16000000"
            Row {
                anchors.centerIn: parent; spacing: 22
                Repeater {
                    model: root.tabs
                    Item {
                        required property var modelData
                        required property int index
                        width: 78; height: 78
                        Column {
                            anchors.centerIn: parent; spacing: 4
                            ToolbarIcon { anchors.horizontalCenter: parent.horizontalCenter; width:30; height:30; iconSize:30; name:modelData.icon; iconColor:root.tab===index ? "#ff0c01" : "#687078" }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; font.pixelSize: 13; color: root.tab===index ? "#ff0c01" : "#73777a" }
                        }
                        Rectangle { anchors.fill: parent; radius: 10; z:-1; color: root.tab===index ? "#fff0ee" : "transparent" }
                        MouseArea { anchors.fill: parent; onClicked: root.tab=index }
                    }
                }
            }
        }

        StackLayout {
            currentIndex: root.tab
            Layout.fillWidth: true; Layout.fillHeight: true

            Flickable {
                contentHeight: generalColumn.implicitHeight+48; clip:true
                ColumnLayout {
                    id: generalColumn
                    x: 56; y: 28; width: parent.width-112; spacing: 14
                    Text { text:"Capture & Export"; font.pixelSize:18; font.weight:Font.DemiBold }
                    CheckBox { text:"Show a quick thumbnail after Area Capture"; checked:controller.thumbnailAfterArea; onToggled:controller.setSetting("capture/thumbnailAfterArea",checked) }
                    CheckBox { text:"Copy image automatically after capture"; checked:controller.setting("capture/autoCopy",false); onToggled:controller.setSetting("capture/autoCopy",checked) }
                    CheckBox { text:"Save image automatically after capture"; checked:controller.setting("capture/autoSave",false); onToggled:controller.setSetting("capture/autoSave",checked) }
                    CheckBox { text:"Keep editor open after Copy or Save"; checked:controller.setting("editor/keepOpenAfterExport",false); onToggled:controller.setSetting("editor/keepOpenAfterExport",checked) }
                    Rectangle { Layout.fillWidth:true; height:1; color:"#ddd" }
                    Text { text:"Default screenshot folder"; font.pixelSize:14; font.weight:Font.Medium }
                    RowLayout {
                        Layout.fillWidth:true
                        TextField { text:controller.defaultFolder; Layout.fillWidth:true; onEditingFinished:controller.setSetting("save/folder",text) }
                        Button { text:"Choose…"; onClicked:controller.saveAs() }
                    }
                    RowLayout {
                        Text { text:"JPEG / WebP quality" }
                        Slider { id: qualitySlider; from:20; to:100; value:controller.setting("save/quality",92); Layout.fillWidth:true; onMoved:controller.setSetting("save/quality",Math.round(value)) }
                        Text { text:Math.round(qualitySlider.value)+"%" }
                    }
                }
            }

            Flickable {
                contentHeight: hotkeyColumn.implicitHeight+48; clip:true
                ColumnLayout {
                    id: hotkeyColumn
                    x: 56; y: 28; width: parent.width-112; spacing: 13
                    Text { text:"Global Wayland Shortcuts"; font.pixelSize:18; font.weight:Font.DemiBold }
                    Text { Layout.fillWidth:true; wrapMode:Text.WordWrap; color:"#60676c"; text:"Wayland deliberately prevents applications from grabbing keys. Shotter exposes stable command actions; bind these in your compositor, or through the desktop’s Global Shortcuts portal." }
                    Repeater {
                        model: [
                            ["Fullscreen screenshot","shotter --capture-screen","F12"],
                            ["Area screenshot","shotter --capture-area","Ctrl+Shift+4"],
                            ["Repeat area screenshot","shotter --repeat-area",""],
                            ["Any window screenshot","shotter --capture-window",""],
                            ["Recognize text / QR","shotter --ocr",""]
                        ]
                        RowLayout {
                            required property var modelData
                            Layout.fillWidth:true
                            Text { text:modelData[0]; Layout.preferredWidth:190 }
                            TextField { text:modelData[2]; placeholderText:"Record Shortcut"; Layout.preferredWidth:170 }
                            Label { text:modelData[1]; color:"#8b8e91"; font.pixelSize:11; Layout.fillWidth:true; elide:Text.ElideMiddle }
                        }
                    }
                    Rectangle { Layout.fillWidth:true; height:1; color:"#ddd" }
                    Text { text:"Backend: "+controller.captureBackend; color:"#69747b" }
                }
            }

            Flickable {
                contentHeight: uploadColumn.implicitHeight+48; clip:true
                ColumnLayout {
                    id: uploadColumn
                    x: 56; y: 28; width: parent.width-112; spacing: 11
                    Text { text:"S3-compatible Upload & Link Sharing"; font.pixelSize:18; font.weight:Font.DemiBold }
                    Text { text:"Works with AWS, Cloudflare R2, Backblaze, MinIO, Yandex and compatible services."; color:"#69747b" }
                    Label { text:"Endpoint URL" }
                    TextField { id:endpoint; Layout.fillWidth:true; text:controller.setting("upload/endpoint",""); placeholderText:"https://s3.example.com" }
                    RowLayout {
                        Layout.fillWidth:true
                        ColumnLayout {
                            Layout.fillWidth:true
                            Label{text:"Bucket"}
                            TextField{id:bucket;Layout.fillWidth:true;text:controller.setting("upload/bucket","")}
                        }
                        ColumnLayout {
                            Layout.fillWidth:true
                            Label{text:"Region"}
                            TextField{id:region;Layout.fillWidth:true;text:controller.setting("upload/region","us-east-1")}
                        }
                    }
                    Label { text:"Access key" }
                    TextField { id:access; Layout.fillWidth:true; text:controller.setting("upload/accessKey","") }
                    Label { text:"Secret key" }
                    TextField { id:secret; Layout.fillWidth:true; echoMode:TextInput.Password; text:controller.setting("upload/secretKey","") }
                    Text { Layout.fillWidth:true; wrapMode:Text.WordWrap; color:"#a05c00"; font.pixelSize:12; text:"Credentials are currently stored in your user settings file. Use a restricted upload-only key." }
                    ShotterButton { Layout.alignment:Qt.AlignRight; text:"Save Configuration"; onClicked:{ controller.setSetting("upload/endpoint",endpoint.text);controller.setSetting("upload/bucket",bucket.text);controller.setSetting("upload/region",region.text);controller.setSetting("upload/accessKey",access.text);controller.setSetting("upload/secretKey",secret.text) } }
                }
            }

            Flickable {
                contentHeight: advancedColumn.implicitHeight+48; clip:true
                ColumnLayout {
                    id: advancedColumn
                    x:56; y:28; width:parent.width-112; spacing:14
                    Text { text:"Precision & OCR"; font.pixelSize:18; font.weight:Font.DemiBold }
                    RowLayout {
                        Text{text:"OCR language";Layout.preferredWidth:180}
                        ComboBox { model:["eng","deu","fra","spa","heb","ara","chi_sim"]; currentIndex:Math.max(0,model.indexOf(controller.setting("ocr/language","eng"))); onActivated:controller.setSetting("ocr/language",currentText) }
                    }
                    RowLayout {
                        Text{text:"Copied color format";Layout.preferredWidth:180}
                        ComboBox { model:["HEX","RGB","HSL"]; currentIndex:Math.max(0,model.indexOf(controller.setting("color/format","HEX"))); onActivated:controller.setSetting("color/format",currentText) }
                    }
                    CheckBox { text:"Include pointer in captures when supported"; checked:controller.setting("capture/cursor",false); onToggled:controller.setSetting("capture/cursor",checked) }
                    CheckBox { text:"Prefer 100% zoom when the image fits"; checked:controller.setting("editor/prefer100",true); onToggled:controller.setSetting("editor/prefer100",checked) }
                    CheckBox { text:"Enable object snapping"; checked:controller.setting("editor/snapping",true); onToggled:controller.setSetting("editor/snapping",checked) }
                    Rectangle { Layout.fillWidth:true; height:1; color:"#ddd" }
                    Text { text:"Scrolling capture"; font.pixelSize:14; font.weight:Font.Medium }
                    RowLayout {
                        Text{text:"Maximum stitched height";Layout.preferredWidth:180}
                        SpinBox { from:2000;to:400000;stepSize:1000;value:controller.setting("scroll/maxHeight",20000);onValueModified:controller.setSetting("scroll/maxHeight",value) }
                        Text{text:"px"}
                    }
                }
            }

            ColumnLayout {
                spacing:12
                Item { Layout.fillHeight:true }
                Rectangle { Layout.alignment:Qt.AlignHCenter; width:72;height:72;radius:19;color:"#23465e"; Text{anchors.centerIn:parent;text:"S";color:"white";font.pixelSize:46;font.bold:true} }
                Text { Layout.alignment:Qt.AlignHCenter; text:"Shotter for Linux"; font.pixelSize:22; font.weight:Font.DemiBold }
                Text { Layout.alignment:Qt.AlignHCenter; text:"Version 0.1.0 • Native Qt 6 / Wayland"; color:"#737a80" }
                Text { Layout.alignment:Qt.AlignHCenter; Layout.maximumWidth:470; horizontalAlignment:Text.AlignHCenter; wrapMode:Text.WordWrap; text:"Built for people who care about pixels. Capture uses Wayland screencopy or the secure desktop portal; selection and pin surfaces use wlr-layer-shell."; color:"#59636a" }
                Item { Layout.fillHeight:true }
            }
        }
    }
}

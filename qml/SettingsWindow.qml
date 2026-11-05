import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"

ApplicationWindow {
    id: root
    width: 640
    height: 500
    minimumWidth: 560
    minimumHeight: 420
    maximumWidth: 680
    maximumHeight: 560
    font.pixelSize: 12
    palette.highlight: "#44677e"
    palette.button: "#f7f7f7"
    title: "Shotter Settings"
    color: "#f8f8f8"
    onClosing: close => { close.accepted=false; controller.settingsVisible=false }

    property int tab: 0
    function languageName(code) {
        const names = {eng:"English", heb:"Hebrew", ara:"Arabic", deu:"German", fra:"French",
            spa:"Spanish", ita:"Italian", por:"Portuguese", rus:"Russian", ukr:"Ukrainian",
            chi_sim:"Chinese (simplified)", chi_tra:"Chinese (traditional)", jpn:"Japanese",
            kor:"Korean", nld:"Dutch", pol:"Polish", tur:"Turkish", hin:"Hindi", fas:"Persian"}
        return names[code] || code
    }
    component PreferenceLabel: Text { font.pixelSize: 12; color: "#30383d" }
    component PreferenceCheckBox: CheckBox {
        implicitHeight: 26
        spacing: 8
        font.pixelSize: 12
        indicator: Rectangle {
            x: 0; y: (parent.height-height)/2
            width: 15; height: 15; radius: 3
            color: parent.checked ? "#44677e" : "#ffffff"
            border.color: parent.checked ? "#44677e" : "#aeb5ba"
            PreferenceLabel { anchors.centerIn: parent; text: "✓"; font.pixelSize: 12; color: "white"; visible: parent.parent.checked }
        }
    }
    property var tabs: [
        {label:"General", icon:"pref-general"}, {label:"Hotkeys", icon:"pref-hotkeys"}, {label:"Uploading", icon:"pref-upload"}, {label:"Advanced", icon:"pref-advanced"}, {label:"About", icon:"pref-about"}
    ]

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 68; color: "#fcfcfc"; border.color: "#16000000"
            Row {
                anchors.centerIn: parent; spacing: 4
                Repeater {
                    model: root.tabs
                    Item {
                        required property var modelData
                        required property int index
                        width: 80; height: 66
                        Column {
                            anchors.centerIn: parent; spacing: 4
                            ToolbarIcon { anchors.horizontalCenter: parent.horizontalCenter; width:22; height:22; iconSize:22; name:modelData.icon; iconColor:root.tab===index ? "#29495b" : "#687078" }
                            PreferenceLabel { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; font.pixelSize: 11; color: root.tab===index ? "#29495b" : "#73777a" }
                        }
                        Rectangle { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: 44; height: 2; color: "#44677e"; visible: root.tab===index }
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
                ScrollBar.vertical: ScrollBar {}
                ColumnLayout {
                    id: generalColumn
                    x: 28; y: 22; width: parent.width-56; spacing: 10
                    PreferenceLabel { text:"Capture & Export"; font.pixelSize:14; font.weight:Font.DemiBold }
                    PreferenceCheckBox { text:"Show a quick thumbnail after Area Capture"; checked:controller.thumbnailAfterArea; onToggled:controller.setSetting("capture/thumbnailAfterArea",checked) }
                    PreferenceCheckBox { text:"Copy image automatically after capture"; checked:controller.setting("capture/autoCopy",false); onToggled:controller.setSetting("capture/autoCopy",checked) }
                    PreferenceCheckBox { text:"Save image automatically after capture"; checked:controller.setting("capture/autoSave",false); onToggled:controller.setSetting("capture/autoSave",checked) }
                    PreferenceCheckBox { text:"Keep editor open after Copy or Save"; checked:controller.setting("editor/keepOpenAfterExport",false); onToggled:controller.setSetting("editor/keepOpenAfterExport",checked) }
                    Rectangle { Layout.fillWidth:true; height:1; color:"#ddd" }
                    PreferenceLabel { text:"Default screenshot folder"; font.pixelSize:14; font.weight:Font.Medium }
                    RowLayout {
                        Layout.fillWidth:true
                        TextField { text:controller.defaultFolder; Layout.fillWidth:true; onEditingFinished:controller.setSetting("save/folder",text) }
                        Button { text:"Choose…"; onClicked:controller.saveAs() }
                    }
                    RowLayout {
                        PreferenceLabel { text:"JPEG / WebP quality" }
                        Slider { id: qualitySlider; from:20; to:100; value:controller.setting("save/quality",92); Layout.fillWidth:true; onMoved:controller.setSetting("save/quality",Math.round(value)) }
                        PreferenceLabel { text:Math.round(qualitySlider.value)+"%" }
                    }
                }
            }

            Flickable {
                contentHeight: hotkeyColumn.implicitHeight+48; clip:true
                ScrollBar.vertical: ScrollBar {}
                ColumnLayout {
                    id: hotkeyColumn
                    x: 28; y: 22; width: parent.width-56; spacing: 10
                    PreferenceLabel { text:"Global Wayland Shortcuts"; font.pixelSize:14; font.weight:Font.DemiBold }
                    PreferenceLabel { Layout.fillWidth:true; wrapMode:Text.WordWrap; color:"#60676c"; text:"Wayland deliberately prevents applications from grabbing keys. Shotter exposes stable command actions; bind these in your compositor, or through the desktop’s Global Shortcuts portal." }
                    Repeater {
                        model: [
                            ["Fullscreen screenshot","shotter --capture-screen","F12"],
                            ["Area screenshot","shotter --capture-area","Ctrl+Shift+4"],
                            ["Repeat area screenshot","shotter --repeat-area",""],
                            ["Any window screenshot","shotter --capture-window",""],
                            ["Recognize text","shotter --ocr",""],
                            ["Recognize QR","shotter --qr",""],
                            ["Scrolling capture","shotter --scrolling-capture",""],
                            ["Delayed screenshot","shotter --capture-delayed",""],
                            ["Reopen editor","shotter --reopen",""],
                            ["Close editor","shotter --close",""],
                            ["All editor actions","shotter --list-actions",""]
                        ]
                        RowLayout {
                            required property var modelData
                            Layout.fillWidth:true
                            PreferenceLabel { text:modelData[0]; Layout.preferredWidth:160; font.pixelSize:12 }
                            TextField { text:modelData[1]; readOnly:true; selectByMouse:true; font.pixelSize:12; Layout.fillWidth:true }
                            Button { text:"Copy"; onClicked:controller.copyText(modelData[1]) }
                        }
                    }
                    Rectangle { Layout.fillWidth:true; height:1; color:"#ddd" }
                    PreferenceLabel { text:"Backend: "+controller.captureBackend; color:"#69747b" }
                }
            }

            Flickable {
                contentHeight: uploadColumn.implicitHeight+48; clip:true
                ScrollBar.vertical: ScrollBar {}
                ColumnLayout {
                    id: uploadColumn
                    x: 28; y: 22; width: parent.width-56; spacing: 8
                    PreferenceLabel { text:"S3-compatible Upload & Link Sharing"; font.pixelSize:14; font.weight:Font.DemiBold }
                    PreferenceLabel { Layout.fillWidth:true; wrapMode:Text.WordWrap; text:"Works with AWS, Cloudflare R2, Backblaze, MinIO, Yandex and compatible services."; color:"#69747b" }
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
                    PreferenceLabel { Layout.fillWidth:true; wrapMode:Text.WordWrap; color:"#a05c00"; font.pixelSize:12; text:"Credentials are currently stored in your user settings file. Use a restricted upload-only key." }
                    Button { Layout.alignment:Qt.AlignRight; text:"Save Configuration"; onClicked:{ controller.setSetting("upload/endpoint",endpoint.text);controller.setSetting("upload/bucket",bucket.text);controller.setSetting("upload/region",region.text);controller.setSetting("upload/accessKey",access.text);controller.setSetting("upload/secretKey",secret.text) } }
                }
            }

            Flickable {
                contentHeight: advancedColumn.implicitHeight+48; clip:true
                ScrollBar.vertical: ScrollBar {}
                ColumnLayout {
                    id: advancedColumn
                    x:28; y:22; width:parent.width-56; spacing:10
                    PreferenceLabel { text:"Precision & OCR"; font.pixelSize:14; font.weight:Font.DemiBold }
                    RowLayout {
                        Layout.fillWidth: true
                        PreferenceLabel { text:"OCR languages"; Layout.preferredWidth:160; font.pixelSize:12 }
                        Button {
                            id: languageButton
                            objectName: "ocrLanguageButton"
                            Layout.fillWidth: true
                            text: controller.ocrLanguages.map(code => root.languageName(code)).join(", ") + "  ▾"
                            contentItem: PreferenceLabel { text: languageButton.text; font: languageButton.font; color:"#343b40"; elide:Text.ElideRight; verticalAlignment:Text.AlignVCenter }
                            onClicked: languagePopup.open()
                            Popup {
                                id: languagePopup
                                objectName: "ocrLanguagePopup"
                                y: parent.height + 4
                                width: Math.min(340, root.width - 64); height: 290
                                padding: 10
                                onAboutToShow: { languageSearch.text = ""; controller.refreshOcrLanguages() }
                                onOpened: languageSearch.forceActiveFocus()
                                background: Rectangle { color:"#fcfcfc"; border.color:"#c6ccd0"; radius:6 }
                                ColumnLayout {
                                    anchors.fill: parent; spacing:6
                                    TextField { id:languageSearch; Layout.fillWidth:true; placeholderText:"Search languages…"; selectByMouse:true }
                                    ListView {
                                        Layout.fillWidth:true; Layout.fillHeight:true; clip:true
                                        model: controller.availableOcrLanguages.filter(code => (root.languageName(code) + " " + code).toLowerCase().indexOf(languageSearch.text.toLowerCase()) >= 0)
                                        ScrollBar.vertical: ScrollBar {}
                                        delegate: PreferenceCheckBox {
                                            required property string modelData
                                            objectName: "ocrLanguage-" + modelData
                                            width: ListView.view.width - 12
                                            text: root.languageName(modelData) + "  (" + modelData + ")"
                                            checked: controller.ocrLanguages.indexOf(modelData) >= 0
                                            enabled: !checked || controller.ocrLanguages.length > 1
                                            onToggled: {
                                                let selected = controller.ocrLanguages.slice()
                                                if (checked && selected.indexOf(modelData) < 0) selected.push(modelData)
                                                else if (!checked) selected = selected.filter(code => code !== modelData)
                                                controller.ocrLanguages = selected
                                            }
                                        }
                                    }
                                    PreferenceLabel {
                                        Layout.fillWidth:true; wrapMode:Text.WordWrap; font.pixelSize:11; color:"#69747b"
                                        text: controller.availableOcrLanguages.length ? "Select all languages used in your screenshots." : "No language data found. Install Tesseract language packs."
                                    }
                                    Button { Layout.alignment:Qt.AlignRight; text:"Done"; onClicked:languagePopup.close() }
                                }
                            }
                        }
                    }
                    RowLayout {
                        PreferenceLabel{text:"Copied color format";Layout.preferredWidth:160}
                        ComboBox { model:["HEX","RGB","HSL"]; currentIndex:Math.max(0,model.indexOf(controller.setting("color/format","HEX"))); onActivated:controller.setSetting("color/format",currentText) }
                    }
                    PreferenceCheckBox { text:"Include pointer in captures when supported"; checked:controller.setting("capture/cursor",false); onToggled:controller.setSetting("capture/cursor",checked) }
                    PreferenceCheckBox { text:"Prefer 100% zoom when the image fits"; checked:controller.setting("editor/prefer100",true); onToggled:controller.setSetting("editor/prefer100",checked) }
                    PreferenceCheckBox { text:"Enable object snapping"; checked:controller.setting("editor/snapping",true); onToggled:controller.setSetting("editor/snapping",checked) }
                    Rectangle { Layout.fillWidth:true; height:1; color:"#ddd" }
                    PreferenceLabel { text:"Scrolling capture"; font.pixelSize:14; font.weight:Font.Medium }
                    RowLayout {
                        PreferenceLabel{text:"Maximum stitched height";Layout.preferredWidth:160}
                        SpinBox { from:2000;to:400000;stepSize:1000;value:controller.setting("scroll/maxHeight",20000);onValueModified:controller.setSetting("scroll/maxHeight",value) }
                        PreferenceLabel{text:"px"}
                    }
                }
            }

            ColumnLayout {
                spacing:12
                Item { Layout.fillHeight:true }
                Rectangle { Layout.alignment:Qt.AlignHCenter; width:44;height:44;radius:10;color:"#23465e"; PreferenceLabel{anchors.centerIn:parent;text:"S";color:"white";font.pixelSize:28;font.bold:true} }
                PreferenceLabel { Layout.alignment:Qt.AlignHCenter; text:"Shotter for Linux"; font.pixelSize:16; font.weight:Font.DemiBold }
                PreferenceLabel { Layout.alignment:Qt.AlignHCenter; text:"Version 0.1.0 • Native Qt 6 / Wayland"; color:"#737a80" }
                PreferenceLabel { Layout.alignment:Qt.AlignHCenter; Layout.maximumWidth:470; horizontalAlignment:Text.AlignHCenter; wrapMode:Text.WordWrap; text:"Built for people who care about pixels. Capture uses Wayland screencopy or the secure desktop portal; selection and pin surfaces use wlr-layer-shell."; color:"#59636a" }
                Item { Layout.fillHeight:true }
            }
        }
    }
}

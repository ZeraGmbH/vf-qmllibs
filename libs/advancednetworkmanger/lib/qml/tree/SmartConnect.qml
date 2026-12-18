import QtQuick 2.14
import QtQuick.Controls 2.14
import QtQuick.Layouts 1.14
import QtQuick.Controls.Material 2.14
import ZeraTranslation 1.0
import anmsettings 1.0
import "../components"
import ZeraFa 1.0

Dialog {
    id: rootItm
    title: Z.tr("Wifi password") + ": " + backend.ssid
    Binding {
        target: header
        property: 'font.pixelSize'
        value: rootItm.width/55
    }

    font.pixelSize: width/50
    property string device: ""
    property string path: ""
    property bool newCon: true
    property ConnectionRowAdvanced rowObject
    closePolicy: Popup.NoAutoClose

    function init(ssid, device, path, newCon, rowObject) {
        rootItm.newCon = newCon
        rootItm.rowObject = rowObject
        rootItm.path = path
        rootItm.device = device
        if(newCon)
            backend.create()
        else {
            backend.load(path)
            pw.text = backend.password
        }
        backend.conName = ssid
        backend.ssid = ssid
        backend.mode = "CLIENT"
    }
    WirelessConnectionSettingsInterface { id: backend }
    onOpened: pw.forceActiveFocus()
    Column {
        anchors.fill: parent
        RowLayout{
            id: pwInput
            width: parent.width
            Label {
                id: pwLabel
                text: Z.tr("Password:")
            }
            TextField {
                id: pw
                echoMode: pwvisible.active ? TextInput.Normal : TextInput.Password
                Layout.fillWidth: true
                validator: RegularExpressionValidator{ regularExpression: /.{8,}/}
                horizontalAlignment: Text.AlignRight
                Material.accent: {
                    if(!acceptableInput)
                        return Material.Red;
                    return Material.Green;
                }
                Keys.onEscapePressed: {
                    focus = false;
                }
                Keys.onReturnPressed: {
                    backend.password = text;
                    rootItm.accept();
                }
                onEditingFinished: {
                    backend.password = text;
                }
            }
            PasswordPreviewButton { id: pwvisible }
        }
        RowLayout {
            id: devInput
            width: parent.width
            visible: backend.devices.length > 1
            Label {
                id: devLabel
                text: Z.tr("Device:")
            }
            ComboBox {
                id: devBinding
                Layout.fillWidth: true
                model: backend.devices;
                onCurrentIndexChanged: {
                    rootItm.device = backend.getDevicePath(model[currentIndex]);
                }
            }
        }
    }
    onAccepted: {
        backend.saveAndActivate(rootItm.device, rootItm.path);
    }
    onRejected: {
        backend.discard();
        rowObject.cancelConnect();
    }
    standardButtons: Dialog.Ok | Dialog.Cancel
}

/* Copyright (C) 2026 Michal Kosciesza <michal@mkiol.net>
 *
 * This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/.
 */

import QtQuick 2.0
import Sailfish.Silica 1.0

SilicaItem {
    id: root

    property bool opened: false
    property var speechService: null
    readonly property string langId: speechService.lang

    // conf options
    property alias optSttConfirm: confirmTextSwith.checked
    property alias optSttPlayBeep: playBeepTextSwith.checked
    property string optSttModelId: ""

    readonly property string _clientId: "dskeyboard"
    property var _sttModels: [["", "Auto"]]

    height: options.height
    visible: opacity > 0.0
    opacity: opened ? 1.0 : 0.0
    Behavior on opacity { FadeAnimator {} }

    onOpenedChanged: {
        if (opened) {
            updateOpts()
        }
    }

    Component.onCompleted: updateOpts()

    function updateOpts() {
        speechService.getModels(/*STT*/1, langId,
            function(models) {
                var newSttModels = []
                newSttModels.push(["", "Auto"])
                for (var i = 0; i < models.length; ++i) {
                    newSttModels.push([models[i].model_id, models[i].name])
                }
                _sttModels = newSttModels

                speechService.getClientSetting(_clientId, "stt_model_id_" + speechService.lang, /*defaultValue=*/"",
                    function(result) {
                        optSttModelId = result
                        updateSttModelCombo()
                    })
            })
        speechService.getClientSetting(_clientId, "stt_confirm", /*defaultValue=*/true,
            function(result) { optSttConfirm = result })
        speechService.getClientSetting(_clientId, "stt_play_beep", /*defaultValue=*/false,
            function(result) { optSttPlayBeep = result })
    }

    function updateSttModelCombo() {
        var idx = 0;
        for (var i = 0; i < _sttModels.length; ++i) {
            if (_sttModels[i][0] === optSttModelId) {
                idx = i
                break
            }
        }
        sttModelCombo.currentIndex = idx
    }

    Column {
        id: options

        spacing: Theme.paddingSmall

        anchors {
            left: parent.left
            right: parent.right
        }

        SectionHeader {
            text: root.speechService.translate_literal("settings")
        }

        TextSwitch {
            id: confirmTextSwith

            text: root.speechService.translate_literal("confirm_insert")
            automaticCheck: true
            onCheckedChanged: {
                speechService.setClientSetting(root._clientId, "stt_confirm", checked)
            }
        }

        TextSwitch {
            id: playBeepTextSwith

            text: root.speechService.translate_literal("stt_play_beep")
            automaticCheck: true
            onCheckedChanged: {
                speechService.setClientSetting(root._clientId, "stt_play_beep", checked)
            }
        }

        ComboBox {
            id: sttModelCombo

            label: root.speechService.translate_literal("stt_model")
            currentIndex: {
                var models = root._sttModels
                var currentModelId = root.optSttModelId
                for (var i = 0; i < models.length; ++i) {
                    if (models[i][0] === currentModelId) {
                        return i
                    }
                }
                return 0
            }

            menu: ContextMenu {
                Repeater {
                    model: root._sttModels
                    MenuItem {
                        text: modelData[1]
                    }
                }
            }

            onCurrentIndexChanged: {
                var models = root._sttModels
                var modelId = models[currentIndex][0]
                root.optSttModelId = modelId ? modelId : ""
                speechService.setClientSetting(root._clientId, "stt_model_id_" + root.speechService.lang, root.optSttModelId)
            }
        }

        Button {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.speechService.translate_literal("close")
            onClicked: opened = false
        }
    }

//    IconButton {
//        width: Theme.iconSizeMedium; height: Theme.iconSizeMedium
//        anchors {
//            top: parent.top
//            left: parent.left
//        }
//        icon.source: "image://theme/icon-m-cancel?" + (pressed ? Theme.highlightColor : Theme.primaryColor)
//        onClicked: opened = false
//    }
}

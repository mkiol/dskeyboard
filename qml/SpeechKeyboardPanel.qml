/* Copyright (C) 2021-2026 Michal Kosciesza <michal@mkiol.net>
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
    property bool clicked: false
    property string text: ""
    property bool dialogMode: false
    readonly property alias down: mouse.pressed

    // conf options
    property string optSttModelId: ""
    property bool optSttPlayBeep: false

    signal accept()
    signal dismiss()
    signal configureClicked()

    readonly property bool _active: highlighted
    readonly property color _pColor: _active ? Theme.highlightColor : Theme.primaryColor
    readonly property color _sColor: _active ? Theme.secondaryHighlightColor : Theme.secondaryColor
    readonly property bool _empty: text.length === 0
    readonly property string _textPlaceholder: {
        if (root.speechService.invalidVersion) return qsTr("Installed %1 is too old!").arg("Speech Note")
        if (root.speechService.taskState === 2) {
            if (root.speechService.state === 5 && root.speechService.micInUse) {
                return root.speechService.translate_literal("keep_talking")
            }
            return root.speechService.translate_literal("decoding")
        }
        if (root.speechService.taskState === 3) return root.speechService.translate_literal("initializing")
        if (root.speechService.state > 3 && root.speechService.state < 8 && !root.speechService.anotherAppConnected) {
            return root.speechService.translate_literal("say_smth")
        }
        return root.speechService.translate_literal("click_say_smth")
    }
    readonly property string _textPlaceholderActive: {
        if (!root.speechService.connected) return qsTr("Starting...")
        if (root.speechService.invalidVersion) return qsTr("Installed %1 is too old!").arg("Speech Note")
        if (root.speechService.configured) {
            if (root.speechService.taskState === 2) return root.speechService.translate_literal("decoding")
            if (root.speechService.taskState === 3) return root.speechService.translate_literal("initializing")
            if (root.speechService.taskState === 6) return root.speechService.translate_literal("cancelling")
            if (root.speechService.busy) return root.speechService.translate_literal("busy_stt")
            if (root.speechService.lang.length > 0) return _textPlaceholder
        }
        return root.speechService.translate_literal("lang_not_conf")
    }
    readonly property bool _configurable: !_off && root.speechService.taskState !== 2 && root.speechService.taskState !== 2 && !root.speechService.listening
    readonly property bool _off: !root.speechService.configured || root.speechService.invalidVersion || !root.speechService.connected || root.speechService.lang.length === 0
    readonly property double _buttonSize: Math.min(intermediateLabel.height + 2 * Theme.paddingLarge, Theme.itemSizeExtraSmall)

    height: row.height
    highlighted: mouse.pressed || root.speechService.busy || root._off
    visible: opacity > 0.0
    opacity: opened ? 1.0 : 0.0
    Behavior on opacity { FadeAnimator {} }

    Row {
        id: row

        height: intermediateLabel.height + 2 * Theme.paddingLarge
        spacing: Theme.paddingSmall

        anchors {
            topMargin: Theme.paddingLarge
            top: parent.top
            leftMargin: Theme.paddingSmall
            left: parent.left
            rightMargin: root.dialogMode || root._configurable ? Theme.paddingSmall : Theme.horizontalPageMargin
            right: parent.right
        }

        Item {
            id: indicatorWrapper

            width: indicator.width
            height: indicator.height

            SpeechKeyboardSpeechIndicator {
                id: indicator

                width: Theme.itemSizeSmall
                color: root._pColor

                // 0 - no speech
                // 1 - speech detected
                // 2 - speech decoding
                // 3 - speech initializing
                // 4 - playing speech
                // 5 - speech paused
                // 6 - cancelling
                status: root.speechService.taskState

                off: root._off
                visible: opacity > 0.0
                opacity: busyIndicator.running ? 0.0 : 1.0
                Behavior on opacity { FadeAnimator {} }

            }

            BusyIndicator {
                id: busyIndicator

                size: BusyIndicatorSize.Medium
                anchors.centerIn: indicator
                running: root.speechService.busy
                _forceAnimation: true
            }
        }

        Label {
            id: intermediateLabel

            text: {
                if (root._empty) return root._active ?
                                     root._textPlaceholderActive :
                                     root._textPlaceholder
                return root.text
            }
            wrapMode: root._empty ? Text.NoWrap : Text.WordWrap
            truncationMode: _empty ? TruncationMode.Fade : TruncationMode.None
            color: root._empty ? root._sColor : root._pColor
            font.italic: root._empty
            width: parent.width - indicator.width -
                   (root.dialogMode ? 2 * (root._buttonSize + Theme.paddingSmall) : 0)
            Behavior on width { NumberAnimation { duration: 50 } }
        }

        Row {
            height: root._buttonSize
            anchors.verticalCenter: indicatorWrapper.verticalCenter
            opacity: root.dialogMode ? 1.0 : 0.0
            Behavior on opacity { FadeAnimator {} }
            visible: opacity > 0.0

            IconButton {
                width: root._buttonSize; height: root._buttonSize
                icon {
                    width: root._buttonSize * 0.8; height: root._buttonSize * 0.8
                    source: "image://theme/icon-m-accept?" + (pressed ? Theme.highlightColor : Theme.primaryColor)
                }
                onClicked: {
                    root.accept()
                    text = ""
                    dialogMode = false
                }
            }

            IconButton {
                width: root._buttonSize; height: root._buttonSize
                icon {
                    width: root._buttonSize * 0.8; height: root._buttonSize * 0.8
                    source: "image://theme/icon-m-dismiss?" + (pressed ? Theme.highlightColor : Theme.primaryColor)
                }
                onClicked: {
                    text = ""
                    dialogMode = false
                    root.dismiss()
                }
            }
        }
    }

    MouseArea {
        id: mouse

        enabled: !root.speechService.busy && !root._off && !root.dialogMode
        anchors {
            top: parent.top
            bottom: parent.bottom
            left: parent.left
            rightMargin: root._configurable ? Theme.iconSizeMedium : 0
            right: parent.right
        }
        onClicked: {
            root.clicked = root.speechService.connected && !root.speechService.listening
            root.text = ""
            root.dialogMode = false

            if (root.speechService.taskState === 2 || root.speechService.taskState === 3 || root.speechService.taskState === 4) {
                root.speechService.cancel()
                return
            }

            if (root.speechService.listening) {
                root.speechService.stopListen()
            } else {
                var modeId = root.optSttModelId.length === 0 ? root.speechService.lang : root.optSttModelId
                root.speechService.startListen(modeId, root.optSttPlayBeep)
            }
        }
    }

    IconButton {
        width: Theme.iconSizeMedium + Theme.paddingSmall; height: Theme.iconSizeMedium
        anchors {
            verticalCenter: parent.verticalCenter
            right: parent.right
        }
        visible: root._configurable && !root.dialogMode
        icon {
            width: Theme.iconSizeSmall; height: Theme.iconSizeSmall
            source: "image://theme/icon-s-setting?" + (pressed ? Theme.highlightColor : Theme.primaryColor)
        }
        onClicked: root.configureClicked()
    }
}

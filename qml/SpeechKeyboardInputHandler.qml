/* Copyright (C) 2021-2026 Michal Kosciesza <michal@mkiol.net>
 *
 * This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/.
 */

import QtQuick 2.0
import Sailfish.Silica 1.0
import com.jolla.keyboard 1.0
import com.meego.maliitquick 1.0

InputHandler {
    id: root

    readonly property alias speechService: _speechService

    function formatText(text) {
        return Theme.highlightText(text, MInputMethodQuick.surroundingText, palette.highlightColor)
    }

    function handleKeyClick() {
        keyboard.expandedPaste = false
        return false
    }

    function capitalize(text) {
        return text.charAt(0).toUpperCase() + text.slice(1);
    }

    function fixText(text) {
        var before = ""

        if (text.length !== 0 && MInputMethodQuick.surroundingTextValid
                && MInputMethodQuick.contentType === Maliit.FreeTextContentType
                && !MInputMethodQuick.hiddenText) {
            var cap = MInputMethodQuick.autoCapitalizationEnabled
            var position = MInputMethodQuick.cursorPosition
            var stext = MInputMethodQuick.surroundingText
            var btext = stext.substring(0, position)
            var atext = stext.length > 0 ? stext.substring(position, stext.length - 1) : ""
            var front0 = btext.length > 0 ? btext[btext.length - 1] : ""
            var front1 = btext.length > 1 ? btext[btext.length - 2] : ""
            var back0 = atext.length > 0 ? atext[0] : ""

            if (front0.length > 0) {
                if (front0 === " ") {
                    if (cap && front1.length > 0 && ".?!".indexOf(front1) >= 0)
                        text = capitalize(text)
                } else {
                    before += " "
                    if (cap && ".?!".indexOf(front0) >= 0)
                        text = capitalize(text)
                }
            } else {
                text = capitalize(text)
            }

            if (back0.length === 0 || back0 !== " ")
                text += " "
        }

        return before + text
    }

    function sendText(text) {
        if (text.length === 0) return;

        var key = Qt.createComponent("KeyBase.qml").createObject(root.speechService)
        key.text += text

        _handleKeyClick(key)
    }

    function langIdFromCode(code) {
        if (code === "中文") return "zh"
        if (code === "বাংলা") return "bn"
        return code.toLowerCase()
    }

    SpeechKeyboardSpeechService {
        id: _speechService

        readonly property string layoutLang: _speechService.connected ? langIdFromCode(keyboard.layout.languageCode): ""
        readonly property string lang: _speechService.connected && _speechService.sttLangs && _speechService.sttLangs[layoutLang] ? layoutLang : ""

        active: root.active && keyboard.fullyOpen
    }

    topItem: Component {
        TopItem {
            threshold: Math.max(2 * keyboard.height, Theme.itemSizeSmall)
            height: confPanel.visible ? confPanel.height : panel.height

            Connections {
                target: root.speechService

                onIntermediateTextReady: {
                    if (text.length !== 0) panel.text = text
                }
                onTextReady: {
                    if (confPanel.optSttConfirm) {
                        panel.text = root.fixText(text)
                        panel.dialogMode = true
                    } else {
                        panel.text = ""
                        panel.dialogMode = false
                        root.sendText(root.fixText(text))
                    }
                }
                onActiveChanged: {
                    if (root.speechService.active) {
                        confPanel.updateOpts()
                    } else {
                        panel.text = ""
                        panel.dialogMode = false
                        confPanel.opened = false
                    }
                }
                onListeningChanged: {
                    panel.clicked = false
                }
                onTaskEndedUnexpectedly: {
                    panel.text = ""
                    panel.dialogMode = false
                }
            }

            PasteButton {
                id: pasteButton

                x: confPanel.opened || panel.clicked || panel.down || root.speechService.listening || panel.text.length > 0 ? -width : 0
                Behavior on x { NumberAnimation { duration: 50 } }
                onClicked: {
                    root.sendText(Clipboard.text)
                    keyboard.expandedPaste = false
                }
            }

            SpeechKeyboardPanel {
                id: panel

                anchors.left: pasteButton.right
                anchors.right: parent.right
                speechService: root.speechService
                opened: !confPanel.opened
                onAccept: root.sendText(text)
                onConfigureClicked: confPanel.opened = true

                // conf options
                optSttModelId: confPanel.optSttModelId
                optSttPlayBeep: confPanel.optSttPlayBeep
            }

            SpeechKeyboardConfigurationPanel {
                id: confPanel

                anchors.left: parent.left
                anchors.right: parent.right
                opened: false
                speechService: root.speechService
            }
        }
    }

    // TO-DO:
    //    verticalItem: Component {
    //        Item {
    //        }
    //    }
}

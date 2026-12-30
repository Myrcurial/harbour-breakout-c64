import QtQuick 2.6
import "js/logic.js" as Logic

Rectangle {
    id: screen
    width: 480
    height: 640
    color: look.border
    focus: true

    property var state: Logic.createGame()
    property int revision: 0
    property int brickRevision: 0
    property real smoothX: 0
    property real smoothY: 0
    property real baselineX: 0
    property real baselineY: 0
    property bool leftHeld: false
    property bool rightHeld: false
    property real paddleVelocity: 0
    property bool sensorReady: false
    property bool useSensors: true
    property bool sensorsStarted: false
    property bool tiltMode: state.tiltMode
    property bool serveArmed: true
    property bool confirmNew: false
    property string notice: ""
    property bool phosphor: state.phosphor
    property bool muted: state.muted

    signal save(string json)
    signal sound(string name)

    readonly property var look: phosphor ? {
        border: "#000000", paper: "#031205", ink: "#33ff66", dim: "#1c9c40", cell: "#08240d"
    } : {
        border: "#7869c4", paper: "#40318d", ink: "#a5a5ff", dim: "#7869c4", cell: "#352879"
    }

    function refresh(saveNow, bricksChanged) {
        revision++
        if (bricksChanged) brickRevision++
        if (saveNow) saveState()
    }

    function saveState() {
        state.muted = muted
        state.phosphor = phosphor
        state.tiltMode = tiltMode
        save(JSON.stringify(state))
    }

    function say(name) {
        if (!muted) sound(name)
    }

    function restore(text) {
        state = Logic.restore(text)
        phosphor = state.phosphor
        muted = state.muted
        tiltMode = state.tiltMode
        confirmNew = false
        notice = ""
        noticeTimer.stop()
        stopKeyboardMotion()
        sensorsStarted = true
        updateSensorEnabled()
        refresh(false, true)
    }

    function newGame() {
        state = Logic.resetGame(state)
        state.phosphor = phosphor
        state.muted = muted
        state.tiltMode = tiltMode
        confirmNew = false
        stopKeyboardMotion()
        notice = "NEW GAME"
        noticeTimer.restart()
        refresh(true, true)
    }

    function askNewGame() {
        if (confirmNew) {
            newGame()
        } else {
            confirmNew = true
            notice = "PRESS 2 AGAIN"
            noticeTimer.restart()
            refresh(false)
        }
    }

    function serveBall(source) {
        if (Logic.serve(state)) {
            notice = "BALL SERVED"
            noticeTimer.restart()
            say("serve")
            refresh(true)
        }
        confirmNew = false
    }

    function addCredit() {
        Logic.addQuarter(state)
        notice = "QUARTER! +3 LIVES"
        noticeTimer.restart()
        say("brick")
        confirmNew = false
        refresh(true)
    }

    function startKeyboardMove(direction) {
        if (tiltMode) return
        if (direction < 0) leftHeld = true
        else rightHeld = true
        confirmNew = false
    }

    function endKeyboardMove(direction) {
        if (direction < 0) leftHeld = false
        else rightHeld = false
    }

    function stopKeyboardMotion() {
        leftHeld = false
        rightHeld = false
        paddleVelocity = 0
    }

    function advanceKeyboardPaddle(dt) {
        if (tiltMode) return
        var elapsed = Math.max(0, Math.min(dt || 0, 0.05))
        var direction = leftHeld === rightHeld ? 0 : leftHeld ? -1 : 1
        var acceleration = 1100
        var deceleration = 1650
        var maximumSpeed = 320

        if (direction !== 0) {
            paddleVelocity = Math.max(-maximumSpeed,
                                      Math.min(maximumSpeed, paddleVelocity + direction * acceleration * elapsed))
        } else if (paddleVelocity > 0) {
            paddleVelocity = Math.max(0, paddleVelocity - deceleration * elapsed)
        } else if (paddleVelocity < 0) {
            paddleVelocity = Math.min(0, paddleVelocity + deceleration * elapsed)
        }

        if (Math.abs(paddleVelocity) < 0.01) {
            paddleVelocity = 0
            return
        }

        var previousX = state.paddleX
        Logic.movePaddle(state, paddleVelocity < 0 ? -1 : 1, Math.abs(paddleVelocity) * elapsed)
        if (state.paddleX === previousX) paddleVelocity = 0
    }

    function updateSensorEnabled() {
        if (motionSensor.item) motionSensor.item.enabled = tiltMode
    }

    function toggleControlMode() {
        tiltMode = !tiltMode
        state.tiltMode = tiltMode
        stopKeyboardMotion()
        updateSensorEnabled()
        confirmNew = false
        notice = tiltMode ? "TILT MODE" : "KEYPAD MODE"
        noticeTimer.restart()
        refresh(true)
    }

    function calibrateTilt() {
        if (sensorReady) {
            baselineX = smoothX
            baselineY = smoothY
            serveArmed = true
            stopKeyboardMotion()
            notice = "TILT ZEROED"
        } else {
            notice = "SENSOR NOT READY"
        }
        noticeTimer.restart()
        refresh(false)
    }

    function motionSample(x, y) {
        if (typeof x !== "number" || typeof y !== "number") return
        if (!tiltMode) return
        if (!sensorReady) {
            smoothX = x
            smoothY = y
            baselineX = x
            baselineY = y
            sensorReady = true
            serveArmed = true
        } else {
            smoothX = smoothX * 0.78 + x * 0.22
            smoothY = smoothY * 0.78 + y * 0.22
        }

        Logic.movePaddleFromTilt(state, smoothX, baselineX, 0.45, 3.6)

        var pitch = smoothY - baselineY
        if (Math.abs(pitch) < 0.8) serveArmed = true
        if (Math.abs(pitch) > 2.1 && serveArmed && state.ballReady && !state.over) {
            serveArmed = false
            serveBall("tilt")
        } else {
            refresh(false)
        }
    }

    function tick() {
        var now = Date.now()
        var dt = lastTick > 0 ? Math.min((now - lastTick) / 1000, 0.05) : 0.016
        lastTick = now
        advanceKeyboardPaddle(dt)
        var event = Logic.step(state, dt)
        refresh(false, event === "brick" || event === "level")
        if (event === "brick") {
            say("brick")
            saveState()
        } else if (event === "life") {
            notice = "BALL LOST"
            noticeTimer.restart()
            say("life")
            saveState()
        } else if (event === "level") {
            notice = "NEXT ROUND"
            noticeTimer.restart()
            say("brick")
            saveState()
        } else if (event === "over") {
            notice = "GAME OVER"
            noticeTimer.stop()
            say("over")
            saveState()
        }
    }

    property real lastTick: 0

    Loader {
        id: motionSensor
        source: screen.useSensors && screen.sensorsStarted ? "AccelerometerInput.qml" : ""
        onLoaded: {
            item.enabled = screen.tiltMode
            item.sample.connect(screen.motionSample)
        }
        onStatusChanged: if (status === Loader.Error) {
            screen.notice = "USE D-PAD 7 / 9"
            noticeTimer.restart()
        }
    }

    Timer {
        interval: 16
        repeat: true
        running: Qt.application.active
        onTriggered: screen.tick()
    }

    Timer {
        id: noticeTimer
        interval: 1300
        onTriggered: {
            screen.notice = ""
            screen.refresh(false)
        }
    }

    Keys.onPressed: {
        var key = event.key
        if (key === Qt.Key_Left || key === Qt.Key_7) {
            event.accepted = true
            if (!event.isAutoRepeat && !tiltMode) startKeyboardMove(-1)
        } else if (key === Qt.Key_Right || key === Qt.Key_9) {
            event.accepted = true
            if (!event.isAutoRepeat && !tiltMode) startKeyboardMove(1)
        } else if (key === Qt.Key_0 || key === Qt.Key_Select ||
                   key === Qt.Key_Return || key === Qt.Key_Enter) {
            event.accepted = true
            if (!event.isAutoRepeat && !tiltMode) serveBall("key")
        } else if (key === Qt.Key_Asterisk) {
            event.accepted = true
            if (!event.isAutoRepeat) toggleControlMode()
        } else if (key === Qt.Key_5) {
            event.accepted = true
            if (!event.isAutoRepeat) addCredit()
        } else if (key === Qt.Key_1) {
            event.accepted = true
            if (!event.isAutoRepeat) calibrateTilt()
        } else if (key === Qt.Key_2) {
            event.accepted = true
            if (!event.isAutoRepeat) askNewGame()
        } else if (key === Qt.Key_3) {
            event.accepted = true
            if (!event.isAutoRepeat) {
                phosphor = !phosphor
                refresh(true)
            }
        } else if (key === Qt.Key_NumberSign) {
            event.accepted = true
            if (!event.isAutoRepeat) {
                muted = !muted
                notice = muted ? "SOUND OFF" : "SOUND ON"
                noticeTimer.restart()
                refresh(true)
            }
        } else {
            return
        }
    }

    Keys.onReleased: {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_7) {
            event.accepted = true
            endKeyboardMove(-1)
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_9) {
            event.accepted = true
            endKeyboardMove(1)
        }
    }

    Rectangle {
        x: 16; y: 16; width: 448; height: 608
        color: screen.look.paper
        border.color: screen.look.dim
        border.width: 2
    }

    PixelText {
        x: 28; y: 26; width: 424; height: 24
        text: "**** C64 BREAKOUT ****"
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: 14
    }

    Row {
        x: 24; y: 56; spacing: 7
        Repeater {
            model: [
                { label: "SCORE" },
                { label: "BEST" },
                { label: "LIVES" }
            ]
            Rectangle {
                width: 136; height: 40
                color: screen.look.cell
                border.color: screen.look.dim
                border.width: 2
                PixelText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 5
                    text: modelData.label
                    font.pixelSize: 9
                    color: screen.look.dim
                }
                PixelText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 20
                    text: {
                        screen.revision
                        if (index === 0) return screen.state.score
                        if (index === 1) return screen.state.best
                        return screen.state.lives
                    }
                    font.pixelSize: 14
                }
            }
        }
    }

    PixelText {
        x: 34; y: 100; width: 412; height: 16
        text: {
            screen.revision
            return "ROUND " + screen.state.level + "     QUARTERS " + screen.state.quarters
        }
        font.pixelSize: 11
        horizontalAlignment: Text.AlignHCenter
    }

    Rectangle {
        id: court
        x: 32; y: 124; width: 416; height: 416
        color: screen.look.paper
        border.color: screen.look.dim
        border.width: 2

        Repeater {
            model: { screen.brickRevision; return screen.state.bricks.slice(0) }
            delegate: Rectangle {
                x: modelData.x
                y: modelData.y
                width: modelData.width
                height: modelData.height
                visible: modelData.alive
                color: screen.phosphor ? screen.look.ink : modelData.color
                Rectangle { x: 1; y: 1; width: parent.width - 2; height: 3; color: "#55ffffff" }
                Rectangle { x: 1; y: parent.height - 3; width: parent.width - 2; height: 2; color: "#55000000" }
            }
        }

        Rectangle {
            x: { screen.revision; return screen.state.paddleX - Logic.PADDLE_WIDTH / 2 }
            y: Logic.PADDLE_Y
            width: Logic.PADDLE_WIDTH
            height: Logic.PADDLE_HEIGHT
            color: screen.look.ink
            border.color: screen.look.dim
            border.width: 2
        }

        Rectangle {
            x: { screen.revision; return screen.state.ballX - Logic.BALL_RADIUS }
            y: { screen.revision; return screen.state.ballY - Logic.BALL_RADIUS }
            width: Logic.BALL_RADIUS * 2
            height: Logic.BALL_RADIUS * 2
            radius: width / 2
            color: screen.phosphor ? "#ffffff" : "#eeee77"
            visible: { screen.revision; return !screen.state.over }
        }

        PixelText {
            anchors.centerIn: parent
            width: parent.width - 30
            text: {
                screen.revision
                return screen.state.over ? "GAME OVER" :
                       screen.state.ballReady ? (screen.tiltMode ? "TIP TO SERVE" : "PRESS OK TO SERVE") : ""
            }
            font.pixelSize: 13
            horizontalAlignment: Text.AlignHCenter
            visible: { screen.revision; return screen.state.over || screen.state.ballReady }
        }

        Rectangle {
            anchors.fill: parent
            color: "#d0000000"
            visible: { screen.revision; return screen.state.over }
        }

        Column {
            anchors.centerIn: parent
            spacing: 12
            visible: screen.state.over
            PixelText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "GAME OVER"
                font.pixelSize: 14
            }
            PixelText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "PRESS 5 FOR +3 LIVES"
                font.pixelSize: 8
                color: screen.look.ink
            }
        }
    }

    PixelText {
        x: 24; y: 547; width: 432; height: 18
        text: screen.notice || (screen.tiltMode ? "TILT MODE: ROLL + TIP" : "KEYPAD MODE: HOLD 7 / 9")
        font.pixelSize: 10
        horizontalAlignment: Text.AlignHCenter
        color: screen.notice ? screen.look.ink : screen.look.dim
    }

    PixelText {
        x: 24; y: 571; width: 432; height: 18
        text: screen.tiltMode ? "ROLL + TIP SERVE   * SWITCH MODE"
                              : "HOLD 7/9   0/OK SERVE   * SWITCH MODE"
        font.pixelSize: 9
        horizontalAlignment: Text.AlignHCenter
        color: screen.look.ink
    }

    PixelText {
        x: 24; y: 592; width: 432; height: 18
        text: "5 +3 LIVES   1 ZERO   2 NEW   3 COLOR   # SOUND"
        font.pixelSize: 9
        horizontalAlignment: Text.AlignHCenter
        color: screen.look.ink
    }
}

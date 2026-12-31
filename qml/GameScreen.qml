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
    property string arcadeMode: "splash"
    property string returnMode: "splash"
    property bool pauseAttract: false
    property int attractStep: 0
    property int credits: 0
    property var highScores: []
    property int pendingScore: 0
    property string initials: "AAA"
    property int initialIndex: 0

    signal save(string json)
    signal scoresSave(string json)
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

    function restoreScores(text) {
        try {
            var parsed = JSON.parse(text)
            if (Array.isArray(parsed)) highScores = parsed.slice(0, 10)
        } catch (e) {}
    }

    function qualifies(value) {
        return value > 0 && (highScores.length < 10 || value > highScores[highScores.length - 1].score)
    }

    function saveHighScore() {
        var entry = { initials: initials, score: pendingScore }
        var next = highScores.slice(0)
        next.push(entry)
        next.sort(function (a, b) { return b.score - a.score })
        highScores = next.slice(0, 10)
        scoresSave(JSON.stringify(highScores))
        arcadeMode = credits > 0 ? "ready" : "over"
    }

    function beginScoreEntry(value) {
        if (!qualifies(value)) {
            arcadeMode = credits > 0 ? "ready" : "over"
            return
        }
        pendingScore = value
        initials = "AAA"
        initialIndex = 0
        arcadeMode = "initials"
    }

    function adjustInitial(direction) {
        var code = initials.charCodeAt(initialIndex) + direction
        if (code > 90) code = 65
        if (code < 65) code = 90
        initials = initials.substring(0, initialIndex) + String.fromCharCode(code)
                   + initials.substring(initialIndex + 1)
    }

    function confirmInitial() {
        if (initialIndex < 2) initialIndex++
        else saveHighScore()
    }

    function insertCredit() {
        credits++
        if (arcadeMode !== "playing" && arcadeMode !== "initials") {
            arcadeMode = "ready"
            pauseAttract = false
            serveArmed = true
        }
    }

    function startArcade() {
        if (credits <= 0) return
        credits--
        state = Logic.resetGame(state)
        state.phosphor = phosphor
        state.muted = muted
        state.tiltMode = tiltMode
        stopKeyboardMotion()
        arcadeMode = "playing"
        refresh(true, true)
    }

    function cycleAttract() {
        if (arcadeMode === "splash") arcadeMode = "attract"
        else if (arcadeMode === "attract") arcadeMode = "highscores"
        else arcadeMode = "splash"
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
        if (arcadeMode !== "playing") return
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

        if (arcadeMode !== "playing" && arcadeMode !== "ready") return
        Logic.movePaddleFromTilt(state, smoothX, baselineX, 0.45, 3.6)

        var pitch = smoothY - baselineY
        if (Math.abs(pitch) < 0.8) serveArmed = true
        if (Math.abs(pitch) > 2.1 && serveArmed
                && (arcadeMode === "ready" || (!state.over && state.ballReady))) {
            serveArmed = false
            if (arcadeMode === "ready") startArcade()
            serveBall("tilt")
        } else {
            refresh(false)
        }
    }

    function tick() {
        var now = Date.now()
        var dt = lastTick > 0 ? Math.min((now - lastTick) / 1000, 0.05) : 0.016
        lastTick = now
        if (arcadeMode !== "playing") return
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
            beginScoreEntry(state.score)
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

    Timer {
        id: arcadeTimer
        interval: 2600
        repeat: true
        running: Qt.application.active && screen.arcadeMode !== "ready"
                 && screen.arcadeMode !== "playing" && screen.arcadeMode !== "initials"
                 && screen.arcadeMode !== "over" && !screen.pauseAttract
        onTriggered: screen.cycleAttract()
    }

    Timer {
        interval: 280
        repeat: true
        running: Qt.application.active && screen.arcadeMode === "attract"
        onTriggered: screen.attractStep++
    }

    Keys.onPressed: {
        var key = event.key
        if (key === Qt.Key_4) {
            event.accepted = true
            if (event.isAutoRepeat) return
            if (arcadeMode === "highscores") {
                arcadeMode = returnMode
                pauseAttract = false
            }
            else {
                returnMode = arcadeMode
                arcadeMode = "highscores"
                pauseAttract = true
            }
            return
        }
        if (key === Qt.Key_6) {
            event.accepted = true
            if (!event.isAutoRepeat) insertCredit()
            return
        }
        if (arcadeMode === "initials") {
            event.accepted = true
            if (event.isAutoRepeat) return
            if (key === Qt.Key_7 || key === Qt.Key_Left) adjustInitial(-1)
            else if (key === Qt.Key_9 || key === Qt.Key_Right) adjustInitial(1)
            else if (key === Qt.Key_5 || key === Qt.Key_Select || key === Qt.Key_0
                     || key === Qt.Key_Return || key === Qt.Key_Enter) confirmInitial()
            return
        }
        if (arcadeMode === "highscores") {
            event.accepted = true
            arcadeMode = returnMode
            pauseAttract = false
            return
        }
        if (arcadeMode === "over") {
            event.accepted = true
            arcadeMode = "splash"
            pauseAttract = false
            return
        }
        if ((arcadeMode === "splash" || arcadeMode === "attract")
                && key !== Qt.Key_1 && key !== Qt.Key_3 && key !== Qt.Key_Asterisk
                && key !== Qt.Key_NumberSign) return
        if (arcadeMode === "ready" && (key === Qt.Key_0 || key === Qt.Key_Select
                || key === Qt.Key_Return || key === Qt.Key_Enter)) {
            event.accepted = true
            if (!event.isAutoRepeat) {
                startArcade()
                serveBall("key")
            }
            return
        }
        if (arcadeMode === "ready" && key === Qt.Key_5) return
        if (arcadeMode !== "playing" && key !== Qt.Key_1 && key !== Qt.Key_2
                && key !== Qt.Key_3 && key !== Qt.Key_5 && key !== Qt.Key_Asterisk
                && key !== Qt.Key_NumberSign) return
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
        x: 24; y: 543; width: 432; height: 16
        text: screen.notice || (screen.tiltMode ? "TILT MODE" : "KEYPAD MODE")
        font.pixelSize: 10
        horizontalAlignment: Text.AlignHCenter
        color: screen.notice ? screen.look.ink : screen.look.dim
    }

    PixelText {
        objectName: "controlLinePrimary"
        x: 32; y: 561; width: 416; height: 16
        text: screen.tiltMode ? "ROLL TO MOVE" : "HOLD 7/9 TO MOVE"
        font.pixelSize: 12
        horizontalAlignment: Text.AlignHCenter
        color: screen.look.ink
    }

    PixelText {
        objectName: "controlLineSecondary"
        x: 32; y: 576; width: 416; height: 16
        text: screen.tiltMode ? "TIP TO SERVE" : "OK/0 TO SERVE"
        font.pixelSize: 12
        horizontalAlignment: Text.AlignHCenter
        color: screen.look.ink
    }

    PixelText {
        objectName: "controlLineModes"
        x: 32; y: 591; width: 416; height: 16
        text: "* MODE   5 +3 LIVES   6 CREDIT"
        font.pixelSize: 12
        horizontalAlignment: Text.AlignHCenter
        color: screen.look.ink
    }

    PixelText {
        objectName: "controlLineActions"
        x: 32; y: 606; width: 416; height: 16
        text: "1 ZERO  2 NEW  3 COLOR  # SOUND"
        font.pixelSize: 12
        horizontalAlignment: Text.AlignHCenter
        color: screen.look.ink
    }

    Rectangle {
        anchors.fill: parent
        z: 10
        visible: screen.arcadeMode !== "playing"
        color: screen.look.paper
        border.color: screen.look.ink
        border.width: 3

        MouseArea { anchors.fill: parent; onClicked: {} }

        Column {
            anchors.centerIn: parent
            width: parent.width - 36
            spacing: 22
            PixelText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "**** C64 BREAKOUT ****"
                font.pixelSize: 18
            }
            PixelText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: screen.arcadeMode === "attract" ? "BREAK THE BRICKS"
                    : screen.arcadeMode === "highscores" ? "TOP 10 SCORES"
                    : screen.arcadeMode === "ready" ? "READY PLAYER 1"
                    : screen.arcadeMode === "initials" ? "NEW HIGH SCORE"
                    : screen.arcadeMode === "over" ? "GAME OVER" : "INSERT COIN"
                font.pixelSize: 14
            }
            Item {
                width: parent.width
                height: 190
                visible: screen.arcadeMode === "attract"
                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    Repeater {
                        model: 4
                        Row {
                            id: demoRow
                            property int rowNumber: index
                            spacing: 6
                            Repeater {
                                model: 7
                                Rectangle {
                                    width: 34; height: 14
                                    color: ["#cc44cc", "#880000", "#ff7777", "#dd8855"][index % 4]
                                    visible: (index + demoRow.rowNumber * 7 + screen.attractStep) % 25 > 3
                                }
                            }
                        }
                    }
                    Rectangle {
                        x: 12 + (screen.attractStep * 11) % 145
                        width: 78; height: 12
                        color: screen.look.ink
                    }
                }
                Rectangle {
                    width: 12; height: 12; radius: 6
                    color: screen.phosphor ? "#ffffff" : "#eeee77"
                    x: 32 + (screen.attractStep * 29) % (parent.width - 48)
                    y: 40 + (screen.attractStep * 17) % 95
                }
                PixelText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 164
                    text: "ROLL OR STEER  SERVE"
                    font.pixelSize: 10
                }
            }
            Column {
                width: parent.width
                visible: screen.arcadeMode === "highscores"
                spacing: 9
                Repeater {
                    model: 10
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 24
                        PixelText { width: 28; text: (index + 1) + "."; font.pixelSize: 12 }
                        PixelText {
                            width: 80
                            text: index < screen.highScores.length ? screen.highScores[index].initials : "---"
                            font.pixelSize: 12
                        }
                        PixelText {
                            width: 110
                            horizontalAlignment: Text.AlignRight
                            text: index < screen.highScores.length ? screen.highScores[index].score : "-----"
                            font.pixelSize: 12
                        }
                    }
                }
            }
            PixelText {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: screen.arcadeMode === "initials"
                text: screen.initials.substring(0, screen.initialIndex) + "[" +
                      screen.initials.charAt(screen.initialIndex) + "]" +
                      screen.initials.substring(screen.initialIndex + 1) + "   " + screen.pendingScore
                font.pixelSize: 14
            }
            PixelText {
                objectName: "arcadePrompt"
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                text: screen.arcadeMode === "highscores" ? "4 BACK"
                    : screen.arcadeMode === "initials" ? "7/9 LETTER   5 SELECT"
                    : screen.arcadeMode === "ready" ? "PRESS OK OR 0 TO PLAY"
                    : screen.arcadeMode === "over" ? "6 INSERT COIN"
                    : screen.arcadeMode === "attract" ? "4 HIGH SCORES   6 INSERT COIN"
                    : "6 INSERT COIN   4 HIGH SCORES"
                font.pixelSize: 11
            }
            PixelText {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: screen.arcadeMode === "ready"
                text: "CREDITS " + screen.credits
                font.pixelSize: 11
            }
        }
    }
}

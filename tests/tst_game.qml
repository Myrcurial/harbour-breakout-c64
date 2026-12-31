import QtQuick 2.6
import QtTest 1.2
import "../qml"

Item {
    width: 480
    height: 640

    GameScreen { id: game; useSensors: false }

    TestCase {
        name: "Breakout"
        when: windowShown

        function reset() {
            game.restore("")
            game.arcadeMode = "playing"
            game.sensorReady = false
            game.serveArmed = true
            game.smoothX = game.smoothY = 0
            game.baselineX = game.baselineY = 0
            game.forceActiveFocus()
        }

        function test_paddle_keys() {
            reset()
            keyClick(Qt.Key_Asterisk)
            verify(!game.tiltMode)
            compare(game.state.lives, 3)
            compare(game.state.quarters, 0)
            var center = game.state.paddleX
            function hold(key) {
                keyPress(key)
                for (var i = 0; i < 3; i++) game.advanceKeyboardPaddle(0.05)
                keyRelease(key)
                for (var j = 0; j < 4; j++) game.advanceKeyboardPaddle(0.05)
            }
            hold(Qt.Key_7)
            verify(game.state.paddleX < center)
            var left = game.state.paddleX
            hold(Qt.Key_Left)
            var dpadLeft = game.state.paddleX
            verify(dpadLeft < left)
            hold(Qt.Key_9)
            verify(game.state.paddleX > dpadLeft)
            hold(Qt.Key_Right)
            compare(game.state.paddleX, center)
        }

        function test_key_release_decelerates_smoothly() {
            reset()
            keyClick(Qt.Key_Asterisk)
            keyPress(Qt.Key_Left)
            game.advanceKeyboardPaddle(0.05)
            var firstMove = game.state.paddleX
            game.advanceKeyboardPaddle(0.05)
            var secondMove = game.state.paddleX
            verify(firstMove < 208)
            verify(secondMove < firstMove)
            verify(firstMove - secondMove > 0)

            keyRelease(Qt.Key_Left)
            var beforeCoast = game.state.paddleX
            game.advanceKeyboardPaddle(0.05)
            verify(game.state.paddleX < beforeCoast)
            for (var i = 0; i < 8; i++) game.advanceKeyboardPaddle(0.05)
            var stopped = game.state.paddleX
            for (var j = 0; j < 4; j++) game.advanceKeyboardPaddle(0.05)
            compare(game.state.paddleX, stopped)
        }

        function test_ok_and_zero_serve() {
            reset()
            keyClick(Qt.Key_Asterisk)
            keyClick(Qt.Key_0)
            verify(!game.state.ballReady)
            reset()
            keyClick(Qt.Key_Asterisk)
            keyClick(Qt.Key_Select)
            verify(!game.state.ballReady)
        }

        function test_pitch_serves_once() {
            reset()
            game.motionSample(9.8, 9.8)
            for (var i = 0; i < 8; i++) game.motionSample(9.8, 15.0)
            verify(game.sensorReady)
            verify(!game.state.ballReady)
        }

        function test_tilt_starts_from_ready_even_with_stale_game_state() {
            reset()
            game.state.ballReady = false
            game.state.over = true
            game.arcadeMode = "splash"
            game.serveArmed = false
            keyClick(Qt.Key_6)
            compare(game.arcadeMode, "ready")
            game.motionSample(9.8, 9.8)
            for (var i = 0; i < 8; i++) game.motionSample(9.8, 15.0)
            compare(game.arcadeMode, "playing")
            verify(!game.state.ballReady)
        }

        function test_star_switches_control_modes() {
            reset()
            game.motionSample(9.8, 9.8)
            var center = game.state.paddleX
            keyClick(Qt.Key_0)
            verify(game.state.ballReady)
            keyClick(Qt.Key_Asterisk)
            verify(!game.tiltMode)
            var saved = ""
            var catcher = function (json) { saved = json }
            game.save.connect(catcher)
            keyClick(Qt.Key_0)
            verify(!game.state.ballReady)
            game.save.disconnect(catcher)
            verify(!JSON.parse(saved).tiltMode)

            game.restore(saved)
            verify(!game.tiltMode)
            game.state.ballReady = true
            game.state.vx = 0
            game.state.vy = 0
            game.motionSample(13.8, 9.8)
            compare(game.state.paddleX, center)
            keyClick(Qt.Key_Asterisk)
            verify(game.tiltMode)
            keyClick(Qt.Key_0)
            verify(game.state.ballReady)
            game.motionSample(13.8, 9.8)
            game.motionSample(13.8, 15.0)
            game.motionSample(13.8, 15.0)
            game.motionSample(13.8, 15.0)
            verify(!game.state.ballReady)
        }

        function test_five_adds_three_lives_without_reset() {
            reset()
            game.state.score = 230
            game.state.bricks[0].alive = false
            game.refresh(false)
            keyClick(Qt.Key_5)
            compare(game.state.lives, 6)
            verify(game.tiltMode)
            compare(game.state.score, 230)
            verify(!game.state.bricks[0].alive)
            compare(game.state.quarters, 1)
        }

        function test_five_continues_game_over_with_three_lives() {
            reset()
            game.state.score = 480
            game.state.bricks[0].alive = false
            game.state.lives = 0
            game.state.over = true
            game.refresh(false)
            keyClick(Qt.Key_5)
            verify(!game.state.over)
            compare(game.state.lives, 3)
            compare(game.state.score, 480)
            verify(!game.state.bricks[0].alive)
        }

        function test_coin_start_and_scores_preserve_active_game() {
            reset()
            game.arcadeMode = "splash"
            keyClick(Qt.Key_0)
            compare(game.arcadeMode, "splash")
            keyClick(Qt.Key_6)
            compare(game.arcadeMode, "ready")
            keyClick(Qt.Key_0)
            compare(game.arcadeMode, "playing")
            verify(!game.state.ballReady)
            keyClick(Qt.Key_4)
            compare(game.arcadeMode, "highscores")
            keyClick(Qt.Key_4)
            compare(game.arcadeMode, "playing")
            var activeScore = game.state.score
            keyClick(Qt.Key_6)
            compare(game.arcadeMode, "playing")
            compare(game.credits, 1)
            compare(game.state.score, activeScore)

            var storedScores = ""
            var scoreCatcher = function (json) { storedScores = json }
            game.scoresSave.connect(scoreCatcher)
            game.beginScoreEntry(250)
            keyClick(Qt.Key_9)
            keyClick(Qt.Key_5)
            keyClick(Qt.Key_5)
            keyClick(Qt.Key_5)
            compare(game.highScores.length, 1)
            compare(game.highScores[0].initials, "BAA")
            compare(game.highScores[0].score, 250)
            compare(JSON.parse(storedScores)[0].score, 250)
            game.scoresSave.disconnect(scoreCatcher)
        }

        function test_new_game_requires_two_presses() {
            reset()
            game.state.score = 240
            game.refresh(false)
            keyClick(Qt.Key_2)
            compare(game.state.score, 240)
            keyClick(Qt.Key_2)
            compare(game.state.score, 0)
            compare(game.state.lives, 3)
        }

        function test_color_and_sound_persist() {
            reset()
            var saved = ""
            var catcher = function (json) { saved = json }
            game.save.connect(catcher)
            keyClick(Qt.Key_3)
            keyClick(Qt.Key_NumberSign)
            verify(game.phosphor)
            verify(game.muted)
            verify(JSON.parse(saved).phosphor)
            verify(JSON.parse(saved).muted)
            game.save.disconnect(catcher)
        }

        function test_mute_silences_effects_and_unmute_restores_them() {
            reset()
            var played = []
            var catcher = function (name) { played.push(name) }
            game.sound.connect(catcher)

            keyClick(Qt.Key_NumberSign)
            verify(game.muted)
            keyClick(Qt.Key_Asterisk)
            keyClick(Qt.Key_0)
            compare(played.length, 0)

            keyClick(Qt.Key_NumberSign)
            verify(!game.muted)
            game.state.ballReady = true
            keyClick(Qt.Key_0)
            compare(played.length, 1)
            compare(played[0], "serve")
            game.sound.disconnect(catcher)
        }

        function test_screenshot() {
            reset()
            function capture(file) {
                var done = false
                game.grabToImage(function (result) { done = result.saveToFile(file) })
                tryVerify(function () { return done })
            }
            capture("tests/shot-breakout-tilt.png")
            game.toggleControlMode()
            capture("tests/shot-breakout-keypad.png")
            game.arcadeMode = "attract"
            capture("tests/shot-breakout-attract.png")
            game.arcadeMode = "ready"
            var primary = findChild(game, "controlLinePrimary")
            var secondary = findChild(game, "controlLineSecondary")
            var modes = findChild(game, "controlLineModes")
            var actions = findChild(game, "controlLineActions")
            var prompt = findChild(game, "arcadePrompt")
            compare(prompt.text, "PRESS OK OR 0 TO PLAY")
            for (var i = 0; i < 4; i++) {
                var line = [primary, secondary, modes, actions][i]
                compare(line.font.pixelSize, 12)
                verify(line.x >= 16 && line.x + line.width <= 464)
                verify(line.paintedWidth <= line.width)
            }
            capture("tests/shot-breakout-ready.png")
        }
    }
}

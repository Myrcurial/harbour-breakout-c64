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
            game.forceActiveFocus()
        }

        function test_paddle_keys() {
            reset()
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
            keyClick(Qt.Key_0)
            verify(!game.state.ballReady)
            reset()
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

        function test_keypad_override_until_roll_resumes_tilt() {
            reset()
            game.motionSample(9.8, 9.8)
            keyClick(Qt.Key_7)
            var keypadPosition = game.state.paddleX
            for (var i = 0; i < 5; i++) game.motionSample(9.8, 9.8)
            compare(game.state.paddleX, keypadPosition)
            for (var j = 0; j < 6; j++) game.motionSample(13.8, 9.8)
            verify(!game.keyboardOverride)
            verify(game.state.paddleX > keypadPosition)
        }

        function test_quarter_adds_life_without_reset() {
            reset()
            game.state.score = 230
            game.state.bricks[0].alive = false
            game.refresh(false)
            keyClick(Qt.Key_Asterisk)
            compare(game.state.lives, 4)
            compare(game.state.score, 230)
            verify(!game.state.bricks[0].alive)
            compare(game.state.quarters, 1)
        }

        function test_quarter_continues_game_over() {
            reset()
            game.state.score = 480
            game.state.bricks[0].alive = false
            game.state.lives = 0
            game.state.over = true
            game.refresh(false)
            keyClick(Qt.Key_Asterisk)
            verify(!game.state.over)
            compare(game.state.lives, 1)
            compare(game.state.score, 480)
            verify(!game.state.bricks[0].alive)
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

        function test_screenshot() {
            reset()
            var done = false
            game.grabToImage(function (result) { done = result.saveToFile("tests/shot-breakout.png") })
            tryVerify(function () { return done })
        }
    }
}

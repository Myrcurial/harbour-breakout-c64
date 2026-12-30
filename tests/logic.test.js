const assert = require("assert")
const fs = require("fs")
const path = require("path")
const source = fs.readFileSync(path.join(__dirname, "../qml/js/logic.js"), "utf8").replace(".pragma library", "")
const L = new Function(source + "; return { createGame, resetGame, serve, movePaddle, movePaddleFromTilt, addQuarter, step, restore, PADDLE_Y, BALL_RADIUS, WIDTH, HEIGHT }")()

let game = L.createGame()
assert.strictEqual(game.bricks.length, 60)
assert.strictEqual(game.lives, 3)
assert.strictEqual(game.ballReady, true)
assert.strictEqual(game.tiltMode, true)

const startX = game.paddleX
L.movePaddle(game, -1)
assert.ok(game.paddleX < startX)
L.movePaddle(game, -1, 1000)
assert.strictEqual(game.paddleX, 38)
L.movePaddle(game, 1, 1000)
assert.strictEqual(game.paddleX, L.WIDTH - 38)

game = L.createGame()
L.movePaddleFromTilt(game, 9.8, 9.8)
assert.strictEqual(game.paddleX, L.WIDTH / 2)
L.movePaddleFromTilt(game, 13.8, 9.8)
assert.ok(game.paddleX > L.WIDTH / 2)
L.movePaddleFromTilt(game, 5.8, 9.8)
assert.ok(game.paddleX < L.WIDTH / 2)

game = L.createGame()
assert.strictEqual(L.serve(game), true)
assert.strictEqual(game.ballReady, false)
assert.ok(game.vy < 0)
assert.strictEqual(L.serve(game), false)

game.score = 320
game.bricks[0].alive = false
L.addQuarter(game)
assert.strictEqual(game.lives, 6)
assert.strictEqual(game.quarters, 1)
assert.strictEqual(game.score, 320)
assert.strictEqual(game.bricks[0].alive, false)

game.over = true
game.lives = 0
L.addQuarter(game)
assert.strictEqual(game.over, false)
assert.strictEqual(game.lives, 3)
assert.strictEqual(game.ballReady, true)
assert.strictEqual(game.score, 320)
assert.strictEqual(game.bricks[0].alive, false)

game = L.createGame()
game.ballX = 8
game.ballY = 220
game.vx = -200
game.vy = 0
game.ballReady = false
L.step(game, 0.016)
assert.strictEqual(game.ballX, L.BALL_RADIUS)
assert.ok(game.vx > 0)

game = L.createGame()
game.ballX = game.paddleX
game.ballY = L.PADDLE_Y - L.BALL_RADIUS - 1
game.vx = 0
game.vy = 300
game.ballReady = false
assert.strictEqual(L.step(game, 0.016), "paddle")
assert.ok(game.vy < 0)

game = L.createGame()
game.ballX = 200
game.ballY = L.HEIGHT + 20
game.vx = 0
game.vy = 300
game.ballReady = false
assert.strictEqual(L.step(game, 0.016), "life")
assert.strictEqual(game.lives, 2)
assert.strictEqual(game.ballReady, true)

game = L.createGame()
for (let i = 1; i < game.bricks.length; i++) game.bricks[i].alive = false
game.ballX = game.bricks[0].x + game.bricks[0].width / 2
game.ballY = game.bricks[0].y + game.bricks[0].height + L.BALL_RADIUS + 1
game.vx = 0
game.vy = -300
game.ballReady = false
assert.strictEqual(L.step(game, 0.016), "level")
assert.strictEqual(game.level, 2)
assert.strictEqual(game.bricks.length, 60)
assert.strictEqual(game.score, 10)

const restored = L.restore(JSON.stringify(game))
assert.strictEqual(restored.level, 2)
assert.strictEqual(restored.score, 10)
assert.strictEqual(restored.bricks.length, 60)
restored.tiltMode = false
assert.strictEqual(L.restore(JSON.stringify(restored)).tiltMode, false)
assert.strictEqual(L.restore("not json").lives, 3)

const reset = L.resetGame(game)
assert.strictEqual(reset.score, 0)
assert.strictEqual(reset.best, game.best)
assert.strictEqual(reset.level, 1)
assert.strictEqual(reset.tiltMode, true)
console.log("logic: all checks passed")

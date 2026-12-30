.pragma library

var WIDTH = 416
var HEIGHT = 416
var PADDLE_WIDTH = 76
var PADDLE_HEIGHT = 12
var PADDLE_Y = HEIGHT - 31
var BALL_RADIUS = 7
var BRICK_COLORS = ["#cc44cc", "#880000", "#ff7777", "#dd8855", "#eeee77", "#00cc55"]

function makeBricks() {
    var bricks = []
    var columns = 10
    var rows = 6
    var brickWidth = 35
    var brickHeight = 15
    var gapX = 4
    var gapY = 5
    var startX = (WIDTH - (columns * brickWidth + (columns - 1) * gapX)) / 2
    var startY = 18

    for (var row = 0; row < rows; row++) {
        for (var column = 0; column < columns; column++) {
            bricks.push({
                x: startX + column * (brickWidth + gapX),
                y: startY + row * (brickHeight + gapY),
                width: brickWidth,
                height: brickHeight,
                color: BRICK_COLORS[row],
                alive: true
            })
        }
    }
    return bricks
}

function createGame() {
    var paddleX = WIDTH / 2
    return {
        bricks: makeBricks(),
        paddleX: paddleX,
        ballX: paddleX,
        ballY: PADDLE_Y - BALL_RADIUS - 2,
        vx: 0,
        vy: 0,
        ballReady: true,
        score: 0,
        best: 0,
        lives: 3,
        quarters: 0,
        level: 1,
        muted: false,
        phosphor: false,
        tiltMode: true,
        over: false,
        confirmNew: false
    }
}

function resetGame(oldGame) {
    var game = createGame()
    if (oldGame) {
        game.best = oldGame.best || 0
        game.muted = !!oldGame.muted
        game.phosphor = !!oldGame.phosphor
        game.tiltMode = oldGame.tiltMode !== false
    }
    return game
}

function attachBall(game) {
    game.ballX = game.paddleX
    game.ballY = PADDLE_Y - BALL_RADIUS - 2
    game.vx = 0
    game.vy = 0
    game.ballReady = true
}

function serve(game) {
    if (!game || game.over || !game.ballReady) return false
    game.ballReady = false
    game.vx = game.level % 2 ? 105 : -105
    game.vy = -285 - Math.min(game.level - 1, 8) * 12
    return true
}

function movePaddle(game, direction, distance) {
    if (!game || !direction) return
    var amount = distance === undefined ? 42 : distance
    game.paddleX += direction < 0 ? -amount : amount
    game.paddleX = Math.max(PADDLE_WIDTH / 2, Math.min(WIDTH - PADDLE_WIDTH / 2, game.paddleX))
    if (game.ballReady) game.ballX = game.paddleX
}

function movePaddleFromTilt(game, readingX, baselineX, deadZone, range) {
    if (!game || typeof readingX !== "number" || typeof baselineX !== "number") return
    var delta = readingX - baselineX
    var dead = deadZone === undefined ? 0.45 : deadZone
    var span = range === undefined ? 3.6 : range
    if (Math.abs(delta) < dead) delta = 0
    else delta = delta > 0 ? delta - dead : delta + dead

    var usable = WIDTH - PADDLE_WIDTH
    game.paddleX = Math.max(PADDLE_WIDTH / 2,
                            Math.min(WIDTH - PADDLE_WIDTH / 2,
                                     WIDTH / 2 + delta / span * usable / 2))
    if (game.ballReady) game.ballX = game.paddleX
}

function addQuarter(game) {
    if (!game) return
    game.quarters = (game.quarters || 0) + 1
    if (game.over || game.lives <= 0) {
        game.lives = 3
        game.over = false
        attachBall(game)
        return
    }
    game.lives += 3
}

function aliveCount(bricks) {
    var count = 0
    for (var i = 0; i < bricks.length; i++) if (bricks[i].alive) count++
    return count
}

function step(game, dt) {
    if (!game || game.over || game.ballReady) return ""
    var elapsed = Math.max(0, Math.min(dt || 0, 0.05))
    var x = game.ballX + game.vx * elapsed
    var y = game.ballY + game.vy * elapsed
    var event = ""

    if (x - BALL_RADIUS < 0) {
        x = BALL_RADIUS
        game.vx = Math.abs(game.vx)
    } else if (x + BALL_RADIUS > WIDTH) {
        x = WIDTH - BALL_RADIUS
        game.vx = -Math.abs(game.vx)
    }
    if (y - BALL_RADIUS < 0) {
        y = BALL_RADIUS
        game.vy = Math.abs(game.vy)
    }

    if (game.vy > 0 && y + BALL_RADIUS >= PADDLE_Y &&
            y - BALL_RADIUS <= PADDLE_Y + PADDLE_HEIGHT &&
            x >= game.paddleX - PADDLE_WIDTH / 2 - BALL_RADIUS &&
            x <= game.paddleX + PADDLE_WIDTH / 2 + BALL_RADIUS) {
        var offset = (x - game.paddleX) / (PADDLE_WIDTH / 2)
        game.vx = Math.max(-245, Math.min(245, offset * 220))
        if (Math.abs(game.vx) < 38) game.vx = game.vx < 0 ? -38 : 38
        game.vy = -Math.max(285, Math.sqrt(game.vx * game.vx + game.vy * game.vy))
        y = PADDLE_Y - BALL_RADIUS - 1
        event = "paddle"
    }

    for (var i = 0; i < game.bricks.length; i++) {
        var brick = game.bricks[i]
        if (!brick.alive) continue
        var closestX = Math.max(brick.x, Math.min(x, brick.x + brick.width))
        var closestY = Math.max(brick.y, Math.min(y, brick.y + brick.height))
        var dx = x - closestX
        var dy = y - closestY
        if (dx * dx + dy * dy <= BALL_RADIUS * BALL_RADIUS) {
            brick.alive = false
            game.score += 10 * game.level
            game.best = Math.max(game.best, game.score)
            if (Math.abs(dx) > Math.abs(dy)) game.vx = -game.vx
            else game.vy = -game.vy
            event = "brick"
            break
        }
    }

    game.ballX = x
    game.ballY = y
    if (y - BALL_RADIUS > HEIGHT) {
        game.lives = Math.max(0, game.lives - 1)
        attachBall(game)
        if (game.lives === 0) {
            game.over = true
            event = "over"
        } else {
            event = "life"
        }
    } else if (event !== "over" && aliveCount(game.bricks) === 0) {
        game.level++
        game.bricks = makeBricks()
        attachBall(game)
        event = "level"
    }
    return event
}

function restore(text) {
    var game = createGame()
    if (!text) return game
    var saved = null
    try { saved = JSON.parse(text) } catch (e) { return game }
    if (!saved || !saved.bricks || saved.bricks.length !== 60) return game
    for (var i = 0; i < saved.bricks.length; i++) {
        if (typeof saved.bricks[i].alive !== "boolean") return game
    }
    game.bricks = saved.bricks
    game.paddleX = Math.max(PADDLE_WIDTH / 2,
                            Math.min(WIDTH - PADDLE_WIDTH / 2, Number(saved.paddleX) || WIDTH / 2))
    game.ballX = Number(saved.ballX) || game.paddleX
    game.ballY = Number(saved.ballY) || PADDLE_Y - BALL_RADIUS - 2
    game.vx = Number(saved.vx) || 0
    game.vy = Number(saved.vy) || 0
    game.ballReady = saved.ballReady !== false
    game.score = Math.max(0, Number(saved.score) || 0)
    game.best = Math.max(game.score, Number(saved.best) || 0)
    game.lives = Math.max(0, Math.min(99, Number(saved.lives) || 0))
    game.quarters = Math.max(0, Number(saved.quarters) || 0)
    game.level = Math.max(1, Number(saved.level) || 1)
    game.muted = !!saved.muted
    game.phosphor = !!saved.phosphor
    game.tiltMode = saved.tiltMode !== false
    game.over = !!saved.over || game.lives === 0
    game.confirmNew = false
    return game
}

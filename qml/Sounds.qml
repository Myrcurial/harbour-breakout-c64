import QtQuick 2.6
import QtMultimedia 5.6

Item {
    function play(name) {
        var effect = name === "brick" ? brick : name === "life" ? life
                    : name === "serve" ? serve : name === "over" ? over : paddle
        effect.play()
    }
    SoundEffect { id: brick; source: "sounds/merge.wav"; volume: 0.6 }
    SoundEffect { id: life; source: "sounds/no.wav"; volume: 0.7 }
    SoundEffect { id: serve; source: "sounds/move.wav"; volume: 0.45 }
    SoundEffect { id: paddle; source: "sounds/move.wav"; volume: 0.35 }
    SoundEffect { id: over; source: "sounds/over.wav" }
}

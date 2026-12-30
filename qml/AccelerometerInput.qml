import QtQuick 2.6
import QtSensors 5.2

Item {
    id: root
    enabled: false
    signal sample(real x, real y)

    Accelerometer {
        active: Qt.application.active && root.enabled
        dataRate: 30
        onReadingChanged: root.sample(reading.x, reading.y)
    }
}

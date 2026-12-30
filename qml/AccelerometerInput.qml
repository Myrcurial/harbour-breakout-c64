import QtQuick 2.6
import QtSensors 5.2

Item {
    id: root
    signal sample(real x, real y)

    Accelerometer {
        active: Qt.application.active
        dataRate: 30
        onReadingChanged: root.sample(reading.x, reading.y)
    }
}

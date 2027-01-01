import QtQuick

// Trio fijo rojo/amarillo/verde para paneles propios tipo ventana
// (Tienda, Cortafuegos, Bienvenida). Cada panel conecta las tres
// senales a acciones reales: cerrar, minimizar (ocultar conservando
// estado) y maximizar/restaurar. Sin botones muertos.
Row {
    id: raiz
    spacing: 8
    signal cerrar()
    signal minimizar()
    signal maximizar()

    Repeater {
        model: [
            { color: "#ff5f57", accion: "cerrar" },
            { color: "#febc2e", accion: "minimizar" },
            { color: "#28c840", accion: "maximizar" }
        ]
        Rectangle {
            required property var modelData
            width: 20; height: 20; radius: 10
            color: modelData.color
            border.color: "#66ffffff"; border.width: 1
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (modelData.accion === "cerrar") raiz.cerrar()
                    else if (modelData.accion === "minimizar") raiz.minimizar()
                    else raiz.maximizar()
                }
            }
        }
    }
}

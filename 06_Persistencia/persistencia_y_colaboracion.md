# 06 — Persistencia espacial y colaboración multiusuario

---

## ARWorldMap — guardar y restaurar entornos

### Qué es
`ARWorldMap` es una instantánea completa del entorno reconocido por ARKit:
- Puntos de referencia (feature points)
- Anchors guardados
- Posición y orientación del dispositivo
- Extensión espacial explorada

### Guardar el mapa

```swift
session.getCurrentWorldMap { worldMap, error in
    guard let worldMap = worldMap else { return }

    let data = try! NSKeyedArchiver.archivedData(
        withRootObject: worldMap,
        requiringSecureCoding: true
    )
    try! data.write(to: url, options: .atomic)
}
```

### Restaurar sesión desde mapa guardado

```swift
let data = try! Data(contentsOf: url)
let worldMap = try! NSKeyedUnarchiver.unarchivedObject(
    ofClass: ARWorldMap.self,
    from: data
)

let config = ARWorldTrackingConfiguration()
config.initialWorldMap = worldMap
session.run(config, options: [.resetTracking])
```

### Casos de uso

| Caso | Descripción |
|------|-------------|
| Re-scan inteligente | Restaurar mapa y detectar qué cambió |
| Historial de escaneos | Guardar versiones del espacio a lo largo del tiempo |
| Sesiones largas | Persistir entre cierres de la app |
| Experiencias AR persistentes | Anclar objetos virtuales que permanecen al volver |

---

## ARCollaborationData — multiusuario sincronizado

### Qué es
Permite que varios dispositivos compartan el mismo espacio AR en tiempo real.
Cada dispositivo envía actualizaciones de su `ARWorldMap` a los demás vía red.

### Activar colaboración

```swift
let config = ARWorldTrackingConfiguration()
config.isCollaborationEnabled = true
session.run(config)
```

### Enviar datos al otro dispositivo (vía MultipeerConnectivity)

```swift
// En ARSessionDelegate:
func session(_ session: ARSession,
             didOutputCollaborationData data: ARSession.CollaborationData) {

    guard let encodedData = try? NSKeyedArchiver.archivedData(
        withRootObject: data,
        requiringSecureCoding: true
    ) else { return }

    // Enviar encodedData al otro dispositivo vía MultipeerConnectivity / WebSocket
    multipeerSession.sendToAllPeers(encodedData)
}
```

### Recibir y aplicar datos del otro dispositivo

```swift
func receivedData(_ data: Data, from peer: MCPeerID) {

    if let collaborationData = try? NSKeyedUnarchiver.unarchivedObject(
        ofClass: ARSession.CollaborationData.self,
        from: data
    ) {
        session.update(with: collaborationData)
    }
}
```

### Arquitectura multiusuario completa

```
iPhone A                    iPhone B
    │                           │
    ├── ScanManager.startFullScan()
    │                           ├── ScanManager.startFullScan()
    ├── session delegate         │
    │   didOutputCollaborationData
    │        │                  │
    │        └──→ MultipeerConnectivity / WebSocket
    │                           │
    │                    session.update(with: data)
    │                           │
    └── Ambos dispositivos comparten el mismo espacio AR
```

---

## Versionado de escaneos

### Estructura de nombres recomendada

```
habitacion_salon_2026-04-08_v1.arworldmap
habitacion_salon_2026-04-08_v2.arworldmap
habitacion_salon_2026-04-08_v3.arworldmap
```

### Comparar dos versiones

```swift
// Cargar dos mapas y comparar número de anchors
let mapV1 = WorldMapManager.shared.loadWorldMap(named: "salon_v1")
let mapV2 = WorldMapManager.shared.loadWorldMap(named: "salon_v2")

let newAnchors = mapV2?.anchors.count ?? 0 - (mapV1?.anchors.count ?? 0)
print("Cambios detectados: \(newAnchors) nuevos anchors")
```

---

## Gestión de sesiones largas

### Problema
En sesiones de más de 10-15 minutos, la memoria de anchors y mesh se acumula y puede causar:
- Caída de FPS
- Crash por memoria
- Degradación del tracking

### Solución: limpieza periódica

```swift
// Cada 60 segundos limpiar anchors fuera del frustum
Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in
    MeshManager.shared.removeOldAnchors(session: session, keepLast: 50)
}
```

### Guardar el WorldMap antes de limpiar

```swift
// Guardar estado actual antes de limpiar
WorldMapManager.shared.saveWorldMap(session: session, named: "autosave") { result in
    switch result {
    case .success: MeshManager.shared.clearAll(session: session)
    case .failure(let error): print("No se pudo guardar: \(error)")
    }
}
```

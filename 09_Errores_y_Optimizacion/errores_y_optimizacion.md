# 09 — Errores frecuentes y optimización profesional

> Leer esto antes de subir a producción.

---

## Errores más frecuentes

### 1. No validar soporte LiDAR antes de activar

**Error:**
```swift
config.sceneReconstruction = .meshWithClassification // CRASH en iPhone 11
```

**Correcto:**
```swift
if ARWorldTrackingConfiguration.supportsSceneReconstruction(.meshWithClassification) {
    config.sceneReconstruction = .meshWithClassification
}
```

---

### 2. Ejecutar en simulador

LiDAR **no funciona en simulador**. Solo en dispositivo físico con sensor LiDAR.

**Síntoma:** `sceneDepth` siempre nil, meshAnchors vacíos.

**Solución:** Siempre probar en iPhone 12 Pro+ o iPad Pro 2020+.

---

### 3. No añadir NSCameraUsageDescription en Info.plist

**Síntoma:** App crashea al arrancar sin mensaje de error claro.

**Solución:**
```xml
<key>NSCameraUsageDescription</key>
<string>Necesario para escanear con LiDAR y cámara</string>
```

---

### 4. No limpiar anchors antiguos en sesiones largas

**Síntoma:** FPS cae, app se pone lenta, eventual crash por memoria.

**Solución:**
```swift
// Llamar cada 60 segundos o cuando hay más de 50 anchors
session.remove(anchor: oldAnchor)
// O usar:
MeshManager.shared.removeOldAnchors(session: session, keepLast: 50)
```

---

### 5. No optimizar resolución del mesh

**Síntoma:** Caída de FPS con meshes muy densos.

**Solución:** Usar `.mesh` en lugar de `.meshWithClassification` si no necesitas clasificación:
```swift
config.sceneReconstruction = .mesh // más ligero
```

O simplificar el mesh con ModelIO:
```swift
mesh.generatAmbientOcclusionTexture(withQuality: 0.5, attenuationFactor: 0.98, objectsToConsider: [mesh], vertexAttributeNamed: MDLVertexAttributeOcclusionValue, materialPropertyNamed: "ao")
```

---

### 6. Llamar session.run() desde múltiples managers

**Síntoma:** El tracking se resetea inesperadamente.

**Solución:** Solo `ScanManager` llama a `session.run()`. Todos los demás managers reciben la sesión ya iniciada.

---

### 7. Exportar antes de que haya suficiente mesh

**Síntoma:** Archivo OBJ vacío o con muy pocos polígonos.

**Solución:** Esperar al menos 3-5 segundos de escaneo, o comprobar:
```swift
guard session.currentFrame?.anchors.count ?? 0 > 0 else {
    showAlert("Escanea un poco más antes de exportar")
    return
}
```

---

### 8. RoomPlan sin esperar a `didEndWith`

**Síntoma:** `capturedRoom` siempre nil.

**Solución:** RoomPlan procesa el resultado de forma asíncrona. Siempre esperar al delegate `didEndWith:data:error:` antes de acceder a la habitación.

---

### 9. No usar `@available(iOS 16, *)` en código RoomPlan

**Síntoma:** Compile error o crash en iOS 15.

**Solución:**
```swift
if #available(iOS 16.0, *) {
    RoomPlanManager.shared.startScanning()
} else {
    // Fallback: escaneo manual o ARKit
}
```

---

### 10. Depth map con coordenadas incorrectas

**Síntoma:** Mediciones erróneas, puntos fuera de lugar.

**Solución:** El depth map tiene resolución diferente a la pantalla. Siempre escalar:
```swift
let scaleX = CGFloat(CVPixelBufferGetWidth(depthMap))  / viewSize.width
let scaleY = CGFloat(CVPixelBufferGetHeight(depthMap)) / viewSize.height
let depthX = Int(screenPoint.x * scaleX)
let depthY = Int(screenPoint.y * scaleY)
```

---

## Optimización de memoria

### Estrategia por capas

```
Capa 1 — Prevención
  → No activar features que no uses
  → .mesh en lugar de .meshWithClassification si no clasificas
  → Desactivar .smoothedSceneDepth si solo necesitas .sceneDepth

Capa 2 — Limpieza periódica
  → session.remove(anchor:) para anchors fuera de foco
  → Liberar CVPixelBuffers después de procesar
  → Limpiar arrays de MDLMesh al exportar

Capa 3 — Monitoreo
  → Revisar session.currentFrame?.anchors.count
  → Alertar si supera 100 anchors
  → Forzar limpieza automática
```

### Código de monitoreo

```swift
// En ARSessionDelegate.session(_:didUpdate:)
func session(_ session: ARSession, didUpdate frame: ARFrame) {
    let anchorCount = session.currentFrame?.anchors.count ?? 0

    if anchorCount > 100 {
        MeshManager.shared.removeOldAnchors(session: session, keepLast: 50)
    }
}
```

---

## Optimización de batería y temperatura

### Reglas

| Acción | Impacto batería |
|--------|----------------|
| `.meshWithClassification` | Alto |
| `.smoothedSceneDepth` | Medio-alto |
| `environmentTexturing = .automatic` | Medio |
| `planeDetection = [.horizontal, .vertical]` | Bajo |

### Reducir consumo en modo "escaneo rápido"

```swift
// Solo lo esencial
let config = ARWorldTrackingConfiguration()
config.sceneReconstruction = .mesh               // sin clasificación
config.frameSemantics = [.sceneDepth]            // sin suavizado
config.environmentTexturing = .none              // sin texturas
config.planeDetection = [.horizontal]            // solo suelo
```

### Detener sesión cuando la app va a background

```swift
func applicationWillResignActive() {
    ScanManager.shared.stopScan()
}

func applicationDidBecomeActive() {
    ScanManager.shared.startFullScan(arView: arView)
}
```

---

## Fallback automático para dispositivos sin LiDAR

```swift
func configureScan(arView: ARView) {

    if DeviceCapabilities.hasLiDAR {
        // Modo completo — iPhone 12 Pro+
        ScanManager.shared.startFullScan(arView: arView)

    } else if DeviceCapabilities.hasDepthMap {
        // Modo intermedio — depth estimado
        ScanManager.shared.startDepthOnlyScan(arView: arView)

    } else {
        // Fallback — solo cámara y planos
        ScanManager.shared.startFallbackScan(arView: arView)
        showBanner("Modo básico: este dispositivo no tiene LiDAR")
    }
}
```

---

## Checklist antes de publicar en App Store

- [ ] Validar `supportsSceneReconstruction` antes de activar mesh
- [ ] Validar `supportsFrameSemantics` antes de activar depth
- [ ] `NSCameraUsageDescription` en Info.plist
- [ ] `NSLocationWhenInUseUsageDescription` si usas GPS
- [ ] `@available(iOS 16, *)` en todo código RoomPlan
- [ ] Fallback implementado para dispositivos sin LiDAR
- [ ] Limpieza de anchors en sesiones largas
- [ ] Pausa de sesión en background
- [ ] Probar en dispositivo real (no simulador)
- [ ] Probar en iPhone sin LiDAR (modo fallback)
- [ ] Exportación funciona en dispositivo (no solo en Mac)
- [ ] Archivos exportados se pueden abrir en apps externas
- [ ] UIFileSharingEnabled = true en Info.plist para compartir archivos

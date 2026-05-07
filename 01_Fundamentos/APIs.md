# 01 — APIs LiDAR disponibles en iOS

> Punto de partida. Antes de escribir una línea de código, entender qué activa cada API.

---

## Mapa completo de APIs

| API | Framework | Mínimo iOS | Requiere LiDAR |
|-----|-----------|-----------|----------------|
| `sceneReconstruction = .mesh` | ARKit | iOS 13.4 | Sí |
| `sceneReconstruction = .meshWithClassification` | ARKit | iOS 13.4 | Sí |
| `planeDetection = [.horizontal, .vertical]` | ARKit | iOS 11 | No |
| `frameSemantics = .sceneDepth` | ARKit | iOS 14 | Sí |
| `frameSemantics = .smoothedSceneDepth` | ARKit | iOS 14 | Sí |
| `frameSemantics = .personSegmentation` | ARKit | iOS 13 | No |
| `environmentTexturing = .automatic` | ARKit | iOS 12 | No |
| `RoomCaptureSession` | RoomPlan | iOS 16 | Sí |
| `ARBodyTrackingConfiguration` | ARKit | iOS 13 | No |
| `ARWorldMap` | ARKit | iOS 12 | No |
| `ARCollaborationData` | ARKit | iOS 13 | No |
| `raycastQuery` | ARKit | iOS 13 | No (mejora con LiDAR) |
| `PhysicallyBasedMaterial` | RealityKit | iOS 15 | No |

---

## 1. Reconstrucción de entorno en tiempo real

```swift
let config = ARWorldTrackingConfiguration()
config.sceneReconstruction = .meshWithClassification
session.run(config)
```

**Qué genera:**
- Mesh 3D completo del entorno
- Clasificación de cada superficie (floor, wall, ceiling, seat, table, window, door)
- Volumen espacial
- Base para detección de obstáculos

---

## 2. Detección de superficies horizontales y verticales

```swift
config.planeDetection = [.horizontal, .vertical]
```

**Detecta:**
- Suelo, techo, mesas (horizontal)
- Paredes, puertas (vertical)

**Nota:** No requiere LiDAR. Funciona en todos los iPhone con A9+.

---

## 3. Depth map — acceso píxel por píxel

```swift
config.frameSemantics = [.sceneDepth, .smoothedSceneDepth]
```

**Acceso en tiempo real:**
```swift
guard let depthMap = frame.sceneDepth?.depthMap else { return }
```

**Permite:**
- Mediciones precisas punto a punto
- Detección volumétrica de objetos
- Mapas de calor / visualización de profundidad
- Input para modelos de visión artificial (CoreML)

**Diferencia `.sceneDepth` vs `.smoothedSceneDepth`:**
- `.sceneDepth` → más rápido, más ruidoso
- `.smoothedSceneDepth` → filtrado temporal, más preciso para mediciones

---

## 4. Acceso a nube de puntos LiDAR

```swift
let depthMap = frame.sceneDepth?.depthMap
```

**Uso directo:**
- Detección de colisiones
- Tracking de objetos en espacio 3D
- Input para pipelines de IA espacial

---

## 5. Clasificación semántica de superficies

```swift
config.sceneReconstruction = .meshWithClassification
```

**Clasificaciones disponibles en `ARMeshClassification`:**
- `.wall`
- `.floor`
- `.ceiling`
- `.table`
- `.seat`
- `.window`
- `.door`
- `.none` (no clasificado)

**Acceso:**
```swift
let classification = anchor.geometry.classificationOf(faceWithIndex: faceIndex)
```

---

## 6. RoomPlan — escaneo estructural automático

```swift
import RoomPlan

let session = RoomCaptureSession()
session.run(configuration: RoomCaptureSession.Configuration())
```

**Genera automáticamente:**
- Paredes con dimensiones exactas
- Puertas y ventanas ubicadas en paredes
- Aberturas (openings)
- Estructura completa de la habitación
- Exportación nativa a USDZ

**Requiere:** iOS 16+, dispositivo con LiDAR

---

## 7. Detección de personas

```swift
config.frameSemantics.insert(.personSegmentation)
```

**Variantes:**
- `.personSegmentation` → máscara 2D de la persona
- `.personSegmentationWithDepth` → máscara + profundidad

---

## 8. Texturizado automático del entorno

```swift
config.environmentTexturing = .automatic
```

**Qué hace:** Captura la iluminación y color real del entorno.
**Resultado:** Render físicamente correcto sin configuración adicional.

---

## 9. Oclusión realista

```swift
arView.environment.sceneUnderstanding.options.insert(.occlusion)
```

**Qué hace:** Los objetos virtuales quedan correctamente detrás de objetos reales.
**Requiere:** LiDAR para precisión total.

---

## 10. Tracking corporal

```swift
let config = ARBodyTrackingConfiguration()
```

**Detecta:** Esqueleto completo, posición de articulaciones, movimiento en tiempo real.
**Uso:** Fitness, rehabilitación, animación de avatares.

---

## Activación combinada profesional (base recomendada)

```swift
let config = ARWorldTrackingConfiguration()

// Validar soporte antes de activar
if ARWorldTrackingConfiguration.supportsSceneReconstruction(.meshWithClassification) {
    config.sceneReconstruction = .meshWithClassification
}

config.environmentTexturing = .automatic
config.planeDetection = [.horizontal, .vertical]
config.frameSemantics = [.sceneDepth, .smoothedSceneDepth]

arView.session.run(config)
```

Esta combinación activa simultáneamente:
- Mesh 3D con clasificación
- Depth map
- Detección de planos
- Texturizado real

Es la **base profesional** usada por Polycam y Scaniverse.

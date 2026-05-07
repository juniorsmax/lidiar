# 02 — Arquitectura profesional del proyecto Xcode

> Estructura usada por apps comerciales LiDAR multipropósito.
> Diseñada para crecer sin volverse inmanejable.

---

## Estructura completa del proyecto

```
LiDARApp/
├── App/
│   ├── AppDelegate.swift
│   ├── SceneDelegate.swift
│   └── ContentView.swift
│
├── Managers/                          ← núcleo de la app
│   ├── ScanManager.swift              → controla sesión ARKit completa
│   ├── MeshManager.swift              → extrae y gestiona geometría 3D
│   ├── DepthManager.swift             → gestiona depth map píxel a píxel
│   ├── RoomPlanManager.swift          → escaneo estructural con RoomPlan
│   ├── MeasurementManager.swift       → mediciones y distancias exactas
│   ├── ExportManager.swift            → exportación multi-formato
│   ├── WorldMapManager.swift          → persistencia espacial ARWorldMap
│   ├── CollaborationManager.swift     → multiusuario ARCollaborationData
│   ├── AIManager.swift                → CoreML + Vision framework
│   └── NavigationManager.swift       → navegación indoor sin GPS
│
├── Render/                            ← capa visual
│   ├── ARViewContainer.swift          → contenedor SwiftUI del ARView
│   ├── MeshRenderer.swift             → renderizado del mesh en pantalla
│   └── PlanRenderer.swift             → generación plano 2D vectorial
│
├── Models/                            ← estructuras de datos
│   ├── CapturedMesh.swift             → modelo de datos del mesh
│   ├── CapturedRoomModel.swift        → modelo de habitación RoomPlan
│   └── MeasurementModel.swift         → modelo de medición
│
└── Utilities/                         ← herramientas de soporte
    ├── FileConverter.swift            → conversiones entre formatos
    ├── MeshOptimizer.swift            → LOD, simplificación, compresión
    └── CoordinateConverter.swift      → AR coords ↔ coordenadas mundo
```

---

## Diagrama de dependencias entre módulos

```
ARView (RealityKit)
    │
    ▼
ScanManager          ← punto de entrada único
    ├──► MeshManager          → ARMeshAnchor → MDLMesh
    ├──► DepthManager         → CVPixelBuffer (depth map)
    ├──► RoomPlanManager      → CapturedRoom → paredes/puertas/ventanas
    ├──► MeasurementManager   → SIMD3<Float> → distancias
    ├──► WorldMapManager      → ARWorldMap → persistencia
    └──► CollaborationManager → ARCollaborationData → multiusuario
            │
            ▼
       ExportManager          ← recibe datos de cualquier manager
            ├── OBJ / PLY / STL (vía ModelIO)
            ├── USDZ (vía RoomPlan o ModelIO)
            └── DXF (vía FileConverter externo)
            │
            ▼
       AIManager              ← corre sobre depth map + RGB
            └── CoreML → clasificación materiales, detección objetos
            │
            ▼
       NavigationManager      ← corre sobre mesh reconstruido
            └── GameplayKit → grafos de rutas interiores
```

---

## Reglas de arquitectura

1. **ScanManager es el único que arranca/para la sesión ARKit.** Ningún otro manager toca `session.run()` directamente.
2. **Los managers son singletons** — `static let shared = Manager()` — para compartir estado sin pasar referencias.
3. **ExportManager no sabe de ARKit.** Solo recibe `MDLMesh`, `CapturedRoom` o datos ya procesados.
4. **AIManager corre en background thread.** Nunca bloquea el render loop.
5. **Utilities no importan ARKit ni RoomPlan.** Solo operaciones puras (matemáticas, conversión, archivos).

---

## Configuración mínima Xcode

### Frameworks a enlazar (Build Phases → Link Binary With Libraries)
- `ARKit.framework`
- `RealityKit.framework`
- `RoomPlan.framework` (iOS 16+)
- `ModelIO.framework`
- `MetalKit.framework`
- `GameplayKit.framework`
- `CoreML.framework`
- `Vision.framework`
- `CoreGraphics.framework`

### Info.plist — permisos obligatorios
```xml
<key>NSCameraUsageDescription</key>
<string>Necesario para escanear el entorno con LiDAR y cámara</string>

<key>NSLocationWhenInUseUsageDescription</key>
<string>Para asociar escaneos a ubicaciones reales</string>

<key>NSPhotoLibraryUsageDescription</key>
<string>Para guardar modelos exportados en Fotos</string>

<key>UIFileSharingEnabled</key>
<true/>

<key>LSSupportsOpeningDocumentsInPlace</key>
<true/>
```

### Deployment Target recomendado
- **Mínimo: iOS 16** — activa RoomPlan completo
- Fallback para iOS 14-15: ARKit mesh sin RoomPlan

---

## Validación de capacidades al arrancar

```swift
struct DeviceCapabilities {

    static var hasLiDAR: Bool {
        ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh)
    }

    static var hasRoomPlan: Bool {
        if #available(iOS 16.0, *) {
            return RoomCaptureSession.isSupported
        }
        return false
    }

    static var hasDepthMap: Bool {
        ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth)
    }

    static var hasBodyTracking: Bool {
        ARBodyTrackingConfiguration.isSupported
    }
}
```

**Usar antes de activar cualquier feature:**
```swift
if DeviceCapabilities.hasLiDAR {
    config.sceneReconstruction = .meshWithClassification
}
```

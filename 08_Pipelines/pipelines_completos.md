# 08 — Pipelines completos por caso de uso

> Flujos end-to-end listos para implementar directamente.

---

## Pipeline 1 — Plano arquitectónico profesional (CAD-ready)

**Objetivo:** Plano 2D vectorial de una habitación, exportable a AutoCAD.

```
1. ScanManager.startFullScan(arView)
      ↓
2. RoomPlanManager.startScanning()
      ↓ (usuario mueve iPhone por la habitación ~1-2 min)
3. RoomPlanManager.onScanComplete → CapturedRoom
      ↓
4. PlanRenderer.generatePlan(from: room) → CGMutablePath
      ↓
5a. PlanRenderer.renderImage(from: room) → UIImage (preview)
5b. ExportManager.generateDXF(from: room.walls) → .dxf (AutoCAD)
5c. ExportManager.exportUSDZ(room: room) → .usdz (AR Quick Look)
      ↓
6. Compartir vía UIActivityViewController
```

**Código completo:**
```swift
let roomPlan = RoomPlanManager.shared
roomPlan.onScanComplete = { room in

    // Preview en pantalla
    let image = PlanRenderer.shared.renderImage(from: room)
    self.planImageView.image = image

    // Exportar DXF
    let dxfURL  = ExportManager.shared.generateDXF(from: room.walls, named: "habitacion")
    let usdzURL = ExportManager.shared.exportUSDZ(room: room, named: "habitacion")

    // Compartir
    let files = [dxfURL, usdzURL].compactMap { $0 }
    let activityVC = UIActivityViewController(activityItems: files, applicationActivities: nil)
    self.present(activityVC, animated: true)
}

roomPlan.startScanning()
```

---

## Pipeline 2 — Modelo 3D para impresión (STL)

**Objetivo:** Escanear un objeto y exportarlo a STL para impresora 3D.

```
1. ScanManager.startFullScan(arView)
      ↓ (ARKit acumula mesh del objeto)
2. ARSessionDelegate.didAdd anchors → MeshManager.addAnchor(anchor)
      ↓
3. Usuario toca "Capturar" → ScanManager.stopScan()
      ↓
4. MeshManager.combinedMesh() → MDLAsset
      ↓
5. ExportManager.exportAsset(asset, format: .stl, named: "objeto")
      ↓
6. Enviar a Ultimaker Cura / PrusaSlicer via AirDrop
```

---

## Pipeline 3 — Digital Twin profesional

**Objetivo:** Gemelo digital completo de un espacio, texturizado y con persistencia.

```
1. ScanManager.startFullScan(arView)
   config: mesh + clasificación + texturizado automático + depth map
      ↓
2. MeshManager acumula ARMeshAnchors
      ↓
3. Texturizado: config.environmentTexturing = .automatic (automático)
      ↓
4. Clasificación: MeshManager.classification(of:in:) por cara
      ↓
5. ExportManager.exportAsset(combinedMesh, format: .usdz)
      ↓
6. WorldMapManager.saveWorldMap → persistencia
      ↓
7. (Opcional) sync con cloud → Digital Twin actualizable
```

---

## Pipeline 4 — Medición de distancias profesional

**Objetivo:** Medir distancias exactas entre dos puntos con precisión ±5mm.

```
1. ScanManager.startFullScan(arView)
      ↓
2. Usuario toca punto A en pantalla
   → MeasurementManager.getWorldPoint(at: pointA, arView: arView) → SIMD3<Float>
      ↓
3. Usuario toca punto B
   → MeasurementManager.getWorldPoint(at: pointB, arView: arView) → SIMD3<Float>
      ↓
4. MeasurementManager.formattedDistance(from: pointA, to: pointB)
   → "2.35 m" o "47 cm"
      ↓
5. (Opcional) MeasurementManager.addPoint() acumular para área total
   → MeasurementManager.polygonArea(points:) → m²
```

---

## Pipeline 5 — Escaneo colaborativo multiusuario

**Objetivo:** Dos iPhones escaneando la misma habitación simultáneamente.

```
iPhone A                           iPhone B
    ↓                                  ↓
ScanManager.startFullScan()        ScanManager.startFullScan()
config.isCollaborationEnabled = true
    ↓                                  ↓
ARSessionDelegate                  ARSessionDelegate
didOutputCollaborationData         didOutputCollaborationData
    ↓                                  ↓
MultipeerConnectivity.send()  ←→   MultipeerConnectivity.send()
    ↓                                  ↓
session.update(with: data)         session.update(with: data)
    ↓
Ambos ven el mismo mesh unificado
    ↓
ExportManager (desde cualquier dispositivo)
```

---

## Pipeline 6 — Persistencia y re-scan inteligente

**Objetivo:** Detectar cambios en una habitación respecto a un escaneo previo.

```
1. Sesión 1: escanear habitación
      ↓
2. WorldMapManager.saveWorldMap(named: "salon_v1")
      ↓
   [Pasan días — habitación cambia]
      ↓
3. Sesión 2: cargar mapa guardado
   let map = WorldMapManager.shared.loadWorldMap(named: "salon_v1")
   WorldMapManager.shared.restoreSession(from: map, session: session)
      ↓
4. ARKit localiza el dispositivo en el mapa guardado automáticamente
      ↓
5. Nuevo mesh sobre el mapa restaurado → comparar anchors
      ↓
6. Anchors nuevos = cambios detectados → alertar al usuario
      ↓
7. WorldMapManager.saveWorldMap(named: "salon_v2")
```

---

## Pipeline 7 — App de accesibilidad (personas ciegas)

**Objetivo:** Guía de navegación con audio espacial y detección de obstáculos.

```
1. ScanManager.startFullScan(arView)
   + config.frameSemantics.insert(.personSegmentation)
      ↓
2. Cada frame: DepthManager.depth(at: center, in: frame)
      ↓
3. Si depth < 0.5m → AVSpeechSynthesizer.speak("Obstáculo muy cerca")
   Si depth < 1.0m → AVSpeechSynthesizer.speak("Obstáculo a X cm")
      ↓
4. NavigationManager.createPathGraph(points: floorPoints)
      ↓
5. NavigationManager.findPath(from: currentPos, to: destination)
      ↓
6. Audio espacial (AVAudioEngine 3D) guía al usuario paso a paso
```

---

## Pipeline 8 — Inventario de almacén

**Objetivo:** Contar y medir cajas/objetos automáticamente.

```
1. ScanManager.startFullScan(arView)
      ↓
2. ARSessionDelegate.didAdd anchors → MeshManager
      ↓
3. AIManager.detectObjects(in: frame) → [VNRecognizedObjectObservation]
      ↓
4. Por cada objeto detectado:
   → bounding box en pantalla
   → raycast 4 esquinas → puntos 3D
   → calcular volumen (largo × ancho × alto)
      ↓
5. Tabla de inventario:
   Objeto | Dimensiones | Volumen (m³) | Confianza
      ↓
6. ExportManager → exportar Excel / CSV
```

---

## Comparativa apps profesionales

| App | Pipeline principal | Diferenciador |
|-----|-------------------|---------------|
| **Polycam** | ARKit mesh → ModelIO → OBJ/USDZ | Texturizado fotorrealista |
| **MagicPlan** | RoomPlan → CapturedRoom → DXF/PDF | Plano 2D automático + mediciones |
| **Scaniverse** | ARKit mesh → nube de puntos → PLY | Densidad máxima de puntos |
| **IKEA Place** | Plane detection + occlusion | Oclusión perfecta objetos AR |
| **Canvas** | RoomPlan + exportación Revit | BIM / IFC directo |

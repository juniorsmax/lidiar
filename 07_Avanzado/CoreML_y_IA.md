# 07 — Integración avanzada: CoreML, Metal, detección de personas, navegación

---

## CoreML + Vision — clasificación de materiales y objetos

### Qué permite
- Identificar materiales (madera, cemento, ladrillo, vidrio)
- Contar y clasificar objetos automáticamente
- Detectar defectos (grietas, humedades)
- Modo inventario automático

### Pipeline básico

```swift
import CoreML
import Vision
import ARKit

class AIManager {

    static let shared = AIManager()

    // Cargar modelo CoreML (entrenar propio o usar Vision built-in)
    private lazy var classificationRequest: VNCoreMLRequest? = {
        guard let model = try? VNCoreMLModel(for: MobileNetV2().model) else { return nil }
        return VNCoreMLRequest(model: model) { request, error in
            self.handleClassification(request: request)
        }
    }()

    // Analizar frame actual
    func analyzeFrame(_ frame: ARFrame) {
        let pixelBuffer = frame.capturedImage

        let handler = VNImageRequestHandler(
            cvPixelBuffer: pixelBuffer,
            orientation: .right,
            options: [:]
        )

        DispatchQueue.global(qos: .userInitiated).async {
            guard let request = self.classificationRequest else { return }
            try? handler.perform([request])
        }
    }

    private func handleClassification(request: VNRequest) {
        guard let results = request.results as? [VNClassificationObservation] else { return }

        let topResults = results.prefix(3).map {
            "\($0.identifier): \(String(format: "%.0f%%", $0.confidence * 100))"
        }

        DispatchQueue.main.async {
            print("Clasificación: \(topResults.joined(separator: ", "))")
        }
    }

    // Detección de objetos con bounding box
    func detectObjects(in frame: ARFrame,
                       completion: @escaping ([VNRecognizedObjectObservation]) -> Void) {

        let request = VNDetectRectanglesRequest { req, _ in
            let observations = req.results as? [VNRecognizedObjectObservation] ?? []
            DispatchQueue.main.async { completion(observations) }
        }

        let handler = VNImageRequestHandler(
            cvPixelBuffer: frame.capturedImage,
            options: [:]
        )

        DispatchQueue.global(qos: .background).async {
            try? handler.perform([request])
        }
    }
}
```

### Modelos recomendados (descargables de Apple)

| Modelo | Uso |
|--------|-----|
| `MobileNetV2` | Clasificación general de objetos |
| `YOLOv3` | Detección de objetos con bounding box |
| `FCRN-DepthPrediction` | Estimación de profundidad sin LiDAR |
| Modelo propio entrenado | Clasificación de materiales específicos |

---

## Detección de personas

```swift
config.frameSemantics.insert(.personSegmentation)
// o con profundidad:
config.frameSemantics.insert(.personSegmentationWithDepth)
```

**Acceso a la máscara:**
```swift
if let personMask = frame.segmentationBuffer {
    // CVPixelBuffer con máscara binaria de la persona
    // 255 = persona, 0 = fondo
}
```

**Casos de uso:**
- Apps de fitness (análisis de postura)
- Rehabilitación (tracking de movimiento)
- Detección de obstáculos para personas ciegas
- Avatares AR en tiempo real

---

## Metal GPU — render de alto rendimiento

### Cuándo usar Metal directamente
- Necesitas >60 FPS con meshes muy densos
- Shaders personalizados (efectos visuales)
- Procesamiento masivo de nube de puntos
- Visualizaciones científicas del depth map

### Setup mínimo MetalKit

```swift
import MetalKit

class MetalRenderer: NSObject, MTKViewDelegate {

    let device: MTLDevice
    let commandQueue: MTLCommandQueue

    init(view: MTKView) {
        self.device = MTLCreateSystemDefaultDevice()!
        self.commandQueue = device.makeCommandQueue()!
        super.init()
        view.device = device
        view.delegate = self
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let descriptor = view.currentRenderPassDescriptor,
              let buffer = commandQueue.makeCommandBuffer(),
              let encoder = buffer.makeRenderCommandEncoder(descriptor: descriptor)
        else { return }

        // Aquí va el código de render custom
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
    }
}
```

---

## Detección de iluminación del entorno

```swift
// Disponible en todos los frames ARKit
if let lightEstimate = frame.lightEstimate {
    let intensity = lightEstimate.ambientIntensity       // lúmenes
    let colorTemp = lightEstimate.ambientColorTemperature // Kelvin
    print("Luz: \(intensity) lm, \(colorTemp) K")
}
```

**Uso:** Calibrar automáticamente el color del texturizado para que coincida con la luz real.

---

## Verticales de negocio avanzadas

### Accesibilidad — guía para personas ciegas

```swift
// Detectar obstáculos por debajo de 1.5m
func detectObstacles(in frame: ARFrame) -> [String] {
    var alerts: [String] = []

    guard let depthMap = frame.sceneDepth?.depthMap else { return alerts }
    let depth = DepthManager.shared.depth(at: CGPoint(x: 0.5, y: 0.5),
                                          in: frame,
                                          viewSize: CGSize(width: 1, height: 1)) ?? 10

    if depth < 0.5 { alerts.append("Obstáculo muy cerca: \(String(format: "%.0f cm", depth * 100))") }
    if depth < 1.0 { alerts.append("Obstáculo a \(String(format: "%.0f cm", depth * 100))") }

    return alerts
}
```

### Inspección técnica de edificios

```swift
// Clasificar superficies y buscar anomalías
func inspectSurfaces(anchors: [ARMeshAnchor]) -> InspectionReport {
    let walls  = MeshManager.shared.anchorsMatching(classification: .wall)
    let floors = MeshManager.shared.anchorsMatching(classification: .floor)

    return InspectionReport(
        wallCount:  walls.count,
        floorCount: floors.count,
        timestamp:  Date()
    )
}
```

### Modo inventario — cálculo de volumen automático

```swift
// Bounding box de objeto = largo × ancho × alto
func calculateVolume(anchor: ARMeshAnchor) -> Float {
    let geometry = anchor.geometry
    var minBound = SIMD3<Float>( Float.greatestFiniteMagnitude, Float.greatestFiniteMagnitude, Float.greatestFiniteMagnitude)
    var maxBound = SIMD3<Float>(-Float.greatestFiniteMagnitude,-Float.greatestFiniteMagnitude,-Float.greatestFiniteMagnitude)

    for i in 0..<geometry.vertices.count {
        let ptr = geometry.vertices.buffer.contents()
            .advanced(by: i * geometry.vertices.stride)
        let v = ptr.load(as: SIMD3<Float>.self)
        minBound = min(minBound, v)
        maxBound = max(maxBound, v)
    }

    let dims = maxBound - minBound
    return dims.x * dims.y * dims.z // m³
}
```

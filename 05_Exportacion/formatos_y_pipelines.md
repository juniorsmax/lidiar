# 05 — Exportación profesional: formatos y pipelines

---

## Formatos disponibles y sus usos

| Formato | Framework | Uso principal | Requiere librería externa |
|---------|-----------|---------------|--------------------------|
| **USDZ** | RoomPlan / ModelIO | AR Quick Look, compartir, RealityKit | No |
| **OBJ** | ModelIO | Blender, Maya, impresoras 3D, CAD | No |
| **PLY** | ModelIO | Nube de puntos, investigación, MeshLab | No |
| **STL** | ModelIO | Impresión 3D (Ultimaker, Prusa, etc.) | No |
| **DXF** | Manual / externo | AutoCAD, ArchiCAD, planos técnicos | Sí (ver pipeline) |
| **IFC** | Externo | BIM, Revit, industria AEC | Sí |
| **GLTF/GLB** | Conversión | Web 3D, Three.js, Babylon.js | Sí (conversión desde OBJ) |

---

## Pipeline por formato

### USDZ desde RoomPlan (más sencillo)

```swift
// RoomPlan exporta directamente
try room.export(to: url) // .usdz
```

### OBJ / PLY / STL desde ARKit mesh

```swift
// 1. Extraer mesh de ARMeshAnchor
let mdlMesh = MeshManager.shared.extractMesh(from: anchor)

// 2. Crear asset
let asset = MDLAsset()
asset.add(mdlMesh)

// 3. Exportar
let url = URL(fileURLWithPath: "scan.obj") // cambiar extensión = cambiar formato
try asset.export(to: url)
```

**Formatos válidos para MDLAsset.export():**
- `.obj` → Wavefront OBJ
- `.ply` → Stanford PLY
- `.stl` → Stereolithography STL
- `.usdz` → Universal Scene Description

### DXF desde RoomPlan (pipeline manual)

```
CapturedRoom
  → room.walls              (array de paredes con transform + dimensions)
  → wall.transform          (posición y orientación en espacio 3D)
  → wall.dimensions.x       (largo de la pared)
  → convertir a líneas 2D   (proyectar X,Z ignorando Y)
  → generar texto DXF       (formato ASCII estándar)
  → guardar como .dxf
```

Estructura DXF mínima:
```
0
SECTION
2
ENTITIES
0
LINE
8
0
10
<x1>
20
<y1>
30
0.0
11
<x2>
21
<y2>
31
0.0
0
ENDSEC
0
EOF
```

Ver implementación completa: `03_Managers/08_ExportManager.swift` → `generateDXF()`

### IFC / BIM (pipeline externo)

```
CapturedRoom (USDZ)
  → herramienta de conversión externa
  → IFC 2x3 o IFC 4
  → importar en Revit / ArchiCAD
```

Opciones de conversión:
- IfcOpenShell (Python, open source)
- xBIM Toolkit (.NET)
- Speckle (API cloud)

### GLTF/GLB para web

```
OBJ exportado por ModelIO
  → obj2gltf (Node.js, open source)
  → GLTF 2.0 / GLB
  → Three.js / Babylon.js / model-viewer
```

---

## Exportación progresiva (mientras se escanea)

```swift
// No esperar a terminar el escaneo — exportar anchor por anchor
func exportIncremental(anchor: ARMeshAnchor) {
    let mesh = MeshManager.shared.extractMesh(from: anchor)
    let name = "scan_\(Date().timeIntervalSince1970)"
    ExportManager.shared.exportOBJ(mesh: mesh, named: name)
}
```

---

## Compartir archivo exportado

```swift
let url = ExportManager.shared.exportOBJ(mesh: mesh, named: "habitacion")!
let activityVC = UIActivityViewController(activityItems: [url], applicationActivities: nil)
present(activityVC, animated: true)
```

---

## Validar formato antes de exportar

```swift
let supportedExtensions = MDLAsset.canExportFileExtension
// Devuelve true/false para cualquier extensión
MDLAsset.canExportFileExtension("obj")   // true
MDLAsset.canExportFileExtension("dxf")  // false — manual
MDLAsset.canExportFileExtension("ifc")  // false — externo
```

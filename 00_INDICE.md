# LiDAR iOS — Guía Técnica Completa
> Arquitectura profesional multipropósito — nivel ingeniería
> Referencia: Polycam, MagicPlan, Scaniverse, IKEA Place

---

## Flujo de implementación recomendado

```
01_Fundamentos      → APIs disponibles, qué activa cada una
02_Arquitectura     → Estructura del proyecto Xcode
03_Managers         → Código base de cada módulo (en orden de dependencia)
04_Render           → ARView, MeshRenderer, PlanRenderer, PBR
05_Exportacion      → OBJ, USDZ, PLY, STL, DXF, BIM/IFC
06_Persistencia     → ARWorldMap, colaboración multiusuario
07_Avanzado         → CoreML, Metal, detección personas, navegación indoor
08_Pipelines        → Flujos completos por caso de uso
09_Errores_y_Optimizacion → Errores frecuentes, memoria, batería, fallbacks
```

---

## Orden de lectura recomendado

1. `01_Fundamentos/APIs.md` — qué puedes hacer y con qué API
2. `02_Arquitectura/estructura_proyecto.md` — cómo organizar Xcode
3. `03_Managers/01_ScanManager.swift` — arrancar desde aquí
4. `03_Managers/02_MeshManager.swift`
5. `03_Managers/03_RoomPlanManager.swift`
6. `03_Managers/04_MeasurementManager.swift`
7. `03_Managers/05_WorldMapManager.swift`
8. `03_Managers/06_NavigationManager.swift`
9. `03_Managers/07_ExportManager.swift`
10. `04_Render/` — render y planos 2D
11. `05_Exportacion/` — formatos y pipelines de exportación
12. `06_Persistencia/` — guardar y restaurar entornos
13. `07_Avanzado/` — IA, Metal, PBR
14. `08_Pipelines/` — casos de uso completos
15. `09_Errores_y_Optimizacion/` — antes de subir a producción

---

## Dispositivos compatibles con LiDAR

| Dispositivo | LiDAR | RoomPlan | ARKit Mesh |
|-------------|-------|----------|------------|
| iPhone 12 Pro / Pro Max | ✓ | ✓ (iOS 16+) | ✓ |
| iPhone 13 Pro / Pro Max | ✓ | ✓ | ✓ |
| iPhone 14 Pro / Pro Max | ✓ | ✓ | ✓ |
| iPhone 15 Pro / Pro Max | ✓ | ✓ | ✓ |
| iPhone 16 Pro / Pro Max | ✓ | ✓ | ✓ |
| iPad Pro 2020+ | ✓ | ✓ | ✓ |
| iPhone 11 y anteriores | ✗ | ✗ | Parcial |

**Siempre validar en código antes de activar:**
```swift
ARWorldTrackingConfiguration.supportsSceneReconstruction(.meshWithClassification)
```

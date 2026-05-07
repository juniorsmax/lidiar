// ScanManager.swift
// Motor base del escaneo universal.
// Punto de entrada único para la sesión ARKit.
// Activa simultáneamente: mesh 3D, clasificación, depth map, detección de planos.

import ARKit
import RealityKit

class ScanManager {

    static let shared = ScanManager()

    var session: ARSession?

    // MARK: - Escaneo completo (modo profesional)

    func startFullScan(arView: ARView) {

        session = arView.session

        let config = ARWorldTrackingConfiguration()

        // Validar soporte antes de activar — OBLIGATORIO
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.meshWithClassification) {
            config.sceneReconstruction = .meshWithClassification
        } else if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            config.sceneReconstruction = .mesh
        }

        // Texturizado automático del entorno real
        config.environmentTexturing = .automatic

        // Depth map — acceso píxel por píxel
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) {
            config.frameSemantics = [.sceneDepth, .smoothedSceneDepth]
        }

        // Detección de planos horizontales y verticales
        config.planeDetection = [.horizontal, .vertical]

        arView.session.run(config)
    }

    // MARK: - Modo rápido (solo planos, sin mesh pesado)

    func startFastScan(arView: ARView) {

        session = arView.session

        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        config.environmentTexturing = .none

        arView.session.run(config)
    }

    // MARK: - Modo depth map únicamente

    func startDepthOnlyScan(arView: ARView) {

        session = arView.session

        let config = ARWorldTrackingConfiguration()

        if ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) {
            config.frameSemantics = [.sceneDepth, .smoothedSceneDepth]
        }

        arView.session.run(config)
    }

    // MARK: - Parar sesión

    func stopScan() {
        session?.pause()
    }

    // MARK: - Reiniciar sesión limpiando anchors

    func resetScan(arView: ARView) {
        let config = ARWorldTrackingConfiguration()
        arView.session.run(config, options: [.resetTracking, .removeExistingAnchors])
    }

    // MARK: - Fallback para dispositivos sin LiDAR

    func startFallbackScan(arView: ARView) {
        // Modo cámara pura para iPhone 11 y anteriores
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        arView.session.run(config)
    }
}

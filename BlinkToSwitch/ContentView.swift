//
//  ContentView.swift
//  BlinkToSwitch
//
//  Created by Mekala Vamsi Krishna on 9/2/25.
//

import SwiftUI

import Cocoa
import AVFoundation
import Vision

class BlinkDetector: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let session = AVCaptureSession()
    private var blinkCount = 0
    private var lastBlinkTime = Date()
    
    override init() {
        super.init()
        setupCamera()
    }
    
    private func setupCamera() {
        session.sessionPreset = .medium

        guard let device = AVCaptureDevice.default(for: .video) else {
            print("❌ No camera device found")
            return
        }
        
        do {
            let input = try AVCaptureDeviceInput(device: device)
            session.addInput(input)
            print("✅ Camera input added: \(device.localizedName)")
        } catch {
            print("❌ Failed to create camera input: \(error)")
            return
        }

        let output = AVCaptureVideoDataOutput()
        output.setSampleBufferDelegate(self, queue: DispatchQueue(label: "videoQueue"))
        session.addOutput(output)
        
        print("▶️ Starting camera session…")
        session.startRunning()
    }

    
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        
        let request = VNDetectFaceLandmarksRequest { req, err in
            guard let results = req.results as? [VNFaceObservation] else { return }
            for face in results {
                if let landmarks = face.landmarks, let leftEye = landmarks.leftEye, let rightEye = landmarks.rightEye {
                    if self.isBlinking(leftEye: leftEye, rightEye: rightEye) {
                        self.registerBlink()
                    }
                }
            }
        }
        
        try? VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:]).perform([request])
    }
    
    private func isBlinking(leftEye: VNFaceLandmarkRegion2D, rightEye: VNFaceLandmarkRegion2D) -> Bool {
        // Approximation: if eye height is very small, it’s a blink
        func eyeHeight(_ eye: VNFaceLandmarkRegion2D) -> CGFloat {
            guard eye.pointCount >= 2 else { return 1.0 }
            let top = eye.normalizedPoints.max(by: { $0.y < $1.y })!
            let bottom = eye.normalizedPoints.min(by: { $0.y < $1.y })!
            return top.y - bottom.y
        }
        return eyeHeight(leftEye) < 0.02 && eyeHeight(rightEye) < 0.02
    }
    
    private func registerBlink() {
        let now = Date()
        if now.timeIntervalSince(lastBlinkTime) < 0.5 {
            blinkCount += 1
        } else {
            blinkCount = 1
        }
        lastBlinkTime = now
        
        print("Blink detected. Count: \(blinkCount)")
        
        if blinkCount == 2 {
            print("Double blink detected → triggering Cmd+Tab")
            DispatchQueue.main.async {
                self.triggerCmdTab()
            }
            blinkCount = 0
        }
    }

    
    private func triggerCmdTab() {
        let src = CGEventSource(stateID: .hidSystemState)
        
        // Press Cmd down
        let cmdDown = CGEvent(keyboardEventSource: src, virtualKey: 0x37, keyDown: true) // 0x37 = Command
        cmdDown?.post(tap: .cghidEventTap)
        
        // Press Tab down
        let tabDown = CGEvent(keyboardEventSource: src, virtualKey: 0x30, keyDown: true) // 0x30 = Tab
        tabDown?.flags = .maskCommand
        tabDown?.post(tap: .cghidEventTap)
        
        // Release Tab
        let tabUp = CGEvent(keyboardEventSource: src, virtualKey: 0x30, keyDown: false)
        tabUp?.flags = .maskCommand
        tabUp?.post(tap: .cghidEventTap)
        
        // Release Cmd
        let cmdUp = CGEvent(keyboardEventSource: src, virtualKey: 0x37, keyDown: false)
        cmdUp?.post(tap: .cghidEventTap)
        
        print("✅ Cmd+Tab triggered")
    }

}

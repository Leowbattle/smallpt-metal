//
//  ViewController.swift
//  smallpt-metal
//
//  Created by Leo Battle on 25/08/2025.
//

import Cocoa
import Metal
import MetalKit

class ViewController: NSViewController, RendererDelegate {
    @IBOutlet var mtkView: MTKView!
    var renderer: Renderer!
    
    override func viewDidLoad() {
        super.viewDidLoad()

        mtkView.device = MTLCreateSystemDefaultDevice()
        renderer = Renderer(device: mtkView.device!)
        mtkView.delegate = renderer
        mtkView.enableSetNeedsDisplay = false
        mtkView.isPaused = false
        
        renderer.mtkView(mtkView, drawableSizeWillChange: mtkView.drawableSize)
        
        renderer.delegate = self
        
        bouncesSlider.maxValue = 4
        bouncesSlider.numberOfTickMarks = Int(bouncesSlider.maxValue + 1)
        bouncesSlider.integerValue = 3
    }
    
    @IBOutlet weak var samplesLabel: NSTextField!
    @IBOutlet weak var bouncesSlider: NSSlider!
    
    @IBAction func visualiseBounces(_ sender: NSButton) {
        renderer.visualiseBounces = sender.state == .on ? true : false
    }
    
    @IBAction func sliderMoved(_ sender: Any) {
        renderer.maxBounces = bouncesSlider.integerValue
        renderer.frameIndex = 0
    }
    
    func frameRendered(renderer: Renderer) {
        samplesLabel.stringValue = "Samples: \(renderer.frameIndex)"
    }
}


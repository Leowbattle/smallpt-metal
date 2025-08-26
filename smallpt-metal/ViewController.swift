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
        
        bouncesSlider.minValue = 1
        bouncesSlider.maxValue = 4
        bouncesSlider.numberOfTickMarks = Int(bouncesSlider.maxValue)
        bouncesSlider.integerValue = 3
    }
    
    @IBOutlet weak var bouncesLabel: NSTextField!
    @IBOutlet weak var samplesLabel: NSTextField!
    @IBOutlet weak var bouncesSlider: NSSlider!
    
    @IBAction func visualiseBounces(_ sender: NSButton) {
        renderer.visualiseBounces = sender.state == .on ? true : false
    }
    
    @IBAction func sliderMoved(_ sender: Any) {
        bouncesLabel.stringValue = "Max Bounces: \(bouncesSlider.integerValue - 1)"
        
        renderer.maxBounces = bouncesSlider.integerValue
        renderer.frameIndex = 0
    }
    
    @IBOutlet weak var reflectanceLabel: NSTextField!
    @IBAction func reflectanceChanged(_ sender: NSSlider) {
        renderer.frameIndex = 0
        renderer.reflectance = sender.floatValue
        reflectanceLabel.stringValue = "Reflectance: \(sender.floatValue)"
    }
    
    func frameRendered(renderer: Renderer) {
        samplesLabel.stringValue = "Samples: \(renderer.frameIndex)"
    }
}


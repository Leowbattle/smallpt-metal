//
//  ViewController.swift
//  smallpt-metal
//
//  Created by Leo Battle on 25/08/2025.
//

import Cocoa
import Metal
import MetalKit

class ViewController: NSViewController {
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
    }
}


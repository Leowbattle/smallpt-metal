//
//  Renderer.swift
//  smallpt-metal
//
//  Created by Leo Battle on 25/08/2025.
//

import Foundation
import Metal
import MetalKit

class Renderer : NSObject, MTKViewDelegate {
    let device: MTLDevice
    let queue: MTLCommandQueue!
    let library: MTLLibrary!
    
    var size: CGSize = CGSize()
    
    var tex: MTLTexture!
    var rtPipe: MTLComputePipelineState!
    var copyPipe: MTLRenderPipelineState!
    
    init(device: MTLDevice) {
        self.device = device
        queue = device.makeCommandQueue()
        library = device.makeDefaultLibrary()
        
        rtPipe = try! device.makeComputePipelineState(function: library.makeFunction(name: "rt_main")!)

        let copyPipeDesc = MTLRenderPipelineDescriptor()
        copyPipeDesc.vertexFunction = library.makeFunction(name: "copyVertex")!
        copyPipeDesc.fragmentFunction = library.makeFunction(name: "copyFragment")!
        copyPipeDesc.colorAttachments[0].pixelFormat = .bgra8Unorm
        copyPipe = try! device.makeRenderPipelineState(descriptor: copyPipeDesc)
    }
    
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        self.size = size
        
        let texDesc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float, width: Int(size.width), height: Int(size.height), mipmapped: false)
        texDesc.usage = .shaderRead.union(.shaderWrite)
        tex = device.makeTexture(descriptor: texDesc)
    }
    
    func draw(in view: MTKView) {
        view.clearColor = .init(red: 0.2, green: 0.3, blue: 0.3, alpha: 1.0)
        
        guard let renderPassDescriptor = view.currentRenderPassDescriptor else { return }
        
        let cmdBuffer = queue.makeCommandBuffer()!
        
        let computeEncoder = cmdBuffer.makeComputeCommandEncoder()!
        computeEncoder.setComputePipelineState(rtPipe)
        computeEncoder.setTexture(tex, index: 0)
        
        let threadsPerThreadgroup = MTLSizeMake(8, 8, 1);
        let threadgroups = MTLSizeMake((Int(size.width)  + threadsPerThreadgroup.width  - 1) / threadsPerThreadgroup.width,
                                       (Int(size.height) + threadsPerThreadgroup.height - 1) / threadsPerThreadgroup.height,
                                           1);
        computeEncoder.dispatchThreadgroups(threadgroups, threadsPerThreadgroup: threadsPerThreadgroup)
        computeEncoder.endEncoding()
        
        let renderEncoder = cmdBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor)!
        renderEncoder.setRenderPipelineState(copyPipe)
        renderEncoder.setFragmentTexture(tex, index: 0)
        renderEncoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6)
        renderEncoder.endEncoding()
        
        let drawable = view.currentDrawable!
        cmdBuffer.present(drawable)
        cmdBuffer.commit()
    }
}

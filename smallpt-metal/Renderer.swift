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
    var delegate: RendererDelegate?
    
    let device: MTLDevice
    let queue: MTLCommandQueue!
    let library: MTLLibrary!
    
    var size: CGSize = CGSize()
    var frameIndex: UInt32 = 0
    var maxBounces = 3
    var visualiseBounces = false
    var reflectance: Float = 0.5
    
    var bounceVisPipe: MTLRenderPipelineState!
    var bounceVisTex: MTLTexture!
    
    var randomTexture: MTLTexture!
    
    var tex: [MTLTexture] = []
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
        
        let bounceVisPipeDesc = MTLRenderPipelineDescriptor()
        bounceVisPipeDesc.vertexFunction = library.makeFunction(name: "copyVertex")!
        bounceVisPipeDesc.fragmentFunction = library.makeFunction(name: "visualiseBounces")!
        bounceVisPipeDesc.colorAttachments[0].pixelFormat = .bgra8Unorm
        bounceVisPipe = try! device.makeRenderPipelineState(descriptor: bounceVisPipeDesc)
    }
    
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        self.size = size
        let width = Int(size.width)
        let height = Int(size.height)
        
        frameIndex = 0
        
        print(size)
        
        let texDesc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float, width: width, height: height, mipmapped: false)
        texDesc.usage = .shaderRead.union(.shaderWrite)
        tex = [
            device.makeTexture(descriptor: texDesc)!,
            device.makeTexture(descriptor: texDesc)!
        ]
        
        texDesc.pixelFormat = .r32Uint
        texDesc.usage = .shaderRead
        randomTexture = device.makeTexture(descriptor: texDesc)
        
        var randomData: [UInt32] = Array(repeating: 0, count: width * height)
        fill_random(&randomData, Int32(randomData.count))
        randomTexture.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: randomData, bytesPerRow: width * 4)
        
        texDesc.pixelFormat = .r32Float
        texDesc.usage = .shaderRead.union(.shaderWrite)
        bounceVisTex = device.makeTexture(descriptor: texDesc)
    }
    
    func draw(in view: MTKView) {
        view.clearColor = .init(red: 0.2, green: 0.3, blue: 0.3, alpha: 1.0)
        
        guard let renderPassDescriptor = view.currentRenderPassDescriptor else { return }
        
        let cmdBuffer = queue.makeCommandBuffer()!
        
        let computeEncoder = cmdBuffer.makeComputeCommandEncoder()!
        computeEncoder.setComputePipelineState(rtPipe)
        computeEncoder.setTexture(tex[0], index: 0)
        computeEncoder.setTexture(tex[1], index: 1)
        computeEncoder.setTexture(randomTexture, index: 2)
        computeEncoder.setTexture(bounceVisTex, index: 3)
        
        var uniforms = Uniforms(frameIndex: frameIndex, maxBounces: UInt32(maxBounces), visualiseBounces: visualiseBounces ? 1 : 0, reflectance: reflectance)
        computeEncoder.setBytes(&uniforms, length: MemoryLayout<Uniforms>.size, index: 0)
        
        let threadsPerThreadgroup = MTLSizeMake(8, 8, 1);
        let threadgroups = MTLSizeMake((Int(size.width)  + threadsPerThreadgroup.width  - 1) / threadsPerThreadgroup.width,
                                       (Int(size.height) + threadsPerThreadgroup.height - 1) / threadsPerThreadgroup.height,
                                           1);
        computeEncoder.dispatchThreadgroups(threadgroups, threadsPerThreadgroup: threadsPerThreadgroup)
        computeEncoder.endEncoding()
        
        let renderEncoder = cmdBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor)!
        if visualiseBounces {
            renderEncoder.setRenderPipelineState(bounceVisPipe)
            renderEncoder.setFragmentTexture(bounceVisTex, index: 0)
            renderEncoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.size, index: 0)
            renderEncoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6)
        }
        else {
            renderEncoder.setRenderPipelineState(copyPipe)
            renderEncoder.setFragmentTexture(tex[0], index: 0)
            renderEncoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6)
        }
        
        renderEncoder.endEncoding()
        
        let drawable = view.currentDrawable!
        cmdBuffer.present(drawable)
        cmdBuffer.commit()
        
        tex.swapAt(0, 1)
        
        frameIndex += 1
        
        delegate?.frameRendered(renderer: self)
    }
}

protocol RendererDelegate {
    func frameRendered(renderer: Renderer)
}

import AppKit
import Metal
import simd

/// A character that is a real 3D model with a picture wrapped round it, bent by the same joints as the ones made of shapes.
/// It is drawn first, twice as fine as the screen, with how far away each dot is. What it wears, holds and drives is then drawn around it by the usual shader (MESH in GooseShader).
/// The files are made by tools/model.swift.
final class Model {
    let corners: MTLBuffer, indices: MTLBuffer, count: Int, picture: MTLTexture, joints: [SIMD3<Float>]
    private static var loaded: [String: Model?] = [:]
    static func named(_ name: String, _ queue: MTLCommandQueue) -> Model? {
        if let m = loaded[name] { return m }; let m = Model(name, queue); loaded[name] = .some(m); return m
    }
    static func exists(_ name: String) -> Bool { FileManager.default.fileExists(atPath: folder.appendingPathComponent(name + ".mesh").path) }
    private static var folder: URL { (Bundle.main.resourceURL ?? URL(fileURLWithPath: "Resources")).appendingPathComponent("Models") }

    private init?(_ name: String, _ queue: MTLCommandQueue) {
        guard let d = try? Data(contentsOf: Model.folder.appendingPathComponent(name + ".mesh")), d.count > 16, let i = NSImage(contentsOf: Model.folder.appendingPathComponent(name + ".jpg"))?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        func number(_ n: Int) -> Int { d.withUnsafeBytes { Int($0.loadUnaligned(fromByteOffset: n * 4, as: UInt32.self)) } }
        let v = number(0), n = number(1), j = number(2), start = 16 + j * 16, size = v * 28
        guard j >= 28, d.count == start + size + n * 4, let a = d.withUnsafeBytes({ queue.device.makeBuffer(bytes: $0.baseAddress! + start, length: size) }), let b = d.withUnsafeBytes({ queue.device.makeBuffer(bytes: $0.baseAddress! + start + size, length: n * 4) }) else { return nil }
        corners = a; indices = b; count = n
        joints = (0..<j).map { k in d.withUnsafeBytes { p in SIMD3((0..<3).map { p.loadUnaligned(fromByteOffset: 16 + k * 16 + $0 * 4, as: Float.self) }) } }
        let w = i.width, h = i.height; var dots = [UInt8](repeating: 0, count: w * h * 4)
        guard let c = CGContext(data: &dots, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        c.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h))
        let t = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: w, height: h, mipmapped: true)
        guard let x = queue.device.makeTexture(descriptor: t), let run = queue.makeCommandBuffer(), let blit = run.makeBlitCommandEncoder() else { return nil }
        x.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: dots, bytesPerRow: w * 4); blit.generateMipmaps(for: x); blit.endEncoding(); run.commit(); picture = x
    }

    /// Where each bone went: 0 body, 1 neck, 2 head, 3-14 the legs (upper, lower, foot), 15-22 the tail, 23 the root of the neck. `u` is what the shader gets.
    func bones(_ u: [SIMD4<Float>], flex: Float) -> [simd_float4x4] {
        func at(_ i: Int) -> SIMD3<Float> { [u[i].x, u[i].y, u[i].z] }
        func whole(_ r: simd_float3x3, _ o: SIMD3<Float>) -> simd_float4x4 { simd_float4x4(SIMD4(r.columns.0, 0), SIMD4(r.columns.1, 0), SIMD4(r.columns.2, 0), SIMD4(o, 1)) }
        func piece(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ side: SIMD3<Float>) -> simd_float4x4 {      // along a bone, as long as the bone is
            let l = max(length(a - b), 1e-4), y = (a - b) / l, x = normalize(cross(y, side)), z = cross(x, y); return whole(simd_float3x3(x, y * l, z), a)
        }
        let flat = matrix_identity_float3x3, ahead = SIMD3<Float>(0, 0, 1), across = at(6)
        var out = [whole(simd_float3x3(at(4) * flex, at(5) * u[12].w, across), at(7)) * whole(flat, [0, 0.80, 0]).inverse]
        // The root of his neck with the collar stays mostly with his shoulders, and the rest turns half way with his head
        let trunk = simd_float3x3(normalize(at(4)), normalize(at(5)), normalize(across)), up = normalize(at(15) - at(13)), swung = simd_quatf(from: normalize(trunk * (joints[17] - joints[16])), to: up) * simd_quatf(trunk), skull = simd_quatf(simd_float3x3(at(8), at(9), at(10)))
        let low = simd_slerp(simd_quatf(trunk), swung, 0.40), high = simd_slerp(swung, skull, 0.50)
        out.append(whole(simd_float3x3(high), at(15)) * whole(flat, joints[17]).inverse)
        out.append(whole(simd_float3x3(at(8), at(9), at(10)), at(11)) * whole(flat, joints[18]).inverse)
        for n in 0..<4 {
            let f = [24, 28, 73, 77][n], hip = at([32, 33, 81, 82][n]), knee = at(192 + n * 2), heel = at(193 + n * 2), j = Array(joints[n * 4..<n * 4 + 4])
            out.append(piece(hip, knee, across) * piece(j[0], j[1], ahead).inverse); out.append(piece(knee, heel, across) * piece(j[1], j[2], ahead).inverse)
            out.append(whole(simd_float3x3(at(f), at(f + 1), at(f + 2)), at(f + 3)) * whole(flat, j[3]).inverse)
        }
        var now = across, then = ahead      // the side of the tail is carried along it, so it never twists
        for n in 0..<8 {
            let a = at(83 + n), b = at(84 + n), c = joints[19 + n], e = joints[20 + n], y = normalize(a - b), q = normalize(c - e); now = normalize(now - y * dot(now, y)); then = normalize(then - q * dot(then, q))
            out.append(piece(a, b, now) * piece(c, e, then).inverse)
        }
        out.append(whole(simd_float3x3(low), at(13)) * whole(flat, joints[16]).inverse)
        return out
    }

    /// For the checks: how much his skin is pulled out of shape round the neck: the longest any edge there gets, against how long it was, and how many of its faces turn inside out.
    func warp(_ u: [SIMD4<Float>], flex: Float) -> (most: Float, flipped: Int, at: SIMD3<Float>) {
        let b = bones(u, flex: flex), p = corners.contents(), n = corners.length / 28, k: Float = 0.00244; var now = [SIMD3<Float>](repeating: .zero, count: n), was = now, on = [Bool](repeating: false, count: n)
        for i in 0..<n {
            let o = i * 28, f = { (j: Int) in p.loadUnaligned(fromByteOffset: o + j * 4, as: Float.self) }, r = SIMD3(f(0), f(1), f(2)), x = r.x / k + 508, y = 805 - r.y / k; was[i] = r
            let low = (1.2322 - joints[18].y) / k      // Meepso carries her head lower
            guard x > 600, x < 830, y > 300 + low, y < 520 + low else { continue }; on[i] = true; var q = SIMD4<Float>.zero
            for j in 0..<4 { let w = Float(p.load(fromByteOffset: o + 24 + j, as: UInt8.self)) / 255; if w > 0 { q += w * (b[Int(p.load(fromByteOffset: o + 20 + j, as: UInt8.self))] * SIMD4(r, 1)) } }; now[i] = [q.x, q.y, q.z]
        }
        let t = indices.contents().bindMemory(to: UInt32.self, capacity: count); var most: Float = 1, flipped = 0, at = SIMD3<Float>()
        for i in stride(from: 0, to: count, by: 3) { let v = [Int(t[i]), Int(t[i + 1]), Int(t[i + 2])]; if !on[v[0]] || !on[v[1]] || !on[v[2]] { continue }
            for (a, c) in [(0, 1), (1, 2), (2, 0)] { let l = distance(was[v[a]], was[v[c]]); if l > 0.004 { let m = distance(now[v[a]], now[v[c]]) / l; if m > most { most = m; at = was[v[a]] } } }
            func face(_ q: [SIMD3<Float>]) -> SIMD3<Float> { cross(q[v[1]] - q[v[0]], q[v[2]] - q[v[0]]) }
            let h = b[0], m = simd_float3x3(SIMD3(h.columns.0.x, h.columns.0.y, h.columns.0.z), SIMD3(h.columns.1.x, h.columns.1.y, h.columns.1.z), SIMD3(h.columns.2.x, h.columns.2.y, h.columns.2.z)); let e = face(was), g = face(now); if length(e) > 1e-6, dot(normalize(m * e), normalize(g + 1e-12)) < -0.3 { flipped += 1 }
        }
        return (most, flipped, [at.x / k + 508, 805 - at.y / k, at.z / k])
    }

    static let shader = """
#include <metal_stdlib>
using namespace metal;
struct Corner { packed_float3 p; char4 n; ushort2 uv; uchar4 bone, much; };
struct Dot { float4 pos [[position]]; float3 n, p, rest; float2 uv; float away; };
struct Seen { float4 color [[color(0)]]; float away [[color(1)]]; };
vertex Dot modelV(uint i [[vertex_id]], const device Corner* all [[buffer(0)]], constant float4x4* bone [[buffer(1)]], constant float4* u [[buffer(2)]]) {
    Corner c = all[i]; float4 p = float4(c.p,1); float4 m = float4(c.much)/255; float4x4 M = bone[c.bone.x]*m.x+bone[c.bone.y]*m.y+bone[c.bone.z]*m.z+bone[c.bone.w]*m.w;
    Dot o; float3 w = (M*p).xyz; o.p = w; o.rest = c.p; o.uv = float2(c.uv)/65535; float3 n = float3(c.n.xyz)/127; o.n = M[0].xyz*n.x/length_squared(M[0].xyz)+M[1].xyz*n.y/length_squared(M[1].xyz)+M[2].xyz*n.z/length_squared(M[2].xyz);
    o.away = 2.4-dot(w,u[2].xyz); float2 s = float2((dot(w,u[0].xyz)-u[3].w)/u[3].x+0.5, (dot(w,u[1].xyz)-u[3].y)/u[3].x); o.pos = float4(s*2-1,o.away/4.8,1); return o;
}
fragment Seen modelF(Dot in [[stage_in]], constant float4* u [[buffer(0)]], constant float4* eye [[buffer(1)]], texture2d<float> pic [[texture(0)]]) {
    constexpr sampler s(filter::linear, mip_filter::linear, max_anisotropy(4)); float3 c = pic.sample(s,in.uv).xyz, n = normalize(in.n), rz = u[2].xyz;
    // His lids come down over his eyes in the color of his fur, with a dark line where they meet
    float3 q = float3(in.rest.xy,abs(in.rest.z))-eye[0].xyz; float R = eye[0].w, open = saturate(u[12].y), r = length(q)/R;
    if (r < 1.25) { float lid = mix(-0.62,1.3,open)*R+0.25*R*(1-open)*pow(q.z/R,2.0)*2, y = q.y; float in1 = 1-smoothstep(1.0,1.25,r);
        c = mix(c, eye[1].xyz*(0.92+0.16*saturate(q.y/R)), in1*smoothstep(lid-0.03*R,lid+0.10*R,y)*step(open,0.95)); c = mix(c, float3(0.16,0.08,0.05), in1*(1-smoothstep(0.10*R,0.24*R,abs(y-lid)))*(1-smoothstep(0.75,1.0,abs(q.z)/R))*step(open,0.95)); }
    float2 k = float2(u[0].w,u[1].w); float up = dot(n.xy,k), view = saturate(dot(n,rz));
    float light = smoothstep(-0.85,0.95,up*0.80+0.42*view); c *= mix(float3(0.50,0.42,0.46), float3(1.10,1.06,1.02), light);
    float w = u[35].z; float a = w < 0.02 ? 1 : mix(1.0, 0.16, w*(1-smoothstep(0.125,0.155,in.p.y)));
    Seen o; o.color = float4(saturate(c)*a,a); o.away = in.away; return o;
}
"""
}

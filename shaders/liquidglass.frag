#version 440
// liquidglass.frag — a rounded glass slab with a domed bevel, after the
// "Liquid Glass" look of lerp (github.com/thelerp/mac). Written from scratch for aqua.
//
// The slab is a rounded box. Inside a `bezel`-wide band along the edge the
// surface curves down like a quarter circle. That curve gives a normal, which is
// used to:
//   - refract the backdrop (crown glass, IOR ~1.52): the edge pulls the image
//     inward, splitting it into R/G/B (dispersion), with a slight magnification
//     in the middle;
//   - light it like macOS 26 glass: a crisp ~1px rim all round, brightest where the
//     edge faces the light (top-left) and again on the far side (bottom-right, light
//     leaving the glass), a short Fresnel glow inside the rim, and a faint sheen
//     near the top. With a backdrop, the edge away from the light also darkens a little.
// The drop shadow is drawn here too, and only outside the slab: a shadow under
// translucent glass would grey the glass itself.
//
// hasBackdrop = 0 → overlay mode: no texture. The body is `tint` (the
//                    compositor's blur shows through it); only the lighting is drawn.
// hasBackdrop = 1 → `src` is the backdrop (the wallpaper), `srcRect` is where it
//                    lies in this item's pixels, and the body is the refracted backdrop.
//
// Output is premultiplied. Compile: scripts/build-shaders.sh

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec2  itemSize;     // shader item, px (glass + 2 * pad)
    vec2  glassSize;    // the slab, px
    float pad;          // margin around the slab inside the item
    float radius;       // corner radius, px
    float bezel;        // width of the curved band, px
    float refraction;   // how far the edge bends the backdrop, px
    float dispersion;   // 0..0.5, R/B split as a fraction of the bend
    float magnify;      // centre magnification, 0..0.2
    float blurPx;       // backdrop blur radius, px
    float saturation;   // backdrop saturation, 1 = unchanged
    vec4  tint;         // body colour; .a = opacity (overlay) or tint mix (backdrop)
    float dark;         // 0 light theme, 1 dark theme
    float rim;          // highlight strength, 0..2
    float grain;        // dither noise amplitude
    float hasBackdrop;
    vec4  srcRect;      // backdrop rect in item px: x, y, w, h
    vec2  lightDir;     // direction the light travels (screen space, y down)
    float shadow;       // drop shadow opacity (0 = none); needs pad >= ~20
    float sheen;        // top-lit brightening of the body, 0..0.2
    float lift;         // light added on top of whatever is behind (Glass brightness), 0..0.3
};

layout(binding = 1) uniform sampler2D src;

float sdRoundBox(vec2 p, vec2 halfSize, float r) {
    vec2 q = abs(p) - halfSize + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

vec3 backdrop(vec2 px, float lod) {
    vec2 uv = clamp((px - srcRect.xy) / max(srcRect.zw, vec2(1.0)), vec2(0.0005), vec2(0.9995));
    vec4 s = textureLod(src, uv, lod);
    return s.a > 0.001 ? s.rgb / s.a : vec3(0.0);
}

// A blur from four rotated taps on a mip level. The rotation per pixel hides the mip blocks.
vec3 blurred(vec2 px, float lod, float spread) {
    float a = hash12(floor(px)) * 6.2831853;
    vec2 d1 = vec2(cos(a), sin(a)) * spread;
    vec2 d2 = vec2(-d1.y, d1.x);
    return 0.25 * (backdrop(px + d1, lod) + backdrop(px - d1, lod)
                 + backdrop(px + d2, lod) + backdrop(px - d2, lod));
}

void main() {
    vec2 px = qt_TexCoord0 * itemSize;
    vec2 hs = glassSize * 0.5;
    vec2 p  = px - vec2(pad) - hs;
    float r = min(radius, min(hs.x, hs.y));

    float sd = sdRoundBox(p, hs, r);
    float cov = clamp(0.5 - sd, 0.0, 1.0);

    // Soft, slightly lowered shadow; zero inside the slab.
    // Reaches ~18px below, ~14px to the sides (keep Appearance.glassShadowReach above that).
    float sds = sdRoundBox(p - vec2(0.0, 4.0), hs, r);
    float sh = shadow * pow(1.0 - smoothstep(-4.0, 14.0, sds), 2.0) * (1.0 - cov);
    if (cov <= 0.0) { fragColor = vec4(0.0, 0.0, 0.0, sh) * qt_Opacity; return; }
    float depth = max(-sd, 0.0);                       // px from the edge, inward

    // Outward direction of the nearest edge. Along the straight sides the two
    // axes are blended across the diagonal so the bevel has no mitre crease.
    vec2 sgn = vec2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0);
    vec2 q = abs(p) - hs + r;
    vec2 g;
    if (q.x > 0.0 && q.y > 0.0) {
        g = normalize(q);
    } else {
        float k = max(bezel * 0.5, 2.0);
        float w = smoothstep(-k, k, q.x - q.y);
        g = normalize(vec2(w, 1.0 - w));
    }
    g *= sgn;

    // Quarter-circle bevel: height h(t) = sqrt(1 - (1-t)^2), t = 0 at the edge, 1 on the plateau.
    float bz = max(bezel, 1.0);
    float t = clamp(depth / bz, 0.0, 1.0);
    float s = 1.0 - t;
    float slope = min(s / sqrt(max(1.0 - s * s, 1e-3)), 3.5);
    vec3 n = normalize(vec3(g * slope, 1.0));

    float darkT = clamp(dark, 0.0, 1.0);
    vec3 col;
    float alpha;

    if (hasBackdrop > 0.5) {
        vec3 rd = refract(vec3(0.0, 0.0, -1.0), n, 1.0 / 1.52);
        vec2 bend = rd.xy / max(-rd.z, 0.35) * refraction;
        vec2 base = px - p * magnify;                   // sample closer to the centre: magnified
        float lod = blurPx <= 0.01 ? 0.0 : clamp(log2(blurPx * 0.5 + 1.0), 0.0, 6.0);
        float spread = blurPx * 0.35;

        float d = clamp(dispersion, 0.0, 0.5);
        vec3 img;
        if (d < 1e-3 || dot(bend, bend) < 0.25) {
            img = blurred(base + bend, lod, spread);
        } else {
            // Blue bends most, red least; green sits between and keeps the luminance.
            img.r = blurred(base + bend * (1.0 - d), lod, spread).r;
            img.g = blurred(base + bend, lod, spread).g;
            img.b = blurred(base + bend * (1.0 + d), lod, spread).b;
        }
        float luma = dot(img, vec3(0.2126, 0.7152, 0.0722));
        img = mix(vec3(luma), img, saturation);
        col = mix(img, tint.rgb, clamp(tint.a, 0.0, 0.95));
        alpha = 1.0;
    } else {
        // Overlay: the body is the tint. The glass is a little denser at its
        // curved edge, so the bevel gets a touch more of it.
        col = tint.rgb;
        alpha = clamp(tint.a + (1.0 - t) * 0.06, 0.0, 1.0);
    }

    // Sheen: the top of the slab catches a little more light.
    float top = 1.0 - smoothstep(0.0, max(glassSize.y * 0.55, 1.0), p.y + hs.y);
    float sh2 = sheen * top * top;
    col = mix(col, vec3(1.0), sh2);
    alpha = alpha + sh2 * (1.0 - alpha);

    // ── Light ──────────────────────────────────────────────────────────────
    vec2 L = normalize(lightDir);
    float facing = dot(g, -L);                           // 1 on the edge facing the light
    // Broad lobes: the light fades round the shape instead of dropping out.
    float key = pow(max(facing, 0.0), 1.6);
    float back = pow(max(-facing, 0.0), 2.2) * 0.62;     // light leaving through the far edge
    float spec = key + back;

    float fresnel = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.0);
    // The rim is a ~1.25px band from the edge inward, box-filtered at its inner edge
    // (the outer edge is `cov`): a thinner, smoothstepped line fell between pixel
    // centres and broke into dots along the corners.
    float hairline = clamp(1.75 - depth, 0.0, 1.0);
    float glow = fresnel * exp(-max(depth - 1.0, 0.0) / max(bz * 0.22, 2.5));
    float rimAmt = clamp((hairline * (0.30 + spec * 0.62) + glow * (0.05 + spec * 0.30)) * rim, 0.0, 0.9);

    // The edge away from the light falls into shade (backdrop mode only: over the
    // compositor blur a dark band reads as a border, which macOS glass doesn't have).
    float shade = hasBackdrop * (1.0 - smoothstep(0.0, 1.6, depth)) * (1.0 - clamp(spec, 0.0, 1.0) * 0.8)
                * mix(0.14, 0.26, darkT);
    col *= 1.0 - shade;

    // Highlights pick up a little of what is under them, like real glass.
    vec3 rimCol = mix(vec3(1.0), clamp(col * 1.4 + 0.25, 0.0, 1.0), 0.3);
    col = mix(col, rimCol, rimAmt * 0.45) + rimCol * rimAmt * 0.55 * (1.0 - col * 0.4);
    // In overlay mode a highlight is light, not tint: it also adds coverage.
    alpha = alpha + rimAmt * (1.0 - alpha);
    alpha = clamp(alpha + shade * 0.5 * (1.0 - alpha), 0.0, 1.0);

    col += (hash12(gl_FragCoord.xy) + hash12(gl_FragCoord.xy * 1.7 + 17.0) - 1.0) * grain;
    col = clamp(col, 0.0, 1.0);

    float a = alpha * cov;
    // `lift` is added light (premultiplied rgb above alpha): it brightens the blurred
    // backdrop itself, which a lighter tint at low opacity can't do.
    fragColor = vec4(col * a + vec3(lift * cov), a + sh * (1.0 - a)) * qt_Opacity;
}

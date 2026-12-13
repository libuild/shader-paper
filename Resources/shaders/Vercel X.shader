// shader-paper-data: Vercel X.shaderdata 6380544 0958ab1343d08fd2d4b01e76b9b88d9b6614a1384ca05b6c287a84375b3619c4
// Vercel X • Cohort 00. Card layout and X proportions from vercel.com/x/apply.
#include <metal_stdlib>
using namespace metal;

struct Vertex {
    float4 position [[position]];
    float2 uv;
};

vertex Vertex vertex_main(uint id [[vertex_id]]) {
    float2 p = float2((id << 1) & 2, id & 2);
    return {float4(p * 2 - 1, 0, 1), float2(p.x, 1 - p.y)};
}

float box(float2 p, float2 extent, float radius = 0) {
    float2 q = abs(p) - extent + radius;
    return length(max(q, 0.0f)) + min(max(q.x, q.y), 0.0f) - radius;
}

// Metal port of the Vercel X membership renderer (ChromeBurstRenderer).
// The offline bake stores seven linear HDR levels followed by the height
// and normal field for one corner, then three scales of Geist Mono labels.
// See scripts/bake_vercel_x.py for the layout.
struct Studio {
    half4 lights[699008];
    half4 field[112*112];
    uchar labels[32768*(1+4+16)];
};

float inkSample(device const uchar *mask, uint stride, float2 point) {
    uint2 p = uint2(point);
    uint i = p.y*stride+p.x;
    float2 f = fract(point);
    return mix(mix(float(mask[i]),float(mask[i+1]),f.x),
               mix(float(mask[i+stride]),float(mask[i+stride+1]),f.x),f.y)/255;
}

float printMask(device const Studio &s, float2 p, float pixel) {
    // The reference design is 790 x 494. Each label occupies a 256 x 32 tile.
    float2 xy = p*790+float2(395,247);
    float2 local = xy-float2(p.x<0 ? 40:494,p.y<0 ? 50:410);
    if (all(local>2) && all(local<float2(254,30))) {
        uint corner = (p.y>0 ? 2:0) + (p.x>0 ? 1:0);
        uint m = pixel>1.0/1000 ? 1 : (pixel>1.0/2000 ? 2:4);
        uint base = (m==1 ? 0 : (m==2 ? 32768 : 163840));
        device const uchar *mask = s.labels+base+corner*8192*m*m;
        float2 center = local*m-0.5;
        float offset = min(1.2f,0.25f*790*m*pixel);
        return 0.25*(inkSample(mask,256*m,center+offset)+inkSample(mask,256*m,center-offset)
            +inkSample(mask,256*m,center+float2(offset,-offset))+inkSample(mask,256*m,center+float2(-offset,offset)));
    }
    // The SVG center falls one design pixel above and left of the card center.
    p += 1.0/790;
    float2 a = abs(p);
    float mark = 0;
    if (max(a.x,a.y) < 0.068) {
        // Fold the four arms together. The inner curve meets the slope tangentially.
        float2 q = a / 0.0625;
        float edge = q.x < 0.26033 ? 0.02857 + 1.546*q.x*q.x : 0.80472*q.x - 0.07616;
        float d = max(max(q.x,q.y)-1, max((edge-q.y)*0.8, (q.y-0.2762-1.788*q.x)*0.49));
        mark = saturate(0.5 - d * 0.0625 / pixel);
    }
    return mark;
}

float3 sampleLevel(device const Studio &s, float2 uv, uint level) {
    uint w = 1024 >> level, h = w/2;
    uint start = (524288 - w*h)*4/3;
    float2 texel = uv*float2(w,h) - 0.5;
    int2 p = int2(floor(texel));
    float2 f = fract(texel);
    uint x = uint(p.x) & (w-1), next = (x+1) & (w-1);
    uint a = start + w*uint(clamp(p.y,0,int(h)-1));
    uint b = start + w*uint(clamp(p.y+1,0,int(h)-1));
    return mix(mix(float3(s.lights[a+x].rgb),float3(s.lights[a+next].rgb),f.x),
               mix(float3(s.lights[b+x].rgb),float3(s.lights[b+next].rgb),f.x),f.y);
}

float3 environment(device const Studio &s, float3 direction, float lod) {
    float2 uv = float2(atan2(direction.x,-direction.z)*0.5/M_PI_F + 0.5,
                       acos(clamp(direction.y,-1.0f,1.0f))/M_PI_F);
    uint i = uint(lod);
    return mix(sampleLevel(s,uv,i),sampleLevel(s,uv,min(i+1,6u)),fract(lod));
}

constant float2 cardHalf = float2(488,305)/1024;
constant float thickness = 0.042*0.22;
constant float slope = 0.095*0.22;

float distanceToCard(float2 p) {
    return box(p,cardHalf,24.0/1024);
}

float3 fieldAt(device const Studio &s, float2 coord) {
    float2 p = clamp(coord,0.0f,110.999f);
    uint2 i = uint2(p);
    uint a = i.x + 112*i.y;
    float2 t = fract(p);
    return mix(mix(float3(s.field[a].xyz),float3(s.field[a+1].xyz),t.x),
               mix(float3(s.field[a+112].xyz),float3(s.field[a+113].xyz),t.x),t.y);
}

// Cubic spline interpolation keeps the rim smooth as its highlights move.
float3 filteredField(device const Studio &s, float2 coord) {
    float2 u = fract(coord), v = 1-u;
    float2 a = v*v*v/6, b = u*u*u/6;
    float2 g = a + (4 - 6*u*u + 3*u*u*u)/6;
    float2 lo = floor(coord) - a/g, hi = floor(coord) + 1 + b/(1-g);
    return mix(mix(fieldAt(s,lo),fieldAt(s,float2(hi.x,lo.y)),1-g.x),
               mix(fieldAt(s,float2(lo.x,hi.y)),fieldAt(s,hi),1-g.x),1-g.y);
}

float2 lip(float d) {
    float u = clamp(-d/0.012 - 1,-1.0f,1.0f);
    float shoulder = 1-u*u;
    return 0.06*thickness*shoulder*shoulder*float2(shoulder,500*u);
}

float2 fieldCoord(float2 p) { return (cardHalf-abs(p))*1024 + 15.5; }

float surface(device const Studio &s, float3 p) {
    float d = distanceToCard(p.xy);
    float z = thickness*fieldAt(s,fieldCoord(p.xy)).x + lip(d).x;
    return max(d,abs(p.z)-z);
}

float3 normalAt(device const Studio &s, float3 p) {
    float d = distanceToCard(p.xy);
    float3 field = filteredField(s,fieldCoord(p.xy));
    float2 gradient = -sign(p.xy)*field.yz;
    float2 outward = -gradient/max(length(gradient),1e-6f);
    float2 profile = lip(d);
    float3 face = normalize(float3(-slope*gradient - outward*profile.y,1));
    float dz = abs(p.z)-thickness*field.x-profile.x;
    return normalize(mix(face,float3(outward,0),smoothstep(-0.007,0.007,d-dz)));
}

float3x3 rotateX(float a) {
    float c = cos(a), s = sin(a);
    return float3x3(float3(1,0,0),float3(0,c,s),float3(0,-s,c));
}

float3x3 rotateY(float a) {
    float c = cos(a), s = sin(a);
    return float3x3(float3(c,0,-s),float3(0,1,0),float3(s,0,c));
}

float lobe(float3 d, float3 axis, float power) {
    return powr(saturate(dot(d,normalize(axis))),power);
}

float3 shade(device const Studio &s, float3 n, float3 view, float3x3 studio,
             float3 position, float time, float spread) {
    float x = position.x, y = position.y;
    float2 wave = float2(sin(9*x+5*y+0.65*time) + 0.45*sin(15*y-0.43*time),
                         cos(8*y-6*x+0.52*time) + 0.4*sin(14*x+0.38*time));
    float motion = smoothstep(0.002,0.025,-distanceToCard(position.xy));
    n = normalize(n + float3(wave*0.035*motion,0));
    float lod = min(6.0f,log2(exp2(0.35f) + spread + 1.5*(1-motion)));
    float3 d = studio*reflect(view,n);
    float3 red = studio*reflect(view,normalize(float3(n.xy*1.045,n.z)));
    float3 blue = studio*reflect(view,normalize(float3(n.xy*0.955,n.z)));
    float3 color = float3(environment(s,red,lod).r,environment(s,d,lod).g,environment(s,blue,lod).b);

    float3 axis = normalize(float3(-0.22,0.3,0.93));
    float3 right = normalize(cross(axis,float3(0,1,0)));
    float2 uv = abs(float2(dot(d,right),dot(d,cross(right,axis))));
    float alignment = saturate(dot(d,axis));
    float2 rays = exp(-16*uv - 6000*uv.yx*uv.yx);
    float sparkle = (0.7*powr(alignment,720.0f) + 0.3*(rays.x+rays.y)*smoothstep(0.93,0.99,alignment))
                    * (0.85 + 0.15*sin(2.2*time+13*x+9*y));
    color += float3(0.96,0.98,1)*(1.25*lobe(d,float3(-0.35,0.65,0.68),12) + sparkle);
    color += float3(0.98,0.99,1)*(0.65*powr(alignment,12.0f)+1.6*powr(alignment,160.0f));
    color += float3(0.32,0.58,1)*2*lobe(d,float3(0.72,0.25,0.65),90);
    color += float3(0.72,0.78,1)*0.35*lobe(d,float3(-0.7,-0.12,0.7),65);
    color += float3(1,0.61,0.24)*1.35*lobe(d,float3(0.3,-0.68,0.67),85);
    return color*mix(1.08,0.82,smoothstep(0.6,1.0,abs(dot(n,view))));
}

float3 chrome(device const Studio &s, float2 screen, float time, float pixel) {
    // The wallpaper has no pointer. Evaluate the site's idle tilt with its
    // exponential easing in closed form so a saved time always reproduces it.
    float yaw = 0.0099*sin(0.35*(time-0.16));
    float lean = 0.01155*sin(0.27*(time-0.16)+1.3);
    float3x3 world = rotateX(lean)*rotateY(yaw);
    float3x3 studio = rotateX(-0.22)*rotateY(0.18*sin(0.18*time));
    float3 view = normalize(float3(screen,-3));
    float3 origin = transpose(world)*float3(0,0,3);
    float3 ray = transpose(world)*view;
    float t = (thickness-origin.z)/ray.z;
    float3 p = origin+t*ray;
    float3 radiance;
    if (distanceToCard(p.xy) < -0.060) {
        // The baked field is constant here, so all four normals coincide.
        radiance = shade(s,world[2],view,studio,p,time,0);
    } else {
        // Trace only the bevel. The two slab planes bound the entire search.
        float lo = (thickness*1.06-origin.z)/ray.z;
        float end = (-thickness*1.06-origin.z)/ray.z;
        float hi = lo, best = lo, closest = 1;
        for (int i=0; i<32 && hi<=end; ++i) {
            float d = surface(s,origin+hi*ray);
            if (d < closest) { closest = d; best = hi; }
            if (d < 0) break;
            lo = hi;
            hi += max(0.0008f,0.3f*d);
        }
        if (closest < 0) {
            for (int i=0; i<10; ++i) {
                float mid = (lo+hi)*0.5;
                if (surface(s,origin+mid*ray)<0) hi=mid; else lo=mid;
            }
            best = hi;
        }
        p = origin+best*ray;
        float3 side = normalize(cross(ray,float3(0,1,0)));
        float3 up = cross(side,ray);
        float3 a = (0.125*side + 0.375*up)*pixel*best/3;
        float3 b = (0.125*up - 0.375*side)*pixel*best/3;
        float3 normals[4] = {normalAt(s,p+a),normalAt(s,p+b),normalAt(s,p-a),normalAt(s,p-b)};
        float spread = max(length(normals[0]-normals[2]),length(normals[1]-normals[3]))*(163.0/0.7);
        radiance = 0;
        for (int i=0;i<4;++i) radiance += 0.25*shade(s,world*normals[i],view,studio,p,time,spread);
    }
    radiance *= 1.15;
    return saturate(radiance/(1+0.18*radiance));
}
float gaussian(float2 q) { return exp(-dot(q,q)); }

fragment float4 fragment_main(Vertex in [[stage_in]], constant float &time [[buffer(0)]], device const Studio &s [[buffer(2)]]) {
    float2 size = 1.0 / float2(dfdx(in.uv.x),dfdy(in.uv.y));
    float width = 2*round(min(0.79*size.x,0.88*size.y)*0.5);
    float pixel = 1.0/width;
    float2 p = (in.uv-0.5)*size/width;
    float2 extent(0.5,0.3125);
    float depth = -box(p,extent,0.030);
    float halo = gaussian((p+float2(0.19,0.08))/float2(0.86,0.59));
    float3 color = float3(0.018,0.021,0.028) + float3(0.094,0.102,0.12)*halo;
    color *= 1 - 0.65*gaussian((p-float2(0,0.333))/float2(0.41,0.043));
    if (depth > -pixel) {
        // The site's 105% canvas sits inside the border. Match the inner
        // width and subpixel layout offset before tracing the reflected rim.
        float canvas = 1.05*(1 - 2*0.0025);
        float3 silver = chrome(s,(p+0.0004)*float2(1,-1)/canvas,time,pixel/canvas);
        // White print at 85% opacity in difference blend mode.
        silver = mix(silver,1-silver,0.85*printMask(s,p,pixel));
        silver = mix(float3(0.18),silver,saturate(0.5+(depth-0.0025)/pixel));
        color = mix(color,silver,saturate(0.5 + depth/pixel));
    }
    color += (fract(52.982*fract(dot(in.position.xy,float2(0.06711,0.005837))))-0.5)/255;
    return float4(select(color/12.92,powr((color+0.055)/1.055,2.4),color>0.04045),1);
}

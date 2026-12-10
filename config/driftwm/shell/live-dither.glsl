// Live dither: the wallpaper drawn as 1-bit ordered dither in two colours, on the GPU.
// The dots stay on a fixed grid while the picture under them drifts smoothly as you move,
// so nothing flickers (moving an already-dithered picture by whole pixels does).
// bin/walls-live.py copies this to ~/.cache/driftwm-walls/live.glsl with the colours filled in.
precision highp float;

varying vec2 v_coords;
uniform sampler2D tex;
uniform vec2 u_camera;
uniform vec2 u_texture_size;

const vec3 INK = vec3(@INK@);       // the dark colour
const vec3 CREAM = vec3(@CREAM@);   // the light colour
const vec2 SCREEN = vec2(@SCREEN@); // the screen in pixels (driftwm's own size grows when you zoom out)
const float ROOM = 0.05;            // extra zoom on the picture, room for it to drift
const float WAVE = 7000.0;          // canvas px of flying for one slow drift back and forth

// 8x8 Bayer threshold, built from 2x2 steps (GLSL ES 1.0 has no const arrays)
float bayer2(vec2 a) { a = floor(a); return fract(dot(a, vec2(0.5, a.y * 0.75))); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }
float bayer8(vec2 a) { return bayer4(0.5 * a) * 0.25 + bayer2(a); }

void main() {
    vec2 px = floor(v_coords * SCREEN);   // screen pixels at any zoom, so the dots stay sharp
    // cover the screen, a little bigger than needed so the picture can drift
    float s = max(SCREEN.x / u_texture_size.x, SCREEN.y / u_texture_size.y) * (1.0 + ROOM);
    vec2 room = (u_texture_size * s - SCREEN) * 0.5 / s;
    vec2 drift = room * 0.9 * sin(u_camera / WAVE) * vec2(1.0, -1.0);
    vec2 uv = ((px + 0.5 - SCREEN * 0.5) / s + u_texture_size * 0.5 + drift) / u_texture_size;
    vec3 c = texture2D(tex, clamp(uv, 0.0, 1.0)).rgb;

    // brightness, with some contrast so the dots read as a picture
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    l = smoothstep(0.04, 0.96, l);
    l = l * l * (3.0 - 2.0 * l);

    float on = step(bayer8(px), l);
    gl_FragColor = vec4(mix(INK, CREAM, on), 1.0);
}

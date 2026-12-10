// Live wallpaper: the picture (original or ASCII) drifts a little as you fly around the canvas,
// like a far-away layer. The picture is made a bit bigger than the screen to have room to move.
// SNAP 1.0 moves it in whole pixels (ASCII letters stay crisp), 0.0 glides smoothly (photos).
// bin/walls-live.py copies this to ~/.cache/driftwm-walls/live.glsl with the values filled in.
precision highp float;

varying vec2 v_coords;
uniform sampler2D tex;
uniform vec2 u_camera;
uniform vec2 u_texture_size;

const vec2 SCREEN = vec2(@SCREEN@); // the screen in pixels (driftwm's own size grows when you zoom out)
const float SNAP = @SNAP@;
const float WAVE = 7000.0;          // canvas px of flying for one slow drift back and forth

void main() {
    vec2 px = floor(v_coords * SCREEN);
    vec2 room = max((u_texture_size - SCREEN) * 0.5, vec2(0.0));
    vec2 drift = room * 0.95 * sin(u_camera / WAVE) * vec2(1.0, -1.0);
    drift = mix(drift, floor(drift + 0.5), SNAP);
    vec2 uv = (px + room + drift + 0.5) / u_texture_size;
    gl_FragColor = vec4(texture2D(tex, clamp(uv, 0.0, 1.0)).rgb, 1.0);
}

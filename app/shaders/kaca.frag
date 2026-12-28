#version 460 core
// Lensa Liquid Glass. Petanya sama dengan lensFor() di jala-ui-ios-26.html:
// tengah jernih, pita di tepi menarik isi di belakangnya ke dalam.
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uUkuran;  // ukuran tekstur masukan, diisi mesin
uniform vec4 uKotak;   // x, y, lebar, tinggi kaca dalam piksel fisik
uniform float uRadius;
uniform float uPita;   // lebar pita tepi yang membias
uniform float uGeser;  // geseran terbesar
uniform float uJenuh;
uniform sampler2D uLatar;

out vec4 hasil;

void main() {
  vec2 p = FlutterFragCoord().xy;
  // Tekstur bisa seukuran layar atau seukuran kaca saja, tergantung mesin.
  bool lokal = abs(uUkuran.x - uKotak.z) < 2.0 && abs(uUkuran.y - uKotak.w) < 2.0;
  vec2 setengah = uKotak.zw * 0.5;
  vec2 pusat = (lokal ? vec2(0.0) : uKotak.xy) + setengah;
  vec2 d = p - pusat;
  float r = min(uRadius, min(setengah.x, setengah.y));
  vec2 q = abs(d) - (setengah - r);
  vec2 o = max(q, 0.0);
  float l = length(o);
  float jarak = l + min(max(q.x, q.y), 0.0) - r;
  vec2 n = l > 0.0 ? o / l : (q.x > q.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
  float t = clamp(1.0 + jarak / uPita, 0.0, 1.0);
  float m = 1.0 - sqrt(max(1.0 - t * t, 0.0));
  vec2 uv = (p - sign(d) * n * m * uGeser) / uUkuran;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  vec4 c = texture(uLatar, uv);
  float abu = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
  hasil = vec4(clamp(mix(vec3(abu), c.rgb, uJenuh), 0.0, 1.0), c.a);
}

shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

uniform float opacidade : hint_range(0.0, 1.0) = 0.35;
uniform float intensidade_chiado : hint_range(0.0, 1.0) = 0.22;
uniform float intensidade_tremor : hint_range(0.0, 0.05) = 0.003;
uniform float intensidade_scanlines : hint_range(0.0, 1.0) = 0.18;

float random(vec2 uv) {
    return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453123);
}

void fragment() {
    vec2 uv = SCREEN_UV;
    
    // 1. Tremilique vertical sutil
    float pulso_vertical = sin(TIME * 48.0) * cos(TIME * 17.0);
    float salto = step(0.93, random(vec2(floor(TIME * 15.0), 1.0))) * 0.01;
    uv.y += (pulso_vertical * intensidade_tremor) + salto;
    
    // 2. Faixas horizontais de interferência subindo pela tela
    float faixa1 = smoothstep(0.04, 0.0, abs(fract(uv.y + TIME * 0.22) - 0.5));
    float faixa2 = smoothstep(0.03, 0.0, abs(fract(uv.y + TIME * 0.22 - 0.12) - 0.5));
    float interferencia_faixas = clamp(faixa1 + faixa2, 0.0, 1.0);
    
    // Deslocamento horizontal leve dentro das faixas
    uv.x += (random(vec2(uv.y * 100.0, TIME * 20.0)) - 0.5) * 0.02 * interferencia_faixas;
    
    // 3. Mantém as cores RGB originais da tela
    vec3 cor = texture(screen_texture, uv).rgb;
    
    // 4. Chiado (estática granulada misturada por cima das cores)
    float estatica = random(vec2(floor(uv.x * 320.0), floor(uv.y * 240.0) + floor(TIME * 60.0)));
    cor = mix(cor, vec3(estatica), intensidade_chiado);
    
    // 5. Clareia levemente as duas faixas horizontais de estática
    cor = mix(cor, vec3(estatica * 1.15), interferencia_faixas * 0.45);
    
    // 6. Linhas de varredura (Scanlines)
    float scanline = sin(SCREEN_UV.y * 720.0) * 0.5 + 0.5;
    cor -= scanline * intensidade_scanlines * 0.15;
    
    // 7. Vinheta suave nos cantos
    float dist = distance(SCREEN_UV, vec2(0.5));
    cor *= smoothstep(1.05, 0.42, dist);
    
    // Mistura o resultado com a tela original pela opacidade escolhida
    COLOR = vec4(cor, opacidade);
}
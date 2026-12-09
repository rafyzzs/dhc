shader_type canvas_item;

uniform float progresso : hint_range(0.0, 1.0) = 0.0; // 0 = tela normal, 1 = apagada

void fragment() {
    vec2 uv = SCREEN_UV - 0.5;
    
    // Primeiro esmaga na vertical (0.0 a 0.6), depois na horizontal (0.6 a 1.0)
    float escala_y = mix(1.0, 0.004, smoothstep(0.0, 0.6, progresso));
    float escala_x = mix(1.0, 0.0, smoothstep(0.6, 1.0, progresso));
    
    vec2 box = abs(uv) / vec2(max(escala_x, 0.0001), max(escala_y, 0.0001));
    float mascara = step(box.x, 0.5) * step(box.y, 0.5);
    
    // Linha branca brilhante antes de sumir
    vec3 cor = mix(vec3(0.05), vec3(1.0), smoothstep(0.2, 0.7, progresso));
    float alpha = smoothstep(0.0, 0.15, progresso);
    
    COLOR = vec4(cor * mascara, alpha);
}
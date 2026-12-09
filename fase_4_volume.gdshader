shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float intensidade : hint_range(0.0, 1.0) = 0.0;

// Função simples de ruído pseudo-aleatório
float random(vec2 uv) {
    return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453123);
}

void fragment() {
    vec2 uv = SCREEN_UV;
    
    // 1. Efeito de fatiamento horizontal (Glitch / Falha na Matrix)
    float linha = floor(uv.y * 45.0);
    float tempo_discreto = floor(TIME * 14.0);
    float ruido = random(vec2(linha, tempo_discreto));
    
    // Só desloca a faixa se o ruído passar o limiar baseado na intensidade
    if (ruido < intensidade * 0.28) {
        float deslocamento = (random(vec2(tempo_discreto, linha)) - 0.5) * 0.06 * intensidade;
        uv.x += deslocamento;
    }
    
    // 2. Aberração Cromática (separa canais R e B nas bordas/falhas)
    float aberracao = 0.012 * intensidade;
    float r = texture(screen_texture, uv + vec2(aberracao, 0.0)).r;
    float g = texture(screen_texture, uv).g;
    float b = texture(screen_texture, uv - vec2(aberracao, 0.0)).b;
    vec3 cor = vec3(r, g, b);
    
    // 3. Tintura vermelho-sangue e vinheta sombria nas bordas
    float dist_centro = distance(SCREEN_UV, vec2(0.5));
    float vinheta = smoothstep(0.35, 0.95, dist_centro) * intensidade * 0.75;
    
    cor = mix(cor, cor * vec3(1.15, 0.35, 0.35), intensidade * 0.65);
    cor = mix(cor, vec3(0.12, 0.0, 0.0), vinheta);
    
    COLOR = vec4(cor, 1.0);
}
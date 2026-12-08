' Temas del modo ambiente (compartido por MoodScreen y MoodFx): colores, fondo animado y particulas.
function Mood_R(lo as dynamic, hi as dynamic) as dynamic
    return lo + Rnd(0) * (hi - lo)
end function

' kind: drift = cae/sube continuo; pop = aparece, crece y se desvanece en su sitio.
function Mood_G(img as string, n as integer, layer as string, wlo as dynamic, whi as dynamic, vxlo as dynamic, vxhi as dynamic, vylo as dynamic, vyhi as dynamic, oplo as dynamic, ophi as dynamic, cols as object, sway as dynamic, spinlo as dynamic, spinhi as dynamic, tw as dynamic) as object
    return { img: img, n: n, layer: layer, w: [wlo, whi], vx: [vxlo, vxhi], vy: [vylo, vyhi], op: [oplo, ophi], cols: cols, sway: sway, spin: [spinlo, spinhi], tw: tw, kind: "drift", life: [0.0, 0.0], ratio: 1.0, flap: 0.0, hold: 0.0 }
end function

' Aleteo: oscila la escala (vertical en aves, horizontal en mariposas) a esa velocidad.
function Mood_Flap(g as object, rate as dynamic) as object
    g.flap = rate
    return g
end function

' Efecto "pop" que se queda visible hasta la fraccion h de su vida y solo despues se desvanece.
function Mood_Hold(g as object, h as dynamic) as object
    g.hold = h
    return g
end function

function Mood_Pop(img as string, n as integer, layer as string, wlo as dynamic, whi as dynamic, lifelo as dynamic, lifehi as dynamic, rotlo as dynamic, rothi as dynamic, cols as object) as object
    g = Mood_G(img, n, layer, wlo, whi, 0, 0, 0, 0, 0.7, 1.0, cols, 0, 0, 0, 0)
    g.kind = "pop"
    g.life = [lifelo, lifehi]
    g.spin = [rotlo, rothi]
    return g
end function


' Efectos con ciclo de vida propio. mist = bruma que sube desde abajo; ping = anillo que se expande;
' breathe = haz de luz que respira; sweep = barrido vertical; flash = destello de luz.
function Mood_L(kind as string, img as string, n as integer, layer as string, wlo as dynamic, whi as dynamic, vxlo as dynamic, vxhi as dynamic, vylo as dynamic, vyhi as dynamic, oplo as dynamic, ophi as dynamic, lifelo as dynamic, lifehi as dynamic, cols as object, grow as dynamic) as object
    g = Mood_G(img, n, layer, wlo, whi, vxlo, vxhi, vylo, vyhi, oplo, ophi, cols, 0, 0, 0, 0)
    g.kind = kind
    g.life = [lifelo, lifehi]
    g.grow = grow
    return g
end function

' Efecto animado por el sistema (sin codigo por cuadro): una imagen que sigue una ruta de 3 puntos (entra, se pega, se desliza),
' crece de a poco, se encuentra con un fundido y se repite cada "cycle" segundos. pts = centros [x,y]; sc = escalas; t0..t1 = tramo visible del ciclo.
function Mood_N(img as string, layer as string, w as dynamic, ratio as dynamic, rot as dynamic, pts as object, sc as object, op as dynamic, cycle as dynamic, t0 as dynamic, t1 as dynamic, col as string) as object
    return { kind: "native", img: img, layer: layer, w: w, ratio: ratio, rot: rot, pts: pts, sc: sc, op: op, cycle: cycle, t0: t0, t1: t1, col: col }
end function

function Mood_Theme(id as string) as object
    g = []
    t = { bg: "0x0A0205FF", ga: "0xB91C1CFF", gb: "0x7F1D1DFF", art: "pkg:/images/bg_mood_terror.jpg", groups: g }
    if id = "terror"
        ' Rasguños rojos y negros que aparecen y se desvanecen + polvo rojizo.
        g.Push(Mood_G("dot", 6, "back", 160, 300, -10, 10, -22, -10, 0.08, 0.16, ["0x9CA3AFFF", "0xB91C1CFF"], 18, 0, 0, 0))
        g.Push(Mood_Pop("scratch", 7, "back", 90, 170, 1.6, 3.2, -0.8, 0.8, ["0xB91C1CFF", "0xDC2626FF", "0x7F1D1DFF", "0x000000FF", "0x000000FF"]))
        g.Push(Mood_Pop("scratch", 3, "front", 130, 220, 1.4, 2.6, -0.6, 0.6, ["0xEF4444FF", "0xB91C1CFF", "0x000000FF"]))
        ' Cristal empanado con luz roja: manos en sombra que se pegan y se deslizan hacia abajo, y siluetas que se acercan entre la niebla.
        g.Push(Mood_N("shand", "front", 300, 1.667, 0.18, [[330, 1330], [340, 930], [370, 1010]], [0.9, 1.1, 1.2], 0.9, 13, 0.08, 0.50, "0xDC2626FF"))
        g.Push(Mood_N("shandr", "front", 440, 0.6, 0.0, [[2250, 500], [1700, 480], [1740, 540]], [0.9, 1.1, 1.2], 0.9, 17, 0.30, 0.68, "0xDC2626FF"))
        g.Push(Mood_N("shand", "front", 280, 1.667, -0.15, [[1560, 1320], [1580, 950], [1550, 1030]], [0.9, 1.1, 1.2], 0.85, 11, 0.55, 0.97, "0xB91C1CFF"))
        g.Push(Mood_N("specter", "front", 340, 1.222, 0.0, [[1250, 700], [1230, 640], [1180, 600]], [0.72, 0.95, 1.25], 0.9, 23, 0.10, 0.62, "0xDC2626FF"))
        g.Push(Mood_N("specter", "front", 280, 1.222, 0.0, [[420, 760], [470, 700], [520, 660]], [0.6, 0.85, 1.1], 0.55, 31, 0.45, 0.85, "0xB91C1CFF"))
    else if id = "scifi"
        t.bg = "0x01040CFF"
        t.ga = "0x0369A1FF"
        t.gb = "0x1D4ED8FF"
        t.art = "pkg:/images/bg_mood_scifi.jpg"
        ' Estilo Tron: bits de datos que suben, disparos laser que cruzan en angulo recto, haces de luz y un escaner que baja por la pantalla.
        g.Push(Mood_G("sq", 26, "back", 4, 8, -6, 6, -56, -16, 0.4, 1.0, ["0x22D3EEFF", "0x38BDF8FF", "0x60A5FAFF", "0xE0F7FFFF"], 0, 0, 0, 4))
        g.Push(Mood_G("laser", 5, "back", 200, 420, 900, 1500, 0, 0, 0.55, 0.95, ["0xBFF3FFFF", "0x7DE3FFFF", "0x38BDF8FF", "0x22D3EEFF"], 0, 0, 0, 0))
        g.Push(Mood_G("laserv", 4, "back", 10, 16, 0, 0, 700, 1150, 0.5, 0.9, ["0xBFF3FFFF", "0x7DE3FFFF", "0x38BDF8FF"], 0, 0, 0, 0))
        g.Push(Mood_G("laser", 2, "front", 300, 520, 1300, 2000, 0, 0, 0.8, 1.0, ["0xFFFFFFFF", "0xBFF3FFFF"], 0, 0, 0, 0))
        g.Push(Mood_Pop("spark", 6, "back", 22, 44, 0.8, 1.8, -0.2, 0.2, ["0xFFFFFFFF", "0x7DE3FFFF", "0x38BDF8FF"]))
        ' Hologramas: hexagonos que se encienden y se apagan y anillos de interfaz que giran lento.
        g.Push(Mood_Pop("hex", 5, "back", 60, 120, 1.6, 3.2, -0.5, 0.5, ["0x22D3EEFF", "0x38BDF8FF", "0x60A5FAFF"]))
        g.Push(Mood_G("hud", 3, "back", 130, 230, -8, 8, -22, -8, 0.22, 0.45, ["0x22D3EEFF", "0x38BDF8FF", "0x60A5FAFF"], 0, -0.5, 0.5, 0))
        g.Push(Mood_L("breathe", "ray", 3, "back", 300, 460, 0, 0, 0, 0, 0.10, 0.20, 8, 13, ["0x38BDF8FF", "0x22D3EEFF", "0x3B82F6FF"], 0))
    else if id = "accion"
        t.bg = "0x120503FF"
        t.ga = "0xEA580CFF"
        t.gb = "0xB91C1CFF"
        t.art = "pkg:/images/bg_mood_accion.jpg"
        ' Camara mas agitada que en otros modos.
        t.move = 10
        ' Sin circulos ni explosiones: tajos de luz, rafagas de fusil y agujeros de bala (sin chispas).
        g.Push(Mood_G("slash", 5, "back", 14, 22, -560, -380, 540, 800, 0.5, 0.9, ["0xFFFFFFFF", "0xFDE047FF", "0xF97316FF"], 0, 0, 0, 0))
                ' Agujeros de disparo repartidos por toda la pantalla: se marcan de golpe y se desvanecen despacio.
        g.Push(Mood_G("slash", 2, "front", 18, 28, -700, -480, 700, 980, 0.6, 0.95, ["0xFFFFFFFF", "0xFACC15FF"], 0, 0, 0, 0))
        g.Push(Mood_Hold(Mood_Pop("hole", 9, "front", 150, 240, 4.5, 7.5, -0.4, 0.4, ["0xFFFFFFFF"]), 0.65))
    else if id = "fantasia"
        t.bg = "0x0C0524FF"
        t.ga = "0x7C3AEDFF"
        t.gb = "0x0D9488FF"
        t.art = "pkg:/images/bg_mood_fantasia.jpg"
        ' Magia: mariposas luminosas que aletean, chispas que brillan y se apagan, luciernagas, polvo de hadas que sube, bruma lila y haces de luna.
        g.Push(Mood_Flap(Mood_G("butterfly", 7, "back", 34, 58, 12, 38, -26, -6, 0.75, 1.0, ["0x67E8F9FF", "0xC4B5FDFF", "0xF0ABFCFF", "0xA7F3D0FF"], 30, -0.35, 0.35, 0), 7.0))
        g.Push(Mood_Flap(Mood_G("butterfly", 2, "front", 60, 86, 20, 52, -34, -12, 0.85, 1.0, ["0x67E8F9FF", "0xF0ABFCFF"], 40, -0.3, 0.3, 0), 6.0))
        g.Push(Mood_Pop("spark", 12, "back", 26, 62, 1.2, 2.6, -0.5, 0.5, ["0xFFFFFFFF", "0xDDD6FEFF", "0xA7F3D0FF", "0xFDE68AFF", "0xF0ABFCFF"]))
        g.Push(Mood_G("dot", 18, "back", 6, 13, -12, 12, -46, -14, 0.55, 1.0, ["0xFDE68AFF", "0xA7F3D0FF", "0xC4B5FDFF", "0xFFFFFFFF"], 34, 0, 0, 3))
        g.Push(Mood_G("dot", 3, "front", 10, 16, -14, 14, -52, -20, 0.7, 1.0, ["0xFDE68AFF", "0xA7F3D0FF"], 40, 0, 0, 3))
        g.Push(Mood_Pop("spark", 4, "front", 40, 70, 1.4, 2.4, -0.4, 0.4, ["0xFFFFFFFF", "0xFDE68AFF"]))
        g.Push(Mood_L("mist", "mist", 5, "back", 1000, 1600, -14, 14, -20, -8, 0.16, 0.30, 12, 19, ["0xA78BFAFF", "0x7DD3FCFF", "0xC4B5FDFF"], 0.5))
        g.Push(Mood_L("breathe", "ray", 3, "back", 380, 560, 0, 0, 0, 0, 0.12, 0.24, 9, 14, ["0xDDD6FEFF", "0xA7F3D0FF"], 0))
    else if id = "aventura"
        t.bg = "0x14081AFF"
        t.ga = "0xF97316FF"
        t.gb = "0x9D174DFF"
        t.art = "pkg:/images/bg_mood_aventura.jpg"
        ' Reino de dragones: siluetas que cruzan el cielo del atardecer, brasas que suben, nubes lentas, haces de sol y destellos de tesoro.
        g.Push(Mood_G("mist", 4, "back", 520, 900, 16, 36, -1, 1, 0.14, 0.26, ["0xFDBA74FF", "0xF9A8D4FF", "0xFDE6C4FF"], 4, 0, 0, 0))
        g.Push(Mood_Flap(Mood_G("dragon", 4, "back", 90, 170, 40, 90, -12, 4, 0.7, 0.95, ["0x1A0A18FF", "0x260F22FF", "0x14081AFF"], 16, 0, 0, 0), 3.2))
        g.Push(Mood_Flap(Mood_G("dragon", 1, "front", 300, 380, 110, 170, -16, 2, 0.92, 1.0, ["0x0C0410FF", "0x14081AFF"], 24, 0, 0, 0), 2.6))
        g.Push(Mood_G("dot", 18, "back", 6, 13, -16, 24, -90, -30, 0.55, 1.0, ["0xFB923CFF", "0xFACC15FF", "0xEF4444FF", "0xFDE68AFF"], 26, 0, 0, 4))
        g.Push(Mood_G("dot", 4, "front", 10, 18, -20, 28, -100, -44, 0.7, 1.0, ["0xFB923CFF", "0xFACC15FF"], 30, 0, 0, 4))
        g.Push(Mood_L("breathe", "ray", 3, "back", 420, 620, 0, 0, 0, 0, 0.14, 0.28, 8, 13, ["0xFEF3C7FF", "0xFDE68AFF", "0xFDBA74FF"], 0))
        g.Push(Mood_Pop("spark", 16, "back", 20, 46, 0.9, 1.9, -0.4, 0.4, ["0xFFF7D6FF", "0xFDE68AFF", "0xFFFFFFFF", "0xFACC15FF"]))
        g.Push(Mood_Pop("spark", 5, "front", 30, 60, 0.9, 1.8, -0.4, 0.4, ["0xFFFFFFFF", "0xFDE68AFF"]))
        g.Push(Mood_G("dot", 24, "back", 4, 9, -8, 10, -26, -6, 0.5, 1.0, ["0xFDE68AFF", "0xFFFFFFFF", "0xFACC15FF"], 20, 0, 0, 5))
        ' Espadas pequenas que chocan: aparecen vibrando con un destello donde se cruzan.
        g.Push(Mood_Pop("swords", 4, "back", 100, 150, 1.4, 2.4, -0.35, 0.35, ["0xE5E7EBFF", "0xFDE68AFF", "0xFFFFFFFF"]))
        g.Push(Mood_Pop("swords", 1, "front", 170, 210, 1.4, 2.2, -0.3, 0.3, ["0xFFFFFFFF", "0xFDE68AFF"]))
    else if id = "romance"
        t.bg = "0x1C0309FF"
        t.ga = "0xE11D48FF"
        t.gb = "0x9F1239FF"
        t.art = "pkg:/images/bg_mood_romance.jpg"
        ' Lluvia de amor: corazones grandes que suben, rosas que caen girando, latidos que se expanden, destellos y luces bokeh.
        g.Push(Mood_G("heart", 4, "back", 44, 90, -16, 16, -90, -36, 0.7, 1.0, ["0xF472B6FF", "0xFB7185FF", "0xFBCFE8FF", "0xE11D48FF", "0xEF4444FF", "0xFFFFFFFF"], 32, -0.5, 0.5, 0))
        g.Push(Mood_G("heart", 2, "back", 28, 40, -12, 12, -70, -30, 0.7, 1.0, ["0xFB7185FF", "0xFBCFE8FF", "0xE11D48FF"], 24, -0.4, 0.4, 0))
        g.Push(Mood_G("heart", 4, "front", 100, 150, -18, 18, -80, -44, 0.8, 1.0, ["0xEF4444FF", "0xFB7185FF", "0xE11D48FF"], 40, -0.35, 0.35, 0))
        g.Push(Mood_G("rose", 4, "back", 50, 86, -14, 14, 34, 70, 0.85, 1.0, ["0xE11D48FF", "0xF43F5EFF", "0xBE123CFF", "0xFB7185FF"], 34, -0.9, 0.9, 0))
        g.Push(Mood_G("rose", 1, "front", 100, 130, -16, 16, 50, 86, 0.95, 1.0, ["0xE11D48FF", "0xBE123CFF"], 40, -0.7, 0.7, 0))
        g.Push(Mood_L("ping", "heart", 3, "back", 120, 180, 0, 0, 0, 0, 0.35, 0.6, 2.4, 3.6, ["0xFB7185FF", "0xF472B6FF", "0xE11D48FF"], 3.0))
    else if id = "comedia"
        t.bg = "0x2A0F4AFF"
        t.ga = "0xDB2777FF"
        t.gb = "0xF59E0BFF"
        t.art = "pkg:/images/bg_mood_comedia.jpg"
        ' Risas: caritas que se rien y suben como globos, "JAJAJA" que aparecen y se desvanecen.
        g.Push(Mood_G("laugh", 2, "back", 56, 100, -14, 14, -90, -44, 0.85, 1.0, ["0xFFFFFFFF"], 30, -0.5, 0.5, 0))
        g.Push(Mood_G("grin", 2, "back", 50, 90, -14, 14, -100, -50, 0.85, 1.0, ["0xFFFFFFFF"], 34, -0.5, 0.5, 0))
        g.Push(Mood_Pop("ja", 2, "back", 150, 230, 1.4, 2.4, -0.3, 0.3, ["0xFACC15FF", "0xFFFFFFFF", "0xF9A8D4FF"]))
        g.Push(Mood_Pop("ha", 2, "back", 150, 230, 1.4, 2.4, -0.3, 0.3, ["0x2DD4BFFF", "0xFACC15FF", "0xFFFFFFFF"]))
        g.Push(Mood_Pop("je", 1, "back", 150, 220, 1.4, 2.4, -0.3, 0.3, ["0xF472B6FF", "0x60A5FAFF", "0xFFFFFFFF"]))
        g.Push(Mood_G("laugh", 1, "front", 90, 130, -16, 16, -120, -70, 0.95, 1.0, ["0xFFFFFFFF"], 40, -0.4, 0.4, 0))
        g.Push(Mood_Pop("ja", 1, "front", 220, 300, 1.2, 2.0, -0.25, 0.25, ["0xFFFFFFFF", "0xFACC15FF"]))
    else if id = "superheroes"
        t.bg = "0x05061AFF"
        t.ga = "0xDC2626FF"
        t.gb = "0x2563EBFF"
        t.art = "pkg:/images/bg_mood_superheroes.jpg"
        ' Comic: destellos rojos y azules, estrellas doradas que revientan, estelas de velocidad y ondas de impacto.
        g.Push(Mood_G("dot", 14, "back", 6, 12, -30, 30, -150, -70, 0.7, 1.0, ["0xEF4444FF", "0x3B82F6FF", "0xFACC15FF", "0xFFFFFFFF"], 24, 0, 0, 5))
        g.Push(Mood_Pop("star", 8, "back", 40, 90, 0.8, 1.6, -0.5, 0.5, ["0xFACC15FF", "0xEF4444FF", "0x3B82F6FF", "0xFFFFFFFF"]))
        g.Push(Mood_Pop("hit", 4, "back", 70, 140, 0.5, 1.0, -0.4, 0.4, ["0xFACC15FF", "0xFFFFFFFF", "0xEF4444FF"]))
        g.Push(Mood_G("streak", 3, "back", 3, 4, 520, 820, -60, 60, 0.4, 0.8, ["0xFFFFFFFF", "0x93C5FDFF", "0xFCA5A5FF"], 0, 0, 0, 0))
        g.Push(Mood_L("ping", "ring", 3, "back", 220, 340, 0, 0, 0, 0, 0.45, 0.8, 0.9, 1.5, ["0xFACC15FF", "0xEF4444FF", "0x3B82F6FF"], 5.5))
        g.Push(Mood_Pop("star", 3, "front", 60, 110, 0.7, 1.3, -0.4, 0.4, ["0xFACC15FF", "0xFFFFFFFF"]))
    else if id = "anime"
        t.bg = "0x0A0620FF"
        t.ga = "0xDB2777FF"
        t.gb = "0x0891B2FF"
        t.art = "pkg:/images/bg_mood_anime.jpg"
        g.Push(Mood_G("sakura", 16, "back", 30, 48, -34, -6, 40, 85, 0.75, 1.0, ["0xFBCFE8FF", "0xF9A8D4FF", "0xFFFFFFFF", "0xFDA4AFFF"], 46, -1.6, 1.6, 0))
        g.Push(Mood_G("sakura", 4, "front", 62, 84, -40, -10, 60, 100, 0.85, 1.0, ["0xF9A8D4FF", "0xFBCFE8FF"], 56, -1.2, 1.2, 0))
        ' Haces de luz de luna, destellos y ondas de energia.
        g.Push(Mood_L("breathe", "ray", 3, "back", 320, 520, 0, 0, 0, 0, 0.1, 0.2, 8, 13, ["0xFFFFFFFF", "0xFBCFE8FF", "0x67E8F9FF"], 0))
        ' Shurikens grandes que giran y cruzan despacio (sin ninjas, sin estrellas de 6 puntas).
        g.Push(Mood_G("shuriken", 3, "back", 62, 92, 120, 220, -20, 20, 0.85, 1.0, ["0xE2E8F0FF", "0xCBD5E1FF", "0x94A3B8FF"], 0, 2.5, 5.0, 0))
        g.Push(Mood_G("shuriken", 1, "front", 130, 170, 160, 240, -16, 16, 0.95, 1.0, ["0xF1F5F9FF", "0xCBD5E1FF"], 0, 3.0, 5.0, 0))
    end if
    return t
end function

' Sonido ambiente en bucle de cada tema.
function Mood_SoundUri(id as string) as string
    ' Todos los temas en .mp3 (Accion es el original sin tocar; los demas salen de tus audios a alta calidad).
    return "pkg:/sounds/mood_" + id + ".mp3"
end function

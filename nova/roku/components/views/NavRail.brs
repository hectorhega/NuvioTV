sub init()
    m.panel = m.top.findNode("panel")
    m.glass = m.top.findNode("glass")
    m.float = m.top.findNode("float")
    m.pill = m.top.findNode("pill")
    m.pillBg = m.top.findNode("pillBg")
    m.pillIcon = m.top.findNode("pillIcon")
    m.pillText = m.top.findNode("pillText")
    m.pillTimer = m.top.findNode("pillTimer")
    m.pillTimer.observeField("fire", "onPillTimer")
    m.pillShort = false
    m.pillFor = ""
    m.liveTimer = m.top.findNode("liveTimer")
    m.liveTimer.observeField("fire", "onLiveBlink")
    m.liveDim = false
    ' Estrella de "Modo escena": cambia de color despacio (dorado, ambar, orquidea, azul hielo), tono holografico sin arcoiris.
    m.starTimer = m.top.findNode("starTimer")
    m.starTimer.observeField("fire", "onStarTick")
    m.starPhase = 0.0
    m.entries = m.top.findNode("entries")
    ' Panel de cristal: selector deslizante, efecto lente, luz neón y reloj.
    m.slider = m.top.findNode("slider")
    m.neon = m.top.findNode("neon")
    m.neonGlow = m.top.findNode("neonGlow")
    m.breathe = m.top.findNode("breathe")
    m.header = m.top.findNode("header")
    m.clock = m.top.findNode("clock")
    m.greet = m.top.findNode("greet")
    m.tween = m.top.findNode("tween")
    m.tween.observeField("fire", "onTween")
    m.tweenOn = false
    m.clockTimer = m.top.findNode("clockTimer")
    m.clockTimer.observeField("fire", "Nav_Clock")
    m.neonOn = false
    m.neonSeg = [m.top.findNode("seg0"), m.top.findNode("seg1"), m.top.findNode("seg2"), m.top.findNode("seg3")]
    m.moodApplied = ""
    m.wasExpanded = false
    m.cs = { x: 24.0, y: 287.0, w: 406.0, h: 82.0 }
    m.ct = { x: 24.0, y: 287.0, w: 406.0, h: 82.0 }
    m.index = 1
    Nav_Build()
    m.top.observeField("focusedChild", "onFocusChanged")
    Nav_Clock()
    paint()
end sub

sub Nav_Build()
    m.entries.removeChildrenIndex(m.entries.getChildCount(), 0)
    m.defs = [{ id: "profile", label: L("Perfil"), icon: "", y: 56, my: 52 }]
    items = [{ id: "home", label: L("Inicio"), icon: "pkg:/images/ic_home.png" }, { id: "mood", label: L("Modo escena"), icon: "pkg:/images/ic_star.png" }, { id: "search", label: L("Buscar"), icon: "pkg:/images/ic_search.png" }]
    if m.top.discover then items.Push({ id: "discover", label: L("Descubrir"), icon: "pkg:/images/ic_discover.png" })
    items.Push({ id: "movies", label: L("Películas"), icon: "pkg:/images/ic_play_m.png" })
    items.Push({ id: "series", label: L("Series"), icon: "pkg:/images/ic_episodes.png" })
    items.Push({ id: "iptv", label: L("TV en vivo"), icon: "pkg:/images/ic_tv.png" })
    items.Push({ id: "sports", label: L("Deportes"), icon: "pkg:/images/ic_sports.png" })
    items.Push({ id: "collection", label: L("Colección"), icon: "pkg:/images/ic_library.png" })
    items.Push({ id: "settings", label: L("Ajustes"), icon: "pkg:/images/ic_settings.png" })
    ' Con muchos botones se compacta el espaciado para que todos quepan en pantalla.
    y = 290
    rowStep = 84
    gap = 104
    if items.Count() >= 9
        y = 262
        rowStep = 80
        gap = 86
    end if
    my = 180 + Int((872 - ((items.Count() - 1) * gap + 76)) / 2)
    for each it in items
        it.y = y
        it.my = my
        m.defs.Push(it)
        y = y + rowStep
        my = my + gap
    end for
    m.nodes = []
    for each d in m.defs
        g = m.entries.createChild("Group")
        g.translation = [24, d.y]
        g.scaleRotateCenter = [0, 38]
        pill = g.createChild("Poster")
        pill.uri = "pkg:/images/pill.9.png"
        pill.width = 76
        pill.height = 76
        pill.visible = false
        icon = invalid
        initial = invalid
        if d.id = "profile"
            icon = g.createChild("Poster")
            icon.uri = "pkg:/images/c/d60.png"
            icon.width = 60
            icon.height = 60
            icon.translation = [8, 8]
            mask = g.createChild("MaskGroup")
            mask.maskUri = "pkg:/images/c/d60.png"
            Mask_Apply(mask, 60, 60)
            mask.translation = [8, 8]
            m.avatar = mask.createChild("Poster")
            m.avatar.width = 60
            m.avatar.height = 60
            m.avatar.loadWidth = 120
            m.avatar.loadHeight = 120
            m.avatar.loadDisplayMode = "scaleToZoom"
            m.avatar.observeField("loadStatus", "paint")
            initial = g.createChild("Label")
            initial.width = 60
            initial.height = 60
            initial.translation = [8, 8]
            initial.horizAlign = "center"
            initial.vertAlign = "center"
            initial.font = "font:MediumBoldSystemFont"
            initial.color = "0xFFFFFFFF"
        else
            icon = g.createChild("Poster")
            icon.uri = d.icon.Replace("/images/", "/images/s/").Replace(".png", "_40.png")
            icon.width = 40
            icon.height = 40
            icon.translation = [18, 18]
            if d.id = "iptv" then icon.blendColor = "0x00D95AFF"
        end if
        label = g.createChild("Label")
        label.translation = [104, 0]
        label.height = 76
        label.width = 300
        label.vertAlign = "center"
        label.font = "font:MediumBoldSystemFont"
        label.text = d.label
        label.visible = false
        m.nodes.Push({ group: g, pill: pill, icon: icon, initial: initial, label: label })
    end for
    if m.index <> invalid and m.index >= m.defs.Count() then m.index = m.defs.Count() - 1
    m.cur = []
    m.tgt = []
    m.bx = []
    m.by = []
    for each d in m.defs
        m.cur.Push({ s: 1.0, o: 1.0, x: 0.0, d: 0 })
        m.tgt.Push({ s: 1.0, o: 1.0, x: 0.0 })
        m.bx.Push(24)
        m.by.Push(d.y)
    end for
    paint()
end sub

sub onDiscover()
    Nav_Build()
end sub

sub onFocusChanged()
    if m.top.hasFocus()
        for i = 0 to m.defs.Count() - 1
            if m.defs[i].id = m.top.active then m.index = i
        end for
    end if
    paint()
end sub

' Parpadeo del icono "TV en vivo" (como los letreros LIVE)
sub onLiveBlink()
    m.liveDim = not m.liveDim
    op = 1.0
    if m.liveDim then op = 0.2
    if m.nodes <> invalid
        for i = 0 to m.nodes.Count() - 1
            if m.defs[i].id = "iptv" then m.nodes[i].icon.opacity = op
        end for
    end if
    if m.top.active = "iptv"
        m.pillIcon.opacity = op
        m.pillIcon.blendColor = "0x00D95AFF"
    else
        m.pillIcon.opacity = 1.0
    end if
end sub

' Paradas de color de la estrella (suaves, sin los siete colores del arcoiris).
function Nav_StarStops() as object
    return [[155, 240, 11], [82, 176, 67], [16, 160, 16], [126, 217, 87]]
end function

' Color actual de la estrella segun la fase (0 a 1, en bucle). Con el selector blanco encima se oscurece para que se lea.
function Nav_StarColor(focused as boolean, shift = 0.0 as float) as string
    if focused then return "0xFFFFFFFF"
    stops = Nav_StarStops()
    n = stops.Count()
    ph = m.starPhase + shift
    if ph >= 1.0 then ph = ph - 1.0
    scaled = ph * n
    i = Int(scaled)
    t = scaled - i
    a = stops[i mod n]
    b = stops[(i + 1) mod n]
    k = 1.0
    if focused then k = 0.66
    ca = [a[0] * k, a[1] * k, a[2] * k]
    cb = [b[0] * k, b[1] * k, b[2] * k]
    return Nav_Mix(ca, cb, t)
end function

' Latido suave del icono de Colección (0.55 a 1.0) para que llame la atención sin molestar.
function Nav_CollPulse() as float
    v = 0.775 + 0.225 * Sin(m.starPhase * 6.2832 * 3)
    return v
end function

sub onStarTick()
    if m.nodes = invalid or m.defs = invalid then return
    if not m.top.visible then return
    m.starPhase = m.starPhase + 0.019
    if m.starPhase >= 1.0 then m.starPhase = m.starPhase - 1.0
    expanded = m.top.isInFocusChain()
    idx = m.index
    for i = 0 to m.nodes.Count() - 1
        if m.defs[i].id = "mood"
            m.nodes[i].icon.blendColor = Nav_StarColor(expanded and i = idx)
        else if m.defs[i].id = "collection"
            m.nodes[i].icon.blendColor = Nav_StarColor(expanded and i = idx, 0.5)
            m.nodes[i].icon.opacity = Nav_CollPulse()
        end if
    end for
    if m.top.active = "mood" and m.pill.visible then m.pillIcon.blendColor = Nav_StarColor(false)
    if m.top.active = "collection" and m.pill.visible then m.pillIcon.blendColor = Nav_StarColor(false, 0.5)
end sub

sub onPillTimer()
    m.pillShort = true
    paint()
end sub

sub Nav_Pill(expanded as boolean)
    show = m.top.modern and not m.top.collapsed and not expanded
    m.pill.visible = show
    if not show then return
    active = m.top.active
    if active <> m.pillFor
        m.pillFor = active
        m.pillShort = false
        m.pillTimer.control = "stop"
        m.pillTimer.control = "start"
    end if
    def = invalid
    for each d in m.defs
        if d.id = active then def = d
    end for
    if def = invalid then return
    m.pillIcon.uri = def.icon.Replace("/images/", "/images/s/").Replace(".png", "_40.png")
    if def.id = "iptv"
        m.pillIcon.blendColor = "0x22C55EFF"
    else if def.id = "mood"
        m.pillIcon.blendColor = Nav_StarColor(false)
    else if def.id = "collection"
        m.pillIcon.blendColor = Nav_StarColor(false, 0.5)
    else
        m.pillIcon.blendColor = "0xFFFFFFFF"
    end if
    m.pillText.text = def.label
    m.pillText.visible = not m.pillShort
    width = 64
    if not m.pillShort
        textW = m.pillText.boundingRect().width
        if textW <= 0 then textW = Len(def.label) * 16
        width = 62 + textW + 26
    end if
    m.pillBg.width = width
    if m.top.blur then m.pillBg.blendColor = "0x0F2A0FD9" else m.pillBg.blendColor = "0x0C1F0CFF"
end sub

sub paint()
    if m.nodes = invalid then return
    expanded = m.top.isInFocusChain()
    modern = m.top.modern
    Nav_Pill(expanded)
    m.entries.visible = expanded or not (m.top.collapsed or modern)
    m.glass.visible = expanded and not modern
    m.float.visible = expanded and modern
    if modern
        m.float.height = 1024
        if m.top.blur then m.float.blendColor = "0x0A140AE0" else m.float.blendColor = "0x050A05FF"
    end if
    idx = m.index
    if idx = invalid then idx = 1
    activeIdx = -1
    for i = 0 to m.nodes.Count() - 1
        if modern
            m.bx[i] = 44
            m.by[i] = m.defs[i].my
        else
            m.bx[i] = 24
            m.by[i] = m.defs[i].y
        end if
        if m.defs[i].id = m.top.active then activeIdx = i
    end for
    m.panel.visible = expanded and not modern
    for i = 0 to m.nodes.Count() - 1
        n = m.nodes[i]
        d = m.defs[i]
        isActive = d.id = m.top.active
        isFocused = expanded and i = idx
        n.label.visible = expanded
        ' El resaltado del foco lo dibuja el selector deslizante; aqui solo queda la pastilla del apartado activo.
        n.pill.visible = isActive and d.id <> "profile" and not isFocused
        n.pill.blendColor = "0x0F2A0FFF"
        n.pill.width = 76
        if isFocused
            n.label.color = "0xFFFFFFFF"
            if d.id <> "profile" then n.icon.blendColor = "0xFFFFFFFF"
        else
            n.label.color = "0xE6F2E6FF"
            if d.id <> "profile"
                if isActive
                    n.icon.blendColor = "0xFFFFFFFF"
                else
                    n.icon.blendColor = "0x7FA37FFF"
                end if
            end if
        end if
        if d.id = "iptv"
            if isFocused then n.icon.blendColor = "0xFFFFFFFF" else n.icon.blendColor = "0x9BF00BFF"
        end if
        if d.id = "mood" then n.icon.blendColor = Nav_StarColor(isFocused)
        if d.id = "collection" then n.icon.blendColor = Nav_StarColor(isFocused, 0.5)
        if d.id = "profile"
            name = m.top.profileName
            n.label.text = name
            if name <> "" then n.initial.text = UCase(Left(name, 1))
            color = m.top.profileColor
            if color <> "" then n.icon.blendColor = "0x" + color + "FF"
            avatar = m.top.profileAvatar
            avatar = Mask_Circle(avatar, 120)
            if m.avatar.uri <> avatar then m.avatar.uri = avatar
            ready = avatar <> "" and m.avatar.loadStatus = "ready"
            m.avatar.visible = ready
            n.initial.visible = not ready
        end if
    end for
    ' Efecto lente: el elemento enfocado crece y los demas se encogen y se apagan segun la distancia.
    for i = 0 to m.nodes.Count() - 1
        t = m.tgt[i]
        c = m.cur[i]
        if expanded
            dist = Abs(i - idx)
            t.s = 1.0
            if dist = 0
                t.o = 1.0
            else if dist = 1
                t.o = 0.86
            else if dist = 2
                t.o = 0.74
            else
                t.o = 0.62
            end if
            if m.defs[i].id = "profile" then t.s = 1.0
        else
            t.s = 1.0
            t.o = 1.0
        end if
        t.x = 0.0
        if expanded and not m.wasExpanded
            ' Entrada en cascada: cada elemento aparece desplazado y transparente, con un pequeno retraso.
            c.s = 1.0
            c.o = 0.0
            c.x = -26.0
            c.d = i
        else if not expanded
            c.s = 1.0
            c.o = 1.0
            c.x = 0.0
            c.d = 0
        end if
    end for
    ' Selector deslizante y linea de luz neon (sigue al foco; si el panel esta cerrado, al apartado activo).
    fi = activeIdx
    if expanded then fi = idx
    if fi >= 0 and fi < m.nodes.Count()
        m.ct.x = m.bx[fi] + 0.0
        m.ct.y = m.by[fi] - 3.0
        m.ct.w = 406.0
        m.ct.h = 82.0
        if (expanded and not m.wasExpanded) or not m.slider.visible
            m.cs.x = m.ct.x
            m.cs.y = m.ct.y
            m.cs.w = m.ct.w
            m.cs.h = m.ct.h
        end if
    end if
    m.slider.visible = expanded and fi >= 0
    showNeon = m.entries.visible and fi >= 0
    m.neon.visible = showNeon
    m.neonGlow.visible = showNeon
    if showNeon and not m.neonOn
        m.neonOn = true
        m.breathe.control = "start"
    else if not showNeon and m.neonOn
        m.neonOn = false
        m.breathe.control = "stop"
    end if
    ' Encabezado con saludo y reloj (solo con el panel abierto).
    fits = true
    if modern and m.by.Count() > 1 then fits = m.by[1] >= 210
    m.header.visible = expanded and fits
    if modern
        m.clock.translation = [48, 130]
        m.clock.font = "font:MediumBoldSystemFont"
        m.clock.height = 40
        m.greet.translation = [48, 174]
    else
        m.clock.translation = [28, 146]
        m.clock.font = "font:LargeBoldSystemFont"
        m.clock.height = 52
        m.greet.translation = [28, 206]
    end if
    if expanded and not m.wasExpanded then Nav_Clock()
    m.wasExpanded = expanded
    Nav_Tint()
    Nav_Apply()
    Nav_Kick()
end sub

sub Nav_Kick()
    if m.tweenOn then return
    m.tweenOn = true
    m.tween.control = "start"
end sub

function Nav_Step(cur as dynamic, target as dynamic, eps as dynamic) as dynamic
    diff = target - cur
    if Abs(diff) < eps then return target
    return cur + diff * 0.5
end function

sub Nav_Apply()
    if m.nodes = invalid or m.cur = invalid then return
    for i = 0 to m.nodes.Count() - 1
        c = m.cur[i]
        g = m.nodes[i].group
        g.scale = [c.s, c.s]
        g.opacity = c.o
        g.translation = [m.bx[i] + c.x, m.by[i]]
    end for
    s = m.cs
    m.slider.translation = [s.x, s.y]
    m.slider.width = s.w
    m.slider.height = s.h
    m.neon.translation = [s.x - 14, s.y + 15]
    m.neonGlow.translation = [s.x - 21, s.y - 7]
end sub

sub onTween()
    if m.nodes = invalid or m.cur = invalid
        m.tween.control = "stop"
        m.tweenOn = false
        return
    end if
    busy = false
    for i = 0 to m.nodes.Count() - 1
        c = m.cur[i]
        t = m.tgt[i]
        if c.d > 0
            c.d = c.d - 1
            busy = true
        else
            c.s = Nav_Step(c.s, t.s, 0.004)
            c.o = Nav_Step(c.o, t.o, 0.01)
            c.x = Nav_Step(c.x, t.x, 0.6)
            if c.s <> t.s or c.o <> t.o or c.x <> t.x then busy = true
        end if
    end for
    s = m.cs
    t = m.ct
    s.x = Nav_Step(s.x, t.x, 0.6)
    s.y = Nav_Step(s.y, t.y, 0.6)
    s.w = Nav_Step(s.w, t.w, 0.6)
    s.h = Nav_Step(s.h, t.h, 0.6)
    if s.x <> t.x or s.y <> t.y or s.w <> t.w or s.h <> t.h then busy = true
    Nav_Apply()
    if not busy
        m.tween.control = "stop"
        m.tweenOn = false
    end if
end sub

function Nav_Palette(id as string) as object
    if id = "scifi" then return [[34, 211, 238], [59, 130, 246]]
    if id = "terror" then return [[239, 68, 68], [127, 29, 29]]
    if id = "accion" then return [[249, 115, 22], [250, 204, 21]]
    if id = "fantasia" then return [[167, 139, 250], [45, 212, 191]]
    if id = "aventura" then return [[251, 191, 36], [234, 88, 12]]
    if id = "romance" then return [[244, 114, 182], [168, 85, 247]]
    if id = "comedia" then return [[250, 204, 21], [45, 212, 191]]
    if id = "anime" then return [[244, 63, 94], [56, 189, 248]]
    if id = "superheroes" then return [[239, 68, 68], [59, 130, 246]]
    return [[16, 124, 16], [155, 240, 11]]
end function

function Nav_Hex(v as dynamic) as string
    n = Int(v)
    if n < 0 then n = 0
    if n > 255 then n = 255
    s = UCase(StrI(n, 16)).Trim()
    if Len(s) < 2 then s = "0" + s
    return s
end function

function Nav_Mix(a as object, b as object, t as dynamic) as string
    return "0x" + Nav_Hex(a[0] + (b[0] - a[0]) * t) + Nav_Hex(a[1] + (b[1] - a[1]) * t) + Nav_Hex(a[2] + (b[2] - a[2]) * t) + "FF"
end function

' Colores de la linea de luz segun el modo de ambiente.
sub Nav_Tint()
    mood = m.top.mood
    if mood = invalid or mood = "" then mood = "normal"
    if mood = m.moodApplied then return
    m.moodApplied = mood
    pal = Nav_Palette(mood)
    for k = 0 to 3
        m.neonSeg[k].color = Nav_Mix(pal[0], pal[1], k / 3.0)
    end for
    m.neonGlow.blendColor = Nav_Mix(pal[0], pal[1], 0.5)
end sub

' Reloj y saludo del encabezado del panel.
sub Nav_Clock()
    if m.clock = invalid or m.greet = invalid then return
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    h = dt.GetHours()
    mi = dt.GetMinutes()
    suffix = "AM"
    if h >= 12 then suffix = "PM"
    h12 = h mod 12
    if h12 = 0 then h12 = 12
    mm = mi.ToStr()
    if mi < 10 then mm = "0" + mm
    m.clock.text = h12.ToStr() + ":" + mm + " " + suffix
    hello = L("Buenas noches")
    if h >= 5 and h < 12
        hello = L("Buenos días")
    else if h >= 12 and h < 19
        hello = L("Buenas tardes")
    end if
    name = m.top.profileName
    if name <> invalid and name <> ""
        m.greet.text = hello + ", " + name
    else
        m.greet.text = hello
    end if
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if m.global.hasField("activity") then m.global.activity = true
    if key = "up"
        ' Carrusel: arriba desde el primero salta al ultimo.
        if m.index > 0
            m.index = m.index - 1
        else
            m.index = m.defs.Count() - 1
        end if
        paint()
        return true
    else if key = "down"
        ' Carrusel: abajo desde el ultimo vuelve al primero.
        if m.index < m.defs.Count() - 1
            m.index = m.index + 1
        else
            m.index = 0
        end if
        paint()
        return true
    else if key = "OK"
        m.top.chosen = m.defs[m.index].id
        return true
    else if key = "right"
        m.top.leave = true
        return true
    else if key = "left"
        return true
    end if
    return false
end function

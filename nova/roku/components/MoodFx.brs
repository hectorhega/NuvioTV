' Capa de particulas del modo ambiente. Se reutiliza en la pantalla del modo y en el resto de pantallas.
sub init()
    m.holder = m.top.findNode("holder")
    m.tick = m.top.findNode("tick")
    m.tick.observeField("fire", "onTick")
    m.clock = CreateObject("roTimespan")
    m.last = 0
    m.parts = []
    m.anims = []
    m.nid = 0
    m.on = false
end sub

sub onMood()
    id = m.top.mood
    m.holder.removeChildrenIndex(m.holder.getChildCount(), 0)
    m.parts = []
    m.anims = []
    if id = invalid or id = "" or id = "normal"
        m.tick.control = "stop"
        m.on = false
        return
    end if
    theme = Mood_Theme(id)
    layer = m.top.layer
    dens = m.top.density
    if dens <= 0 then dens = 1.0
    for each g in theme.groups
        if g.kind = "native"
            if layer = "all" or layer = g.layer then Fx_Native(g)
        else if layer = "all" or layer = g.layer
            cnt = Int(g.n * dens + 0.5)
            if cnt < 1 then cnt = 1
            for i = 1 to cnt
                node = m.holder.createChild("Poster")
                node.uri = "pkg:/images/fx_" + g.img + ".png"
                node.visible = false
                p = { n: node, g: g, x: 0.0, y: 0.0, vx: 0.0, vy: 0.0, w: 10.0, h: 10.0, rot: 0.0, spin: 0.0, op: 1.0, ph: Rnd(0) * 6.28, fs: 2.0, age: 0.0, life: 1.0, baseRot: 0.0, shown: false }
                Fx_Spawn(p, true)
                m.parts.Push(p)
            end for
        end if
    end for
    if m.top.active
        Fx_Start()
        Fx_Anims("start")
    end if
end sub

sub onActive()
    if m.top.active
        Fx_Start()
        Fx_Anims("start")
    else
        m.tick.control = "stop"
        m.on = false
        Fx_Anims("stop")
    end if
end sub

sub Fx_Anims(ctl as string)
    for each a in m.anims
        a.control = ctl
    end for
end sub

' Efecto nativo: el sistema mueve, escala y desvanece la imagen solo (no hay codigo corriendo en cada cuadro, no se traba).
sub Fx_Native(g as object)
    m.nid = m.nid + 1
    id = "nfx" + Str(m.nid).Trim()
    w = g.w
    h = w * g.ratio
    node = m.holder.createChild("Poster")
    node.id = id
    node.uri = "pkg:/images/fx_" + g.img + ".png"
    node.width = w
    node.height = h
    node.scaleRotateCenter = [w / 2.0, h / 2.0]
    node.blendColor = g.col
    node.rotation = g.rot
    node.opacity = 0.0
    hw = w / 2.0
    hh = h / 2.0
    p0 = g.pts[0]
    p1 = g.pts[1]
    p2 = g.pts[2]
    a0 = [p0[0] - hw, p0[1] - hh]
    a1 = [p1[0] - hw, p1[1] - hh]
    a2 = [p2[0] - hw, p2[1] - hh]
    node.translation = a0
    t0 = g.t0
    t1 = g.t1
    span = t1 - t0
    tm = t0 + span * 0.4
    ta = t0 + span * 0.25
    tb = t0 + span * 0.6
    anim = CreateObject("roSGNode", "Animation")
    anim.duration = g.cycle
    anim.repeat = true
    anim.easeFunction = "linear"
    fo = anim.createChild("FloatFieldInterpolator")
    fo.key = [0.0, t0, ta, tb, t1, 1.0]
    fo.keyValue = [0.0, 0.0, g.op, g.op, 0.0, 0.0]
    fo.fieldToInterp = id + ".opacity"
    mv = anim.createChild("Vector2DFieldInterpolator")
    mv.key = [0.0, t0, tm, t1, 1.0]
    mv.keyValue = [a0, a0, a1, a2, a2]
    mv.fieldToInterp = id + ".translation"
    sc = anim.createChild("Vector2DFieldInterpolator")
    sc.key = [0.0, t0, tm, t1, 1.0]
    sc.keyValue = [[g.sc[0], g.sc[0]], [g.sc[0], g.sc[0]], [g.sc[1], g.sc[1]], [g.sc[2], g.sc[2]], [g.sc[2], g.sc[2]]]
    sc.fieldToInterp = id + ".scale"
    m.holder.appendChild(anim)
    m.anims.Push(anim)
end sub

sub Fx_Start()
    if m.parts.Count() = 0 or m.on then return
    m.on = true
    m.last = m.clock.TotalMilliseconds()
    m.tick.control = "start"
end sub

sub Fx_Spawn(p as object, first as boolean)
    g = p.g
    p.w = Mood_R(g.w[0], g.w[1])
    img = g.img
    if img = "streak"
        p.h = Mood_R(70, 130)
    else if img = "slash"
        p.h = p.w * 6.6
    else if img = "alien"
        p.h = p.w * 1.22
    else if img = "bird"
        p.h = p.w * 0.46
    else if img = "butterfly"
        p.h = p.w * 0.78
    else if img = "mist"
        p.h = p.w * 0.44
    else if img = "ray"
        p.h = p.w * 2.67
    else if img = "beam"
        p.h = 30.0
    else if img = "laser"
        p.h = 18.0
    else if img = "laserv"
        p.h = p.w * 12.0
    else if img = "dragon"
        p.h = p.w * 0.625
    else if img = "ninja"
        p.h = p.w * 0.75
    else if img = "burst"
        p.h = p.w * 0.094
    else if img = "holeburst"
        p.h = p.w * 0.229
    else if img = "ja" or img = "ha" or img = "je"
        p.h = p.w * 0.3125
    else
        p.h = p.w
    end if
    p.vx = Mood_R(g.vx[0], g.vx[1])
    p.vy = Mood_R(g.vy[0], g.vy[1])
    p.spin = Mood_R(g.spin[0], g.spin[1])
    p.op = Mood_R(g.op[0], g.op[1])
    p.fs = 2.0 + Rnd(0) * 3.0
    p.rot = Rnd(0) * 6.28
    if img = "streak" then p.rot = 0.0
    ' Estrella fugaz en diagonal: la estela se inclina hacia donde viaja.
    if img = "streak" and p.vy <> 0.0 then p.rot = 0.0 - Atn(p.vx / p.vy)
    if img = "slash" then p.rot = 0.5
    if img = "heart" or img = "alien" then p.rot = Mood_R(-0.35, 0.35)
    if img = "bird" or img = "butterfly" or img = "dragon" then p.rot = Mood_R(-0.12, 0.12)
    if img = "laser" or img = "laserv" or img = "burst" then p.rot = 0.0
    if img = "laugh" or img = "grin" then p.rot = Mood_R(-0.4, 0.4)
    n = p.n
    n.width = p.w
    n.height = p.h
    n.scaleRotateCenter = [p.w / 2.0, p.h / 2.0]
    cols = g.cols
    n.blendColor = cols[Int(Rnd(0) * cols.Count()) mod cols.Count()]
    if g.kind = "pop"
        p.life = Mood_R(g.life[0], g.life[1])
        if first then p.age = Rnd(0) * p.life else p.age = 0.0
        p.x = 60.0 + Rnd(0) * (1800.0 - p.w)
        p.y = 40.0 + Rnd(0) * (1000.0 - p.h)
        p.baseRot = Mood_R(-0.9, 0.9)
        if img = "ja" or img = "ha" or img = "je" then p.baseRot = Mood_R(-0.3, 0.3)
        p.rot = p.baseRot
        n.opacity = 0.0
    else if g.kind = "mist" or g.kind = "ping" or g.kind = "breathe" or g.kind = "sweep" or g.kind = "flash"
        p.life = Mood_R(g.life[0], g.life[1])
        if first then p.age = Rnd(0) * p.life else p.age = 0.0
        p.rot = 0.0
        if g.kind = "mist"
            p.x = Mood_R(-400, 1500)
            p.y = 1080.0 - p.h * 0.45 + Mood_R(-30, 130)
        else if g.kind = "ping" or g.kind = "flash"
            p.x = Mood_R(160, 1760 - p.w)
            p.y = Mood_R(120, 980 - p.h)
            if g.kind = "flash" then p.y = Mood_R(380, 1000 - p.h / 2)
            p.vx = 0.0
            p.vy = 0.0
        else if g.kind = "breathe"
            p.x = Mood_R(-100, 1700)
            p.y = Mood_R(-90, -10)
            p.baseRot = Mood_R(-0.35, 0.35)
            p.rot = p.baseRot
            p.vx = 0.0
            p.vy = 0.0
        else
            p.x = 0.0
            p.y = -40.0
            p.vx = 0.0
            p.vy = 1180.0 / p.life
        end if
        n.opacity = 0.0
    else
        if first
            p.x = Rnd(0) * 1920.0
            p.y = Rnd(0) * 1080.0
        else if p.vy > 20
            p.y = 0.0 - p.h - 10.0
            p.x = Rnd(0) * 1920.0
        else if p.vy < -20
            p.y = 1100.0
            p.x = Rnd(0) * 1920.0
        else
            p.x = 0.0 - p.w - 10.0
            p.y = Rnd(0) * 1080.0
        end if
        n.opacity = p.op
    end if
    n.rotation = p.rot
    n.translation = [p.x, p.y]
end sub

sub onTick()
    now = m.clock.TotalMilliseconds()
    dt = (now - m.last) / 1000.0
    m.last = now
    if dt > 0.15 then dt = 0.15
    for each p in m.parts
        g = p.g
        n = p.n
        if g.kind = "pop"
            p.age = p.age + dt
            if p.age >= p.life
                Fx_Spawn(p, false)
            else
                f = p.age / p.life
                if g.hold > 0.0
                    ' Se marca de golpe, se queda un buen rato y luego se desvanece despacio (agujeros de bala).
                    if f < 0.06
                        a = f / 0.06
                        s = 1.45 - 0.45 * a
                    else if f < g.hold
                        a = 1.0
                        s = 1.0
                    else
                        a = 1.0 - (f - g.hold) / (1.0 - g.hold)
                        s = 1.0
                    end if
                else if f < 0.18
                    ' Aparece rapido, se mantiene y se desvanece.
                    a = f / 0.18
                    s = 0.55 + 0.6 * a
                else
                    a = 1.0 - (f - 0.18) / 0.82
                    s = 1.15 - 0.15 * (f - 0.18) / 0.82
                end if
                n.opacity = p.op * a
                n.scale = [s, s]
                ' Espadas que chocan: vibran al principio.
                if g.img = "swords" then n.rotation = p.baseRot + 0.16 * Sin(p.age * 28.0) * (1.0 - f)
            end if
        else if g.kind = "mist" or g.kind = "ping" or g.kind = "breathe" or g.kind = "sweep" or g.kind = "flash"
            Fx_Life(p, dt)
        else
            p.ph = p.ph + dt
            p.x = p.x + (p.vx + Sin(p.ph * 1.3) * g.sway) * dt
            p.y = p.y + p.vy * dt
            if p.y > 1100 or p.y < -440 or p.x > 1990 or p.x < -440
                Fx_Spawn(p, false)
            else
                n.translation = [p.x, p.y]
                if p.spin <> 0.0
                    p.rot = p.rot + p.spin * dt
                    n.rotation = p.rot
                end if
                if g.tw > 0 then n.opacity = p.op * (0.4 + 0.6 * Abs(Sin(p.ph * p.fs)))
                if g.flap > 0
                    f = 0.3 + 0.7 * Abs(Sin(p.ph * g.flap))
                    if g.img = "bird"
                        n.scale = [1.0, f]
                    else if g.img = "dragon"
                        n.scale = [1.0, 0.66 + 0.34 * Abs(Sin(p.ph * g.flap))]
                    else
                        n.scale = [f, 1.0]
                    end if
                end if
            end if
        end if
        ' Se muestra una sola vez (escribir el campo en cada cuadro gasta CPU sin necesidad).
        if not p.shown
            p.shown = true
            n.visible = true
        end if
    end for
end sub

' Efectos con ciclo de vida: aparecen, se mueven y se desvanecen solos.
sub Fx_Life(p as object, dt as float)
    g = p.g
    n = p.n
    p.age = p.age + dt
    if p.age >= p.life
        Fx_Spawn(p, false)
        return
    end if
    f = p.age / p.life
    kind = g.kind
    if kind = "mist"
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        a = Sin(3.14159 * f)
        n.opacity = p.op * a * a
        s = 1.0 + g.grow * f
        n.scale = [s, s]
        n.translation = [p.x, p.y]
    else if kind = "ping"
        s = 0.15 + g.grow * f
        a = 1.0 - f
        e = f * 14.0
        if e > 1.0 then e = 1.0
        n.opacity = p.op * a * a * e
        n.scale = [s, s]
        n.translation = [p.x, p.y]
    else if kind = "breathe"
        a = Sin(3.14159 * f)
        n.opacity = p.op * a * Sqr(a)
        p.rot = p.baseRot + 0.06 * Sin(6.28318 * f)
        n.rotation = p.rot
        n.translation = [p.x, p.y]
    else if kind = "sweep"
        p.y = p.y + p.vy * dt
        a = Sin(3.14159 * f)
        n.opacity = p.op * Sqr(a)
        n.translation = [p.x, p.y]
    else
        if f < 0.12 then a = f / 0.12 else a = (1.0 - f) / 0.88
        n.opacity = p.op * a * a
        s = 0.8 + 0.4 * f
        n.scale = [s, s]
        n.translation = [p.x, p.y]
    end if
end sub

' Lluvia de luz al elegir un titulo (estelas de los colores del modo de ambiente).
sub init()
    m.burst = m.top.findNode("burst")
    m.tick = m.top.findNode("tick")
    m.tick.observeField("fire", "onTick")
    m.tickOn = false
    m.clock = CreateObject("roTimespan")
    m.last = 0
    m.rain = []
    m.rainPool = []
    m.pal = Fx_Palette("normal")
end sub

function Fx_Palette(mode as string) as object
    if mode = "scifi" then return ["0x22D3EEFF", "0x3B82F6FF"]
    if mode = "terror" then return ["0xEF4444FF", "0xF97316FF"]
    if mode = "accion" then return ["0xF97316FF", "0xFACC15FF"]
    if mode = "fantasia" then return ["0xA78BFAFF", "0x2DD4BFFF"]
    if mode = "aventura" then return ["0xFBBF24FF", "0xEA580CFF"]
    if mode = "romance" then return ["0xF472B6FF", "0xA855F7FF"]
    if mode = "comedia" then return ["0xFACC15FF", "0x2DD4BFFF"]
    if mode = "anime" then return ["0xF43F5EFF", "0x38BDF8FF"]
    if mode = "superheroes" then return ["0xEF4444FF", "0x3B82F6FF"]
    return ["0x3B82F6FF", "0xA855F7FF"]
end function

sub onMode()
    mode = m.top.mode
    if mode = invalid or mode = "" then mode = "normal"
    m.pal = Fx_Palette(mode)
end sub

sub onCmd()
    c = m.top.cmd
    if type(c) <> "roAssociativeArray" then return
    if c.type = "rain" then Fx_RainStart()
end sub

sub Fx_RainStart()
    if m.rainPool.Count() = 0
        for i = 1 to 24
            node = m.burst.createChild("Poster")
            node.uri = "pkg:/images/fx_streak.png"
            node.width = 4
            node.visible = false
            m.rainPool.Push(node)
        end for
    end if
    m.rain = []
    pal = m.pal
    i = 0
    for each node in m.rainPool
        h = 54 + Rnd(0) * 46
        node.height = h
        node.blendColor = pal[i mod 2]
        node.opacity = 0.9
        node.visible = false
        m.rain.Push({ n: node, x: 140 + Rnd(0) * 1640, y: 0.0 - h, vy: 1500 + Rnd(0) * 600, wait: Rnd(0) * 0.4, done: false })
        i = i + 1
    end for
    if m.tickOn then return
    m.tickOn = true
    m.last = m.clock.TotalMilliseconds()
    m.tick.control = "start"
end sub

sub onTick()
    now = m.clock.TotalMilliseconds()
    dt = (now - m.last) / 1000.0
    m.last = now
    if dt > 0.12 then dt = 0.12
    pending = false
    for each q in m.rain
        if not q.done
            if q.wait > 0
                q.wait = q.wait - dt
                pending = true
            else
                q.y = q.y + q.vy * dt
                if q.y > 1100
                    q.done = true
                    q.n.visible = false
                else
                    q.n.translation = [q.x, q.y]
                    q.n.visible = true
                    pending = true
                end if
            end if
        end if
    end for
    if not pending
        m.rain = []
        m.tick.control = "stop"
        m.tickOn = false
    end if
end sub

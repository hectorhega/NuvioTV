' ===== Fondo animado =====
' Se usa igual que un Poster: basta asignar "uri".
'   - Una ruta normal (pkg:/images/...) muestra una imagen fija.
'   - "anim:<nombre>" reproduce en bucle los cuadros pkg:/images/anim/<nombre>_00.jpg, _01.jpg...
' La animación se detiene sola cuando el fondo queda oculto o cuando el reproductor
' (id indicado en pauseId) está visible, para no gastar recursos durante el video.
sub init()
    m.still = m.top.FindNode("still")
    m.tick = m.top.FindNode("tick")
    m.tick.ObserveField("fire", "OnTick")
    m.frames = []
    m.cur = 0
    m.curName = ""
    m.pauseNode = invalid
end sub

function AnimDefs() as Object
    return {
        adv_space: { count: 7,  delay: 0.10 }
        adv_m3u:   { count: 29, delay: 0.11 }
        aot_space: { count: 47, delay: 0.08 }
        aot_m3u:   { count: 24, delay: 0.15 }
        rick_space: { count: 60, delay: 0.0665 }
        twd_m3u:   { count: 16, delay: 0.10 }
        twd_space: { count: 36, delay: 0.10 }
        rick_m3u:  { count: 24, delay: 0.058 }
        strato_space: { count: 30, delay: 0.14 }
        strato_m3u:   { count: 16, delay: 0.10 }
    }
end function

sub OnUriChange()
    u = m.top.uri
    if Left(u, 5) = "anim:"
        StartAnim(Mid(u, 6))
    else
        StopAnim()
        m.still.uri = u
    end if
end sub

sub OnSizeChange()
    m.still.width = m.top.bgWidth
    m.still.height = m.top.bgHeight
    for each f in m.frames
        f.width = m.top.bgWidth
        f.height = m.top.bgHeight
    end for
end sub

function AnimFramePath(name as String, i as Integer) as String
    return "pkg:/images/anim/" + name + "_" + Right("0" + i.ToStr(), 2) + ".jpg"
end function

sub StartAnim(name as String)
    defs = AnimDefs()
    if not defs.DoesExist(name) then return
    if m.curName = name and m.frames.Count() > 0 then return
    StopAnim()
    d = defs[name]
    ' La primera imagen queda de fondo fijo mientras cargan los cuadros.
    m.still.uri = AnimFramePath(name, 0)
    for i = 0 to d.count - 1
        p = m.top.CreateChild("Poster")
        p.uri = AnimFramePath(name, i)
        p.width = m.top.bgWidth
        p.height = m.top.bgHeight
        p.loadDisplayMode = "scaleToFill"
        p.visible = (i = 0)
        m.frames.Push(p)
    end for
    m.cur = 0
    m.curName = name
    m.tick.duration = d.delay
    m.tick.control = "start"
end sub

sub StopAnim()
    m.tick.control = "stop"
    for each f in m.frames
        m.top.RemoveChild(f)
    end for
    m.frames = []
    m.cur = 0
    m.curName = ""
end sub

sub OnTick()
    if m.frames.Count() = 0 then return
    if AnimBlocked() then return
    n = m.cur + 1
    if n >= m.frames.Count() then n = 0
    f = m.frames[n]
    st = f.loadStatus
    if st = "ready"
        f.visible = true
        m.frames[m.cur].visible = false
        m.cur = n
    else if st = "failed"
        m.cur = n
    end if
end sub

' Verdadero si el fondo no se ve (alguna pantalla padre oculta) o si el reproductor está encima.
function AnimBlocked() as Boolean
    p = m.top
    while p <> invalid
        if p.visible = false then return true
        p = p.GetParent()
    end while
    id = m.top.pauseId
    if id <> ""
        if m.pauseNode = invalid
            q = m.top.GetParent()
            while q <> invalid and m.pauseNode = invalid
                m.pauseNode = q.FindNode(id)
                q = q.GetParent()
            end while
        end if
        if m.pauseNode <> invalid
            if m.pauseNode.visible = true
                if m.pauseNode.displayMode <> "embedded" then return true
            end if
        end if
    end if
    return false
end function

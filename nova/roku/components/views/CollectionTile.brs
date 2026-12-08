' Tarjeta de la rejilla de la Coleccion (peliculas o series guardadas).

sub init()
    m.frame = m.top.findNode("frame")
    m.name = m.top.findNode("name")
    m.art = m.top.findNode("art")
    m.strip = m.top.findNode("strip")
    m.stripName = m.top.findNode("strip_name")
    m.ring = m.top.findNode("ring")
end sub

sub onSize()
    w = m.top.width
    h = m.top.height
    if w <= 0 or h <= 0 then return
    m.frame.width = w
    m.frame.height = h
    m.name.width = w - 28
    m.name.height = h - 28
    m.art.width = w
    m.art.height = h
    m.art.loadWidth = w
    m.art.loadHeight = h
    m.strip.translation = [0, h - 70]
    m.strip.width = w
    m.stripName.translation = [12, h - 66]
    m.stripName.width = w - 24
    m.ring.width = w
    m.ring.height = h
end sub

sub onContent()
    item = m.top.itemContent
    if item = invalid then return
    m.name.text = item.title
    m.stripName.text = item.title
    m.art.uri = item.HDPosterUrl
    onFocus()
end sub

sub onFocus()
    on = m.top.itemHasFocus and m.top.gridHasFocus
    m.ring.visible = on
    m.strip.visible = on
    m.stripName.visible = on
    if on
        accent = m.global.accent
        if accent <> invalid and accent <> "" then m.ring.blendColor = accent
    end if
end sub

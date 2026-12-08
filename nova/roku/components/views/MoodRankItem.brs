' Tarjeta del primer carril del modo ambiente: numero grande a la izquierda y portada encima (estilo Top 10).
sub init()
    m.body = m.top.findNode("body")
    m.num = m.top.findNode("num")
    m.card = m.top.findNode("card")
    m.frame = m.top.findNode("frame")
    m.mask = m.top.findNode("mask")
    m.art = m.top.findNode("art")
    m.caps = m.top.findNode("capsHolder")
    m.ring = m.top.findNode("ring")
    m.name = m.top.findNode("name")
    m.name.font.size = 24
    Mask_Apply(m.mask, 190, 285)
    Mask_Caps(m.caps, 190, 285, 22, "0x000000FF")
    m.host = invalid
    m.hostFocus = false
    m.retried = false
    m.art.observeField("loadStatus", "onArtStatus")
end sub

sub onContent()
    item = m.top.itemContent
    if item = invalid then return
    rank = 1
    if item.hasField("rank") and item.rank > 0 then rank = item.rank
    if rank > 10 then rank = 10
    m.num.uri = "pkg:/images/top10_" + rank.ToStr() + ".png"
    m.retried = false
    m.frame.visible = true
    m.art.uri = item.HDPosterUrl
    t = item.title
    if t = invalid then t = ""
    m.name.text = t
    Rank_Hook(item)
    onFocusState()
end sub

' Escucha al carril: la pantalla le avisa (campo hasFocus) cuando el selector esta o no en este carril.
sub Rank_Hook(item as object)
    parent = item.getParent()
    if parent = invalid then return
    if m.host <> invalid and m.host.isSameNode(parent) then return
    if m.host <> invalid then m.host.unobserveFieldScoped("hasFocus")
    m.host = parent
    m.hostFocus = false
    if parent.hasField("hasFocus")
        m.hostFocus = parent.hasFocus = true
        parent.observeFieldScoped("hasFocus", "onHostFocus")
    end if
end sub

sub onHostFocus()
    if m.host = invalid then return
    m.hostFocus = m.host.hasFocus = true
    onFocusState()
end sub

sub onFocusState()
    focused = m.top.itemHasFocus
    if m.top.focusPercent > 0.001 then focused = m.top.focusPercent > 0.5
    on = focused and m.hostFocus
    m.ring.visible = on
    sc = 1.0
    if on then sc = 1.06
    m.body.scale = [sc, sc]
    m.body.scaleRotateCenter = [150, 170]
end sub

sub onArtStatus()
    st = m.art.loadStatus
    m.frame.visible = st <> "ready"
    if st <> "failed" then return
    item = m.top.itemContent
    if item = invalid then return
    if not m.retried and Left(m.art.uri, 4) = "http"
        m.retried = true
        u = m.art.uri
        m.art.uri = ""
        m.art.uri = u
    end if
end sub

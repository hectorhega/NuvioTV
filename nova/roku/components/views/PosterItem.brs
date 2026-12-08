sub init()
    m.frame = m.top.findNode("frame")
    m.name = m.top.findNode("name")
    m.mask = m.top.findNode("mask")
    m.capsHolder = m.top.findNode("capsHolder")
    m.art = m.top.findNode("art")
    m.shade = m.top.findNode("shade")
    m.cw = m.top.findNode("cw")
    m.badgeBg = m.top.findNode("badgeBg")
    m.badge = m.top.findNode("badge")
    m.kicker = m.top.findNode("kicker")
    m.cardTitle = m.top.findNode("cardTitle")
    m.cardSub = m.top.findNode("cardSub")
    m.track = m.top.findNode("track")
    m.bar = m.top.findNode("bar")
    m.ring = m.top.findNode("ring")
    m.watched = m.top.findNode("watched")
    m.watchedDot = m.top.findNode("watchedDot")
    m.seenRow = false
    m.body = m.top.findNode("body")
    m.rankNum = m.top.findNode("rankNum")
    m.ox = 0
    m.under = m.body.createChild("Label")
    m.under.font = "font:SmallestSystemFont"
    m.under.font.size = 28
    m.under.color = "0xF2F2F7FF"
    m.under.maxLines = 1
    m.under.height = 46
    m.under.horizAlign = "center"
    m.under.vertAlign = "center"
    m.under.visible = false
    paintRing()
    m.global.observeField("accent", "paintRing")
    if m.global.hasField("expandShift") then m.global.observeField("expandShift", "applyShift")
    m.badge.font.size = 19
    m.kicker.font.size = 22
    m.cardTitle.font.size = 27
    m.cardSub.font.size = 22
    m.landscape = false
    m.moreGrid = false
    m.reported = false
    ' La tarjeta "Más" del modo ambiente se expande si permanece enfocada.
    m.moreHoldTimer = CreateObject("roSGNode", "Timer")
    m.moreHoldTimer.duration = 0.85
    m.moreHoldTimer.repeat = false
    m.moreHoldTimer.observeField("fire", "onMoreHold")
    m.moreExpandAnim = CreateObject("roSGNode", "Animation")
    m.moreExpandAnim.duration = 0.32
    m.moreExpandAnim.easeFunction = "outQuad"
    scaleAnim = m.moreExpandAnim.createChild("Vector2DFieldInterpolator")
    scaleAnim.key = [0.0, 1.0]
    scaleAnim.keyValue = [[1.0, 1.0], [1.22, 1.22]]
    scaleAnim.fieldToInterp = "body.scale"
    m.top.appendChild(m.moreExpandAnim)
    m.moreExpanded = false
    m.art.observeField("loadStatus", "onArtStatus")
end sub

sub onArtStatus()
    m.frame.visible = m.art.loadStatus <> "ready"
    if m.art.loadStatus <> "failed" then return
    item = m.top.itemContent
    if item = invalid then return
    if item.hasField("remote") and item.remote <> "" and Left(m.art.uri, 4) <> "http" and m.art.uri <> item.remote
        m.art.uri = item.remote
        return
    end if
    if m.retried <> true and Left(m.art.uri, 4) = "http"
        m.retried = true
        u = m.art.uri
        m.art.uri = ""
        m.art.uri = u
        return
    end if
    if not item.hasField("fallback") then return
    if item.fallback <> "" and m.art.uri <> item.fallback then m.art.uri = item.fallback
end sub

function fieldOf(item as object, name as string) as string
    if not item.hasField(name) then return ""
    v = item.getField(name)
    if v = invalid or GetInterface(v, "ifString") = invalid then return ""
    return v
end function

sub applyShift()
    ' No sobrescribir la animación de centrado con el escalado normal del foco.
    shift = 0
    if m.global.hasField("expandShift") then shift = m.global.expandShift
    dx = 0
    if shift > 0
        item = m.top.itemContent
        row = m.global.expandRow
        if item <> invalid and row <> invalid
            parent = item.getParent()
            if parent <> invalid and parent.isSameNode(row)
                if itemIndex(item, parent) > m.global.expandIndex then dx = shift
            end if
        end if
    end if
    scale = 1.0
    if m.top.itemHasFocus
        fp = m.top.focusPercent
        if fp > 0.001
            if fp > 1 then fp = 1
            scale = 1.0 + (0.07 * fp)
        else
            scale = 1.06
        end if
    end if
    m.body.scale = [scale, scale]
    ox = -((m.top.width * (scale - 1.0)) / 2.0)
    oy = -((m.top.height * (scale - 1.0)) / 2.0)
    m.body.translation = [dx + ox, oy]
end sub

function itemIndex(item as object, parent as object) as integer
    if item.hasField("idx") then return item.idx
    if m.indexOf <> invalid and m.indexOf.isSameNode(item) then return m.indexCache
    idx = -1
    for i = 0 to parent.getChildCount() - 1
        if parent.getChild(i).isSameNode(item)
            idx = i
            exit for
        end if
    end for
    m.indexOf = item
    m.indexCache = idx
    return idx
end function

function IsMoreGrid() as boolean
    node = m.top.getParent()
    while node <> invalid
        if node.subtype() = "MarkupGrid" then return true
        node = node.getParent()
    end while
    return false
end function

sub onContent()
    item = m.top.itemContent
    if item = invalid then return
    if m.global.hasField("expandShift") then applyShift()
    wasMoreGrid = m.moreGrid
    m.moreGrid = IsMoreGrid()
    if wasMoreGrid <> m.moreGrid
        onSize()
        return
    end if
    rankOx = Rank_Ox(item)
    if rankOx <> m.ox
        onSize()
        return
    end if
    Rank_Paint(item)
    if item.hasField("watched") and (m.watchItem = invalid or not item.isSameNode(m.watchItem))
        if m.watchItem <> invalid then m.watchItem.unobserveFieldScoped("watched")
        m.watchItem = item
        item.observeFieldScoped("watched", "onWatched")
    end if
    onWatched()
    m.name.text = item.title
    m.retried = false
    m.art.uri = item.HDPosterUrl
    isMore = fieldOf(item, "itemType") = "seeall"
    if m.moreStyle = invalid then m.moreStyle = false
    if isMore <> m.moreStyle
        m.moreStyle = isMore
        if isMore
            m.name.font = "font:MediumBoldSystemFont"
            m.frame.blendColor = "0xFFFFFF40"
        else
            m.name.font = "font:SmallestSystemFont"
            m.frame.blendColor = "0x151B15FF"
        end if
    end if
    isFolder = fieldOf(item, "itemType") = "folder"
    m.body.visible = not item.hasField("heroCard")
    Under_Paint()
    Gif_Update(m.ring.visible)
    if fieldOf(item, "itemType") = "seeall"
        m.art.uri = ""
        m.frame.visible = true
        m.cw.visible = false
        m.shade.visible = false
        m.name.visible = true
        m.name.maxLines = 2
        m.name.vertAlign = "center"
        m.name.color = "0xFFFFFFFF"
        m.name.translation = [m.ox + 14, 14]
        m.name.width = m.top.width - m.ox - 28
        m.name.height = m.top.height - 28
        m.name.text = item.title + "  ›"
    else if isFolder
        hide = item.hasField("hideTitle") and item.hideTitle = true
        m.cw.visible = false
        m.shade.visible = not hide
        m.name.visible = not hide
        m.name.maxLines = 1
        m.name.vertAlign = "bottom"
        m.name.color = "0xFFFFFFFF"
        m.name.translation = [m.ox + 12, m.top.height - 62]
        m.name.height = 50
        m.frame.visible = m.art.loadStatus <> "ready"
    else if m.landscape
        m.name.visible = false
        m.shade.visible = true
        m.cw.visible = true
        layoutCard(item)
    else
        m.name.visible = true
        m.name.maxLines = 5
        m.name.vertAlign = "center"
        m.name.color = "0xC9C9D6FF"
        m.name.translation = [m.ox + 14, 14]
        m.name.height = m.top.height - 28
        m.shade.visible = false
        m.cw.visible = false
    end if
    progress = 0.0
    if item.hasField("progress") then progress = item.progress
    if progress > 0.01
        m.track.visible = true
        m.bar.visible = true
        accent = "0x107C10FF"
        if m.global.hasField("accent") then accent = m.global.accent
        m.bar.color = accent
        if progress > 1 then progress = 1
        m.bar.width = m.track.width * progress
    else
        m.track.visible = false
        m.bar.visible = false
    end if
end sub

sub layoutCard(item as object)
    w = m.top.width
    h = m.top.height
    if w <= 0 or h <= 0 then return
    pad = 22
    badge = fieldOf(item, "badge")
    m.badge.text = badge
    m.badgeBg.visible = badge <> ""
    m.badge.visible = badge <> ""
    if badge <> ""
        m.badge.width = 0
        m.badge.height = 0
        bw = m.badge.boundingRect().width
        if bw <= 0 then bw = Len(badge) * 10
        bw = bw + 30
        if bw > w - 32 then bw = w - 32
        m.badgeBg.width = bw
        m.badgeBg.height = 40
        m.badgeBg.translation = [w - 15 - bw, 15]
        m.badge.width = bw
        m.badge.height = 40
        m.badge.translation = [w - 15 - bw, 15]
    end if
    kicker = fieldOf(item, "kicker")
    subText = fieldOf(item, "subtitle")
    m.kicker.text = kicker
    m.cardTitle.text = item.title
    m.cardSub.text = subText
    m.kicker.visible = kicker <> ""
    m.cardSub.visible = subText <> ""
    textW = w - pad * 2
    m.kicker.width = textW
    m.cardTitle.width = textW
    m.cardSub.width = textW
    y = h - pad
    if subText <> ""
        y = y - 30
        m.cardSub.translation = [pad, y]
    end if
    y = y - 38
    m.cardTitle.translation = [pad, y]
    if kicker <> ""
        y = y - 30
        m.kicker.translation = [pad, y]
    end if
end sub

' Tarjetas "Top 10": a la izquierda el numero grande y a la derecha la portada.
function Rank_Ox(item as dynamic) as integer
    if item = invalid then return 0
    if not item.hasField("rank") then return 0
    if item.rank > 0 and m.top.width >= 300 then return 150
    return 0
end function

sub Rank_Paint(item as dynamic)
    if m.ox > 0 and item <> invalid and item.hasField("rank")
        r = item.rank
        if r > 10 then r = 10
        m.rankNum.uri = "pkg:/images/top10_" + r.ToStr() + ".png"
        m.rankNum.width = 170
        m.rankNum.height = m.top.height
        m.rankNum.visible = true
    else
        m.rankNum.visible = false
    end if
end sub

sub onSize()
    w = m.top.width
    h = m.top.height
    if w <= 0 or h <= 0 then return
    m.ox = Rank_Ox(m.top.itemContent)
    ox = m.ox
    pw = w - ox
    m.landscape = pw > h
    Under_Paint()
    imageH = h
    if m.moreGrid then imageH = h - 54
    if imageH < 60 then imageH = h
    m.frame.translation = [ox, 0]
    m.frame.width = pw
    m.frame.height = imageH
    m.mask.translation = [ox, 0]
    m.capsHolder.translation = [ox, 0]
    if m.landscape
        m.mask.maskUri = "pkg:/images/mask_landscape.png"
    else if pw = h
        m.mask.maskUri = "pkg:/images/mask_square.png"
    else
        m.mask.maskUri = "pkg:/images/mask_poster.png"
    end if
    Mask_Apply(m.mask, pw, imageH)
    Mask_Caps(m.capsHolder, pw, imageH, 22, "0x000000FF")
    m.ring.translation = [ox, 0]
    m.ring.width = pw
    m.ring.height = imageH
    m.art.width = pw
    m.art.height = imageH
    m.art.loadWidth = pw
    m.art.loadHeight = imageH
    m.shade.width = pw
    m.shade.height = imageH
    m.shade.translation = [0, 0]
    m.name.width = pw - 28
    m.name.height = imageH - 28
    if m.landscape
        m.track.width = pw - 40
        m.track.height = 6
        m.track.color = "0x0000004D"
        m.track.translation = [ox + 20, imageH - 14]
        m.bar.height = 6
        m.bar.translation = [ox + 20, imageH - 14]
    else
        m.track.width = pw - 24
        m.track.height = 6
        m.track.color = "0xFFFFFF40"
        m.track.translation = [ox + 12, imageH - 14]
        m.bar.height = 6
        m.bar.translation = [ox + 12, imageH - 14]
    end if
    Rank_Paint(m.top.itemContent)
    applyShift()
    onContent()
end sub

sub paintRing()
    if m.global.hasField("accent")
        m.ring.blendColor = m.global.accent
        m.watchedDot.blendColor = m.global.accent
    end if
end sub

sub Gif_Update(focused as boolean)
    item = m.top.itemContent
    url = ""
    if focused and item <> invalid and not item.hasField("heroCard") then url = fieldOf(item, "gif")
    if url <> "" and LCase(Left(url, 4)) <> "http" then url = ""
    if not m.global.hasField("gifCard") then return
    if url <> ""
        if m.gifSent = url then return
        m.gifSent = url
        m.global.gifUrl = url
        m.global.gifCard = m.top
    else if m.gifSent <> invalid
        m.gifSent = invalid
        card = m.global.gifCard
        if card <> invalid and card.isSameNode(m.top)
            m.global.gifUrl = ""
            m.global.gifCard = invalid
        end if
    end if
end sub

sub onWatched()
    item = m.top.itemContent
    show = false
    if item <> invalid and item.hasField("watched") then show = item.watched = true
    m.watched.visible = show and not m.landscape
    m.watched.translation = [m.top.width - 44, 10]
end sub

sub onItemFocus()
    if m.top.focusPercent > 0.001 then m.gotPercent = true
    item = m.top.itemHasFocus
    if m.gotPercent = true then item = m.top.focusPercent > 0.5
    content = m.top.itemContent
    isMoreCard = content <> invalid and fieldOf(content, "itemType") = "seeall"
    if isMoreCard and item
        m.moreHoldTimer.control = "stop"
        m.moreHoldTimer.control = "start"
    else
        m.moreHoldTimer.control = "stop"
        if m.moreExpanded
            m.moreExpandAnim.control = "stop"
            m.body.scale = [1.0, 1.0]
            m.moreExpanded = false
        end if
    end if
    m.ring.visible = item and m.top.rowHasFocus and m.top.rowListHasFocus
    if not m.seenRow and (m.top.rowHasFocus or m.top.rowListHasFocus) then m.seenRow = true
    if not m.seenRow then m.ring.visible = item and Host_Focused()
    focused = m.ring.visible
    applyShift()
    Gif_Update(focused and (m.gotPercent <> true or m.top.focusPercent > 0.95))
    if focused = m.reported then return
    m.reported = focused
    if focused and not m.landscape and m.ox = 0 and m.global.hasField("focusCard") then m.global.focusCard = m.top
end sub

sub onMoreHold()
    item = m.top.itemContent
    if item = invalid or fieldOf(item, "itemType") <> "seeall" then return
    if not m.top.itemHasFocus or not m.top.isInFocusChain() then return
    m.moreExpanded = true
    m.moreExpandAnim.control = "start"
end sub

function Host_Focused() as boolean
    if m.host = invalid
        node = m.top.getParent()
        while node <> invalid
            if node.subtype() = "RowList"
                m.host = node
                exit while
            end if
            node = node.getParent()
        end while
    end if
    if m.host = invalid then return true
    return m.host.isInFocusChain()
end function

sub Under_Paint()
    item = m.top.itemContent
    show = false
    if item <> invalid
        kind = fieldOf(item, "itemType")
        parent = item.getParent()
        show = kind <> "folder" and kind <> "seeall" and parent <> invalid and parent.hasField("labels") and parent.labels = true
    end if
    m.under.visible = show
    if not show then return
    m.under.text = item.title
    m.under.width = m.top.width - 8
    if m.moreGrid
        m.under.font = "font:SmallBoldSystemFont"
        m.under.font.size = 30
        m.under.height = 50
        m.under.translation = [4, m.top.height - 52]
    else
        m.under.font = "font:SmallBoldSystemFont"
        m.under.font.size = 26
        m.under.height = 42
        m.under.translation = [4, m.top.height + 4]
    end if
end sub

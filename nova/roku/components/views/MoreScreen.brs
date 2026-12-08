' Pantalla completa "Más": cuadrícula con todas las portadas de un carril.
' Al bajar avisa (event.type = "near") para que MainScene cargue más portadas.

sub init()
    m.grid = m.top.findNode("grid")
    m.mark = m.top.findNode("mark")
    m.titleLabel = m.top.findNode("title")
    m.infoLabel = m.top.findNode("info")
    m.loadText = m.top.findNode("loadText")
    m.cols = 6
    m.lastNear = -1
    m.loadText.text = L("Cargando más...")
    m.guard = false
    m.keepIdx = 0
    m.guardTimer = m.top.findNode("guardTimer")
    m.guardTimer.observeField("fire", "onGuardEnd")
    m.grid.observeField("itemSelected", "onSelected")
    m.grid.observeField("itemFocused", "onItemFocused")
    m.top.observeField("focusedChild", "onFocusChanged")
    m.spotlight = m.top.findNode("spotlight")
    m.spotlightTitle = m.top.findNode("spotlightTitle")
    m.spotlightDim = m.top.findNode("spotlightDim")
    m.spotlightTimer = m.top.findNode("spotlightTimer")
    m.spotlightAnimation = m.top.findNode("spotlightAnimation")
    m.spotlightTimer.observeField("fire", "onSpotlightDelay")
    m.spotlightVisible = false
    m.spotlightTimer.control = "stop"
end sub

sub onTitle()
    m.titleLabel.text = m.top.title
end sub

sub onInfo()
    m.infoLabel.text = m.top.info
end sub

sub applyAccent()
    color = m.top.accent
    if color = "" then return
    m.mark.color = color
end sub

sub onShape()
    shape = m.top.shape
    ' La vista Más usa siempre seis columnas y dos filas visibles.
    ' El tamaño aprovecha el ancho de TV y mantiene títulos legibles debajo.
    m.cols = 6
    m.grid.numColumns = 6
    m.grid.numRows = 2
    if shape = "landscape" or shape = "card"
        m.grid.translation = [32, 150]
        m.grid.itemSize = [300, 220]
        m.grid.itemSpacing = [10, 40]
    else if shape = "square"
        m.grid.translation = [32, 150]
        m.grid.itemSize = [300, 360]
        m.grid.itemSpacing = [10, 36]
    else
        m.grid.translation = [32, 110]
        m.grid.itemSize = [300, 460]
        m.grid.itemSpacing = [10, 30]
    end if
    ' Overlay destacado siempre por encima de las portadas y centrado en pantalla.
    ' El destacado ocupa más área sin perder la proporción de la portada.
    ow = Int(m.grid.itemSize[0] * 1.85)
    oh = Int(m.grid.itemSize[1] * 1.85)
    m.spotlight.width = ow
    m.spotlight.height = oh
    sx = Int((1920 - ow) / 2)
    sy = Int((1080 - oh) / 2) - 26
    m.spotlight.translation = [sx, sy]
    m.spotlightTitle.width = 1100
    ' Acercar el título a la portada para que quede justo debajo y no perdido más abajo.
    m.spotlightTitle.translation = [Int((1920 - 1100) / 2), sy + oh - 72]
end sub

sub onContent()
    hideSpotlight()
    m.lastNear = -1
    if m.top.content <> invalid
        if m.top.content.hasField("labels") then m.top.content.labels = true else m.top.content.addFields({ labels: true })
    end if
    m.grid.content = m.top.content
    m.grid.jumpToItem = 0
end sub

' Agrega portadas nuevas al final de una sola vez, sin reiniciar la cuadrícula.
sub onAddItems()
    nodes = m.top.addItems
    root = m.top.content
    if root = invalid or type(nodes) <> "roArray" or nodes.Count() = 0 then return
    idx = m.grid.itemFocused
    if idx < 0 then idx = 0
    m.keepIdx = idx
    m.guard = idx > 0
    root.appendChildren(nodes)
    if idx > 0
        m.grid.jumpToItem = idx
        m.guardTimer.control = "stop"
        m.guardTimer.control = "start"
    end if
end sub

sub onGuardEnd()
    m.guard = false
end sub

sub onLoading()
    m.loadText.visible = m.top.loading
end sub

sub onActive()
    if m.top.active then m.grid.setFocus(true)
end sub

sub onSelected()
    hideSpotlight()
    m.top.event = { type: "select", index: m.grid.itemSelected }
end sub

sub onItemFocused()
    hideSpotlight()
    m.spotlightTimer.control = "start"
    root = m.top.content
    if root = invalid then return
    n = root.getChildCount()
    idx = m.grid.itemFocused
    if idx < 0 then return
    if m.guard and idx = 0 and m.keepIdx > 0
        m.grid.jumpToItem = m.keepIdx
        return
    end if
    if m.guard then m.keepIdx = idx
    if idx >= n - m.cols * 2 and m.lastNear <> n
        m.lastNear = n
        m.top.event = { type: "near", count: n }
    end if
end sub

sub hideSpotlight()
    if m.spotlightTimer <> invalid then m.spotlightTimer.control = "stop"
    if m.spotlightAnimation <> invalid then m.spotlightAnimation.control = "stop"
    if m.spotlight <> invalid then m.spotlight.visible = false
    if m.spotlightTitle <> invalid
        m.spotlightTitle.visible = false
        m.spotlightTitle.text = ""
        m.spotlightTitle.opacity = 0.0
    end if
    if m.spotlightDim <> invalid
        m.spotlightDim.opacity = 0.0
        m.spotlightDim.visible = false
    end if
    m.spotlightVisible = false
end sub

sub onSpotlightDelay()
    if not m.top.visible or not m.top.active then return
    idx = m.grid.itemFocused
    root = m.top.content
    if root = invalid or idx < 0 or idx >= root.getChildCount() then return
    item = root.getChild(idx)
    if item = invalid or not item.hasField("HDPosterUrl") then return
    uri = item.HDPosterUrl
    if uri = invalid or uri = "" then return
    titleText = ""
    if item.hasField("title") and item.title <> invalid then titleText = item.title

    m.spotlightAnimation.control = "stop"
    m.spotlight.uri = uri
    m.spotlight.scale = [0.88, 0.88]
    m.spotlight.opacity = 0.0
    m.spotlightTitle.text = titleText
    m.spotlightTitle.opacity = 0.0
    m.spotlightTitle.visible = titleText <> ""
    m.spotlightDim.opacity = 0.0
    m.spotlightDim.visible = true
    m.spotlight.visible = true
    m.spotlightAnimation.control = "start"
    m.spotlightVisible = true
end sub

sub onFocusChanged()
    if m.top.visible and m.top.hasFocus()
        m.grid.setFocus(true)
    else
        hideSpotlight()
    end if
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "back"
        m.top.event = { type: "back" }
        return true
    end if
    return false
end function

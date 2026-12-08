sub init()
    L_Texts(["heading", "subheading"])
    m.row = m.top.findNode("row")
    m.glow = m.top.findNode("glow")
    m.top.findNode("heading").font.size = 84
    m.top.findNode("subheading").font.size = 38
    m.top.findNode("instructions").font.size = 30
    m.items = []
    m.index = 0
    m.drawer = m.top.findNode("avatarDrawer")
    m.avatarChoices = m.top.findNode("avatarChoices")
    m.avatarItems = []
    m.avatarIndex = 0
    m.drawerOpen = false
    m.avatarPaths = ["pkg:/images/profiles/ajolote_rosa.png", "pkg:/images/profiles/gatito_amarillo.png", "pkg:/images/profiles/vaquita.png", "pkg:/images/profiles/cocodrilo_lentes.png", "pkg:/images/profiles/aguila.png", "pkg:/images/profiles/pulpo_lindo.png"]
    m.namePulse = m.top.findNode("namePulse")
    m.namePulse.observeField("fire", "onNamePulse")
    m.pulseIndex = 0
    m.nameColors = ["0xFF76D9FF", "0xD69BFFFF", "0xFFB86BFF", "0x8EF0C8FF"]
end sub

sub build()
    priorId = Str_Of(m.top.focusedId)
    m.row.removeChildrenIndex(m.row.getChildCount(), 0)
    m.items = []
    list = m.top.profiles
    if list = invalid then list = []
    entries = []
    for each p in list
        entries.Push({ id: p.id, name: Str_Glyphs(Str_Of(p.name)), color: p.color, avatar: Str_Of(p.avatar), pin: p.pin = true })
    end for
    if entries.Count() < 4 then entries.Push({ id: "__add", name: L("Agregar"), color: "3A3A46" })
    n = entries.Count()
    size = 220
    gap = 90
    columns = n
    twoRows = false
    if n * size + (n - 1) * gap > 1760
        twoRows = true
        columns = Int((n + 1) / 2)
        size = 190
        gap = 90
        if columns * size + (columns - 1) * gap > 1760
            gap = 56
            size = Int((1760 - (columns - 1) * gap) / columns)
        end if
    end if
    k = size / 220
    if twoRows
        m.row.translation = [0, 380]
        m.top.findNode("instructions").translation = [40, 1025]
    else
        m.row.translation = [0, 440]
        m.top.findNode("instructions").translation = [40, 1000]
    end if

    for entryIndex = 0 to n - 1
        e = entries[entryIndex]
        rowIndex = 0
        colIndex = entryIndex
        if twoRows
            rowIndex = Int(entryIndex / columns)
            colIndex = entryIndex mod columns
        end if
        rowStart = rowIndex * 310
        rowCount = columns
        if twoRows and rowIndex = 1
            rowCount = n - columns
        end if
        rowTotal = rowCount * size + (rowCount - 1) * gap
        x = Int((1920 - rowTotal) / 2) + colIndex * (size + gap)

        g = m.row.createChild("Group")
        g.translation = [x, rowStart]
        ring = g.createChild("Poster")
        ring.uri = "pkg:/images/c/r244.png"
        ring.width = size + 24
        ring.height = size + 24
        ring.translation = [-12, -12]
        ring.visible = false
        circle = g.createChild("Poster")
        circle.uri = "pkg:/images/c/d220.png"
        circle.width = size
        circle.height = size
        circle.blendColor = "0x" + e.color + "FF"
        initial = g.createChild("Label")
        initial.width = size
        initial.height = size
        initial.horizAlign = "center"
        initial.vertAlign = "center"
        initial.font = "font:LargeBoldSystemFont"
        initial.font.size = Int(96 * k)
        initial.color = "0xFFFFFFFF"
        if e.id = "__add"
            initial.text = "+"
        else
            initial.text = UCase(Left(e.name, 1))
        end if
        if Str_Of(e.avatar) <> ""
            mask = g.createChild("MaskGroup")
            mask.maskUri = "pkg:/images/c/d220.png"
            Mask_Apply(mask, size, size)
            pic = mask.createChild("Poster")
            pic.width = size
            pic.height = size
            pic.loadWidth = 220
            pic.loadHeight = 220
            pic.loadDisplayMode = "scaleToZoom"
            pic.uri = Mask_Circle(e.avatar, 220)
        end if
        if e.pin = true
            badge = g.createChild("Poster")
            badge.uri = "pkg:/images/c/d64.png"
            b = Int(64 * k)
            badge.width = b
            badge.height = b
            badge.translation = [size - Int(60 * k), size - Int(60 * k)]
            badge.blendColor = "0x000000FF"
            lock = g.createChild("Poster")
            lock.uri = "pkg:/images/s/ic_lock_32.png"
            lock.width = Int(32 * k)
            lock.height = Int(32 * k)
            lock.translation = [size - Int(44 * k), size - Int(44 * k)]
            lock.blendColor = "0xFFFFFFFF"
        end if
        name = g.createChild("Label")
        ' Texto amplio y multilínea: se conserva el tamaño decorativo sin reducirlo.
        name.translation = [-Int(gap / 2), size + 20]
        name.width = size + gap
        name.height = 120
        name.horizAlign = "center"
        name.vertAlign = "center"
        name.wrap = true
        nameFont = CreateObject("roSGNode", "Font")
        nameFont.uri = "pkg:/fonts/AlexiaBright.ttf"
        nameFont.size = 58
        name.font = nameFont
        name.color = "0xB4B4C0FF"
        name.text = Left(e.name, 25)
        m.items.Push({ id: e.id, ring: ring, name: name, color: e.color })
    end for

    if m.index >= m.items.Count() then m.index = 0
    if priorId <> ""
        for i = 0 to m.items.Count() - 1
            if m.items[i].id = priorId then m.index = i
        end for
    end if
    paint()
end sub

sub openAvatarDrawer()
    if m.items.Count() = 0 or m.items[m.index].id = "__add" then return
    m.drawerOpen = true
    if m.avatarChoices.getChildCount() > 0 then m.avatarChoices.removeChildrenIndex(0, m.avatarChoices.getChildCount())
    m.avatarItems = []
    current = ""
    profiles = m.top.profiles
    for each p in profiles
        if p.id = m.items[m.index].id then current = Str_Of(p.avatar)
    end for
    m.avatarIndex = 0
    for i = 0 to m.avatarPaths.Count() - 1
        if m.avatarPaths[i] = current then m.avatarIndex = i
    end for
    x = 0
    for i = 0 to m.avatarPaths.Count() - 1
        g = m.avatarChoices.createChild("Group")
        g.translation = [x, 0]
        ring = g.createChild("Poster")
        ring.uri = "pkg:/images/c/d128.png"
        ring.width = 112
        ring.height = 112
        ring.blendColor = "0xFFFFFFFF"
        ring.visible = false
        mask = g.createChild("MaskGroup")
        mask.maskUri = "pkg:/images/c/d104.png"
        Mask_Apply(mask, 104, 104)
        mask.translation = [4, 4]
        pic = mask.createChild("Poster")
        pic.uri = Mask_Circle(m.avatarPaths[i], 208)
        pic.width = 104
        pic.height = 104
        pic.loadWidth = 208
        pic.loadHeight = 208
        pic.loadDisplayMode = "scaleToZoom"
        m.avatarItems.Push({ ring: ring })
        x = x + 145
    end for
    m.drawer.visible = true
    paintAvatarChoices()
end sub

sub paintAvatarChoices()
    for i = 0 to m.avatarItems.Count() - 1
        m.avatarItems[i].ring.visible = (i = m.avatarIndex)
    end for
end sub

sub closeAvatarDrawer()
    m.drawerOpen = false
    m.drawer.visible = false
    ' Liberar los Poster/MaskGroup temporales para no acumular nodos ni memoria.
    if m.avatarChoices.getChildCount() > 0 then m.avatarChoices.removeChildrenIndex(0, m.avatarChoices.getChildCount())
    m.avatarItems = []
    m.top.setFocus(true)
end sub

sub paint()
    if m.items.Count() > 0 and m.index >= 0 and m.index < m.items.Count()
        m.top.focusedId = m.items[m.index].id
    end if
    for i = 0 to m.items.Count() - 1
        focused = i = m.index
        m.items[i].ring.visible = focused
        if focused
            m.items[i].name.color = m.nameColors[m.pulseIndex]
            m.glow.blendColor = "0x" + m.items[i].color + "FF"
        else
            m.items[i].name.color = "0x9292A0FF"
        end if
    end for
    if m.namePulse <> invalid then m.namePulse.control = "start"
end sub

sub onNamePulse()
    if m.items.Count() = 0 then return
    m.pulseIndex = (m.pulseIndex + 1) mod m.nameColors.Count()
    if m.index >= 0 and m.index < m.items.Count()
        m.items[m.index].name.color = m.nameColors[m.pulseIndex]
    end if
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if m.drawerOpen
        if key = "left"
            if m.avatarIndex > 0 then m.avatarIndex = m.avatarIndex - 1
            paintAvatarChoices()
            return true
        else if key = "right"
            if m.avatarIndex < m.avatarItems.Count() - 1 then m.avatarIndex = m.avatarIndex + 1
            paintAvatarChoices()
            return true
        else if key = "OK"
            m.top.targetId = m.items[m.index].id
            m.top.chosenAvatar = m.avatarPaths[m.avatarIndex]
            m.top.action = "avatarSelect"
            closeAvatarDrawer()
            return true
        else if key = "back" or key = "up" or key = "down"
            closeAvatarDrawer()
            return true
        end if
        return true
    end if
    if key = "left"
        if m.index > 0 then m.index = m.index - 1
        paint()
        return true
    else if key = "right"
        if m.index < m.items.Count() - 1 then m.index = m.index + 1
        paint()
        return true
    else if key = "OK"
        if m.items.Count() > 0 then m.top.selected = m.items[m.index].id
        return true
    else if key = "options"
        ' Botón asterisco (*) del control: borrar el perfil enfocado.
        if m.items.Count() > 0
            if m.items[m.index].id <> "__add"
                m.top.targetId = m.items[m.index].id
                m.top.action = "delete"
            end if
        end if
        return true
    else if key = "up"
        openAvatarDrawer()
        return true
    else if key = "down"
        if m.items.Count() > 0
            if m.items[m.index].id <> "__add"
                m.top.targetId = m.items[m.index].id
                m.top.action = "rename"
            end if
        end if
        return true
    end if
    return key = "back"
end function

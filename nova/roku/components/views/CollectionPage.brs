' Pagina "Coleccion": rango + medalla, menu de mascotas, seguir viendo
' y cuadros de series / peliculas guardadas con su panel de rejilla.
' El foco se maneja aqui dentro; lo que sale a la app va por action y cwItem.

sub init()
    m.medalGlow = m.top.findNode("medalGlow")
    m.medalImg = m.top.findNode("medalImg")
    m.rankName = m.top.findNode("rankName")
    m.stats = m.top.findNode("stats")
    m.barFill = m.top.findNode("barFill")
    m.nextLabel = m.top.findNode("nextLabel")
    m.petGrid = m.top.findNode("petGrid")
    m.tgBg = m.top.findNode("tgBg")
    m.tgName = m.top.findNode("tgName")
    m.tgSt = m.top.findNode("tgSt")
    m.mission = m.top.findNode("mission")
    m.petOverlay = m.top.findNode("petOverlay")
    m.pdSprite = m.top.findNode("pdSprite")
    m.pdCircle = m.top.findNode("pdCircle")
    m.pdLock = m.top.findNode("pdLock")
    m.pdName = m.top.findNode("pdName")
    m.pdState = m.top.findNode("pdState")
    m.pdFill = m.top.findNode("pdFill")
    m.pdGlow = m.top.findNode("pdGlow")
    m.pdCount = m.top.findNode("pdCount")
    m.pdItems = m.top.findNode("pdItems")
    m.pdHint = m.top.findNode("pdHint")
    m.petGrow = m.top.findNode("petGrow")
    m.cwTitle = m.top.findNode("cwTitle")
    m.cwEmpty = m.top.findNode("cwEmpty")
    m.cwCards = [m.top.findNode("cwCard0"), m.top.findNode("cwCard1")]
    m.cwNav = m.top.findNode("cwNav")
    m.cwCount = m.top.findNode("cwCount")
    m.medalGrid = m.top.findNode("medalGrid")
    m.medalHint = m.top.findNode("medalHint")
    m.medalOverlay = m.top.findNode("medalOverlay")
    m.mdSprite = m.top.findNode("mdSprite")
    m.mdCircle = m.top.findNode("mdCircle")
    m.mdLock = m.top.findNode("mdLock")
    m.mdName = m.top.findNode("mdName")
    m.mdState = m.top.findNode("mdState")
    m.mdFill = m.top.findNode("mdFill")
    m.mdGlow = m.top.findNode("mdGlow")
    m.mdCount = m.top.findNode("mdCount")
    m.mdItems = m.top.findNode("mdItems")
    m.mdHint = m.top.findNode("mdHint")
    m.seriesRing = m.top.findNode("seriesRing")
    m.seriesThumbs = m.top.findNode("seriesThumbs")
    m.seriesCount = m.top.findNode("seriesCount")
    m.seriesEmpty = m.top.findNode("seriesEmpty")
    m.moviesRing = m.top.findNode("moviesRing")
    m.moviesThumbs = m.top.findNode("moviesThumbs")
    m.moviesCount = m.top.findNode("moviesCount")
    m.moviesEmpty = m.top.findNode("moviesEmpty")
    m.overlay = m.top.findNode("overlay")
    m.ovTitle = m.top.findNode("ovTitle")
    m.ovCount = m.top.findNode("ovCount")
    m.ovGrid = m.top.findNode("ovGrid")

    ' textos fijos traducidos
    L_Texts(["petsTitle", "medalsTitle", "cwTitle", "cwEmpty", "seriesTitle", "seriesEmpty", "seriesHint", "moviesTitle", "moviesEmpty", "moviesHint"])
    m.top.findNode("rankCap").text = L("RANGO")

    m.zone = "pets"
    m.petIdx = 0
    m.petData = []
    m.cells = []
    m.petOpen = false
    m.petClock = CreateObject("roTimespan")
    m.petClock.Mark()
    m.cwHas = false
    m.cwItems = []
    m.cwOff = 0
    m.cwSlot = 0
    m.medalData = []
    m.medalCells = []
    m.medalIdx = 0
    m.medOpen = false
    m.medClock = CreateObject("roTimespan")
    m.medClock.Mark()
    m.movieList = []
    m.seriesList = []
    m.ovOpen = false
    m.ovKind = ""
    m.ovEntries = []
    m.ovSig = ""
    m.ovClock = CreateObject("roTimespan")
    m.ovClock.Mark()

    m.ovGrid.observeField("itemSelected", "onGridSelected")
    m.top.observeField("focusedChild", "onFocusChange")
end sub

function cs(v as dynamic) as string
    if v = invalid then return ""
    if GetInterface(v, "ifString") = invalid then return ""
    return v
end function

function ns(v as dynamic) as string
    if v = invalid then return "0"
    if GetInterface(v, "ifInt") = invalid and GetInterface(v, "ifFloat") = invalid then return "0"
    return Int(v).ToStr()
end function

' ---------- cabecera ----------
sub onInfo()
    i = m.top.info
    if type(i) <> "roAssociativeArray" then return
    color = cs(i.color)
    if color = "" then color = "0xF2C94CFF"
    m.medalGlow.blendColor = color
    ri = 0
    if i.rankIndex <> invalid then ri = Int(i.rankIndex)
    m.medalImg.uri = "pkg:/images/medals/m" + (ri + 1).ToStr() + ".png"
    m.rankName.text = cs(i.rankName)
    m.rankName.color = color
    m.barFill.color = color
    p = 0.0
    if i.progress <> invalid then p = i.progress
    if p < 0 then p = 0.0
    if p > 1 then p = 1.0
    m.barFill.width = Int(760 * p)
    m.stats.text = L("Tiempo visto:") + " " + cs(i.timeText) + "  ·  " + ns(i.movies) + " " + L("películas") + "  ·  " + ns(i.episodes) + " " + L("capítulos")
    if cs(i.nextName) <> ""
        m.nextLabel.text = L("Próximo rango:") + " " + cs(i.nextName) + "  ·  " + L("te faltan") + " " + cs(i.nextNeedText)
    else
        m.nextLabel.text = L("¡Rango máximo alcanzado!")
    end if
end sub

' ---------- menu de mascotas ----------
sub onPets()
    pets = m.top.pets
    if type(pets) <> "roArray" then pets = []
    m.petData = pets
    if m.cells.Count() <> pets.Count()
        m.petGrid.removeChildrenIndex(m.petGrid.getChildCount(), 0)
        m.cells = []
        for i = 0 to pets.Count() - 1
            g = m.petGrid.createChild("Group")
            g.translation = [(i mod 4) * 145, (i \ 4) * 152]
            ring = g.createChild("Poster")
            ring.uri = "pkg:/images/panel_ring.9.png"
            ring.width = 140
            ring.height = 148
            ring.visible = false
            circle = g.createChild("Poster")
            circle.uri = "pkg:/images/c/d104.png"
            circle.translation = [18, 4]
            circle.width = 104
            circle.height = 104
            circle.blendColor = "0x34344AFF"
            sprite = g.createChild("Poster")
            sprite.translation = [18, 4]
            sprite.width = 104
            sprite.height = 104
            sprite.uri = "pkg:/images/pets/" + cs(pets[i].id) + "/pose_normal.png"
            lock = g.createChild("Poster")
            lock.uri = "pkg:/images/s/ic_lock_44.png"
            lock.translation = [48, 34]
            lock.width = 44
            lock.height = 44
            nm = g.createChild("Label")
            nm.translation = [0, 108]
            nm.width = 140
            nm.height = 24
            nm.horizAlign = "center"
            nm.font = "font:SmallestSystemFont"
            st = g.createChild("Label")
            st.translation = [0, 130]
            st.width = 140
            st.height = 20
            st.horizAlign = "center"
            st.font = "font:SmallestSystemFont"
            m.cells.Push({ ring: ring, sprite: sprite, lock: lock, name: nm, st: st })
        end for
    end if
    total = 1 + pets.Count()
    if m.petIdx > total - 1 then m.petIdx = total - 1
    if m.petIdx < 0 then m.petIdx = 0
    if m.petOpen then fillPetDetail()
    paint()
end sub

sub paint()
    accent = m.global.accent
    if accent = invalid or accent = "" then accent = "0x107C10FF"
    inChain = m.top.isInFocusChain() and not m.ovOpen and not m.petOpen and not m.medOpen
    petsFocus = inChain and m.zone = "pets"

    ' interruptor de la mascota en pantalla
    tgFocus = petsFocus and m.petIdx = 0
    m.tgName.text = L("Mascota en pantalla")
    if m.top.petOn
        m.tgSt.text = L("ACTIVADA")
        m.tgSt.color = "0x4ADE80FF"
    else
        m.tgSt.text = L("DESACTIVADA")
        m.tgSt.color = "0xF87171FF"
    end if
    m.tgName.color = "0xEDEDF4FF"
    m.tgBg.visible = tgFocus
    if tgFocus
        m.tgBg.blendColor = accent
        m.tgName.color = "0xFFFFFFFF"
        m.tgSt.color = "0xFFFFFFFF"
    end if

    ' siluetas
    for i = 0 to m.cells.Count() - 1
        c = m.cells[i]
        pet = m.petData[i]
        focused = petsFocus and m.petIdx = i + 1
        c.ring.visible = focused
        if focused then c.ring.blendColor = accent
        if pet.unlocked = true
            c.sprite.blendColor = "0xFFFFFFFF"
            c.lock.visible = false
            c.name.color = "0xFFFFFFFF"
        else
            c.sprite.blendColor = "0x000000FF"
            c.lock.visible = true
            c.name.color = "0x8C8CA0FF"
        end if
        c.name.text = cs(pet.name)
        if pet.equipped = true
            c.st.text = L("EQUIPADA")
            c.st.color = "0x4ADE80FF"
        else
            c.st.text = ""
        end if
    end for

    if m.petIdx = 0 or m.petData.Count() = 0
        m.mission.text = L("Activa o desactiva a tu mascota en pantalla.")
    else if m.petData[m.petIdx - 1].unlocked = true
        m.mission.text = L("OK: ver y elegir esta mascota")
    else
        m.mission.text = L("OK: ver cómo desbloquearla")
    end if
    paintMedals(inChain and m.zone = "medals", accent)
    paintCw(inChain and m.zone = "cw")
    m.seriesRing.visible = inChain and m.zone = "series"
    m.moviesRing.visible = inChain and m.zone = "movies"
    if m.seriesRing.visible then m.seriesRing.blendColor = accent
    if m.moviesRing.visible then m.moviesRing.blendColor = accent
end sub

' ---------- panel de medallas ----------
sub onMedals()
    list = m.top.medals
    if type(list) <> "roArray" then list = []
    m.medalData = list
    if m.medalCells.Count() <> list.Count()
        m.medalGrid.removeChildrenIndex(m.medalGrid.getChildCount(), 0)
        m.medalCells = []
        for i = 0 to list.Count() - 1
            g = m.medalGrid.createChild("Group")
            g.translation = [(i mod 4) * 128, (i \ 4) * 170]
            ring = g.createChild("Poster")
            ring.uri = "pkg:/images/panel_ring.9.png"
            ring.width = 128
            ring.height = 162
            ring.visible = false
            back = g.createChild("Poster")
            back.uri = "pkg:/images/c/d104.png"
            back.translation = [8, 2]
            back.width = 112
            back.height = 112
            back.blendColor = "0x34344AFF"
            sprite = g.createChild("Poster")
            sprite.translation = [12, 6]
            sprite.width = 104
            sprite.height = 104
            sprite.uri = "pkg:/images/medals/m" + (i + 1).ToStr() + ".png"
            lock = g.createChild("Poster")
            lock.uri = "pkg:/images/s/ic_lock_44.png"
            lock.translation = [42, 36]
            lock.width = 44
            lock.height = 44
            nm = g.createChild("Label")
            nm.translation = [4, 114]
            nm.width = 120
            nm.height = 46
            nm.wrap = true
            nm.maxLines = 2
            nm.horizAlign = "center"
            nm.font = "font:SmallestSystemFont"
            m.medalCells.Push({ ring: ring, back: back, sprite: sprite, lock: lock, name: nm })
        end for
    end if
    if m.medalIdx > list.Count() - 1 then m.medalIdx = list.Count() - 1
    if m.medalIdx < 0 then m.medalIdx = 0
    if m.medOpen then fillMedalDetail()
    paint()
end sub

sub paintMedals(focus as boolean, accent as string)
    for i = 0 to m.medalCells.Count() - 1
        c = m.medalCells[i]
        md = m.medalData[i]
        focused = focus and m.medalIdx = i
        c.ring.visible = focused
        if focused then c.ring.blendColor = accent
        if md.unlocked = true
            c.sprite.blendColor = "0xFFFFFFFF"
            c.back.visible = false
            c.lock.visible = false
            c.name.color = "0xFFFFFFFF"
        else
            ' silueta oscura, igual que las mascotas bloqueadas
            c.sprite.blendColor = "0x08080CFF"
            c.back.visible = true
            c.lock.visible = true
            c.name.color = "0x8C8CA0FF"
        end if
        c.name.text = cs(md.name)
    end for
    if m.medalData.Count() = 0
        m.medalHint.text = ""
    else if m.medalData[m.medalIdx].unlocked = true
        m.medalHint.text = L("OK: ver esta medalla y su rango")
    else
        m.medalHint.text = L("OK: ver cómo desbloquearla")
    end if
end sub

' ---------- detalle de una medalla ----------
sub openMedalDetail()
    if m.medalIdx < 0 or m.medalIdx >= m.medalData.Count() then return
    m.medOpen = true
    m.medalOverlay.visible = true
    fillMedalDetail()
    m.medClock.Mark()
    paint()
end sub

sub closeMedalDetail()
    m.medOpen = false
    m.medalOverlay.visible = false
    m.top.setFocus(true)
    paint()
end sub

sub fillMedalDetail()
    if m.medalIdx < 0 or m.medalIdx >= m.medalData.Count() then return
    md = m.medalData[m.medalIdx]
    unlocked = md.unlocked = true
    color = cs(md.color)
    if color = "" then color = "0xF2C94CFF"
    m.mdSprite.uri = "pkg:/images/medals/m" + (m.medalIdx + 1).ToStr() + ".png"
    if unlocked
        m.mdSprite.blendColor = "0xFFFFFFFF"
    else
        m.mdSprite.blendColor = "0x08080CFF"
    end if
    m.mdCircle.visible = not unlocked
    m.mdLock.visible = not unlocked
    m.mdName.text = cs(md.name)
    head = L("MEDALLA") + " " + (m.medalIdx + 1).ToStr() + " / " + ns(md.total) + "  ·  "
    if md.current = true
        m.mdState.text = head + L("RANGO ACTUAL")
        m.mdState.color = "0x4ADE80FF"
    else if unlocked
        m.mdState.text = head + L("DESBLOQUEADA")
        m.mdState.color = "0xF2C94CFF"
    else
        m.mdState.text = head + L("BLOQUEADA")
        m.mdState.color = "0xA9A9C4FF"
    end if
    p = 0.0
    if md.progress <> invalid then p = md.progress
    if p < 0 then p = 0.0
    if p > 1 then p = 1.0
    w = Int(800 * p)
    m.mdFill.width = w
    m.mdGlow.width = w
    m.mdFill.color = color
    m.mdGlow.color = color
    m.mdCount.text = cs(md.countText)
    m.mdItems.removeChildrenIndex(m.mdItems.getChildCount(), 0)
    items = md.items
    if type(items) = "roArray"
        for i = 0 to items.Count() - 1
            it = items[i]
            done = it.done = true
            g = m.mdItems.createChild("Group")
            g.translation = [0, i * 52]
            dot = g.createChild("Poster")
            dot.uri = "pkg:/images/c/d20.png"
            dot.translation = [0, 16]
            dot.width = 20
            dot.height = 20
            lb = g.createChild("Label")
            lb.translation = [36, 0]
            lb.width = 560
            lb.height = 52
            lb.vertAlign = "center"
            lb.font = "font:SmallSystemFont"
            lb.text = cs(it.label)
            ct = g.createChild("Label")
            ct.translation = [600, 0]
            ct.width = 200
            ct.height = 52
            ct.vertAlign = "center"
            ct.horizAlign = "right"
            ct.font = "font:SmallBoldSystemFont"
            if md.need > 0 then ct.text = ns(it.have) + " / " + ns(it.need) + cs(it.unit)
            if done
                dot.blendColor = "0x4ADE80FF"
                lb.color = "0xFFFFFFFF"
                ct.color = "0x4ADE80FF"
            else
                dot.blendColor = "0x4A4A5CFF"
                lb.color = "0xB9B9CCFF"
                ct.color = "0xB9B9CCFF"
            end if
        end for
    end if
    if unlocked
        m.mdHint.text = L("Atrás para volver")
    else
        m.mdHint.text = L("Las horas cuentan mientras reproduces películas y series (sin pausas ni TV en vivo).") + Chr(10) + L("Atrás para volver")
    end if
end sub

function keyMedalDetail(key as string) as boolean
    if key = "back" then closeMedalDetail()
    return true
end function

function keyMedals(key as string) as boolean
    n = m.medalData.Count()
    idx = m.medalIdx
    col = idx mod 4
    row = idx \ 4
    if key = "left"
        if col > 0
            m.medalIdx = idx - 1
        else
            m.zone = "pets"
            if row = 0 then m.petIdx = 4 else m.petIdx = m.petData.Count()
            if m.petIdx > m.petData.Count() then m.petIdx = m.petData.Count()
        end if
    else if key = "right"
        if col < 3 and idx < n - 1
            m.medalIdx = idx + 1
        else if m.cwHas
            m.zone = "cw"
            m.cwSlot = 0
        end if
    else if key = "up"
        if row > 0 then m.medalIdx = idx - 4
    else if key = "down"
        if row = 0
            t = idx + 4
            if t > n - 1 then t = n - 1
            m.medalIdx = t
        else
            m.zone = "series"
        end if
    else if key = "OK"
        openMedalDetail()
        return true
    else
        return false
    end if
    paint()
    return true
end function

' ---------- detalle de una mascota ----------
sub openPetDetail()
    if m.petIdx < 1 or m.petIdx - 1 >= m.petData.Count() then return
    m.petOpen = true
    m.petOverlay.visible = true
    fillPetDetail()
    m.petGrow.control = "stop"
    m.petGrow.control = "start"
    m.petClock.Mark()
    paint()
end sub

sub closePetDetail()
    m.petOpen = false
    m.petOverlay.visible = false
    m.petGrow.control = "stop"
    m.top.setFocus(true)
    paint()
end sub

sub fillPetDetail()
    if m.petIdx < 1 or m.petIdx - 1 >= m.petData.Count() then return
    pet = m.petData[m.petIdx - 1]
    accent = m.global.accent
    if accent = invalid or accent = "" then accent = "0xF2C94CFF"
    m.pdSprite.uri = "pkg:/images/pets/" + cs(pet.id) + "/pose_normal.png"
    unlocked = pet.unlocked = true
    if unlocked
        m.pdSprite.blendColor = "0xFFFFFFFF"
    else
        m.pdSprite.blendColor = "0x000000FF"
    end if
    m.pdLock.visible = not unlocked
    m.pdName.text = cs(pet.name)
    if pet.equipped = true
        m.pdState.text = L("EQUIPADA")
        m.pdState.color = "0x4ADE80FF"
    else if unlocked
        m.pdState.text = L("DESBLOQUEADA")
        m.pdState.color = "0xF2C94CFF"
    else
        m.pdState.text = L("BLOQUEADA")
        m.pdState.color = "0xA9A9C4FF"
    end if
    p = 0.0
    if pet.progress <> invalid then p = pet.progress
    if p < 0 then p = 0.0
    if p > 1 then p = 1.0
    w = Int(800 * p)
    m.pdFill.width = w
    m.pdGlow.width = w
    m.pdFill.color = accent
    m.pdGlow.color = accent
    m.pdCount.text = ns(pet.got) + " / " + ns(pet.total) + "   ·   " + Int(p * 100).ToStr() + " %"
    m.pdItems.removeChildrenIndex(m.pdItems.getChildCount(), 0)
    items = pet.items
    if type(items) = "roArray"
        for i = 0 to items.Count() - 1
            it = items[i]
            done = it.done = true
            g = m.pdItems.createChild("Group")
            g.translation = [0, i * 52]
            dot = g.createChild("Poster")
            dot.uri = "pkg:/images/c/d20.png"
            dot.translation = [0, 16]
            dot.width = 20
            dot.height = 20
            lb = g.createChild("Label")
            lb.translation = [36, 0]
            lb.width = 560
            lb.height = 52
            lb.vertAlign = "center"
            lb.font = "font:SmallSystemFont"
            lb.text = cs(it.label)
            ct = g.createChild("Label")
            ct.translation = [600, 0]
            ct.width = 200
            ct.height = 52
            ct.vertAlign = "center"
            ct.horizAlign = "right"
            ct.font = "font:SmallBoldSystemFont"
            ct.text = ns(it.have) + " / " + ns(it.need)
            if done
                dot.blendColor = "0x4ADE80FF"
                lb.color = "0xFFFFFFFF"
                ct.color = "0x4ADE80FF"
            else
                dot.blendColor = "0x4A4A5CFF"
                lb.color = "0xB9B9CCFF"
                ct.color = "0xB9B9CCFF"
            end if
        end for
    end if
    if pet.equipped = true
        m.pdHint.text = L("Atrás para volver")
    else if unlocked
        m.pdHint.text = L("OK para elegirla  ·  Atrás para volver")
    else
        m.pdHint.text = L("Las películas cuentan solo si las eliges desde el Modo Escena y las ves casi completas.") + Chr(10) + L("Atrás para volver")
    end if
end sub

function keyPetDetail(key as string) as boolean
    if key = "back"
        closePetDetail()
    else if key = "OK"
        if m.petClock.TotalMilliseconds() < 350 then return true
        if m.petIdx >= 1 and m.petIdx - 1 < m.petData.Count()
            pet = m.petData[m.petIdx - 1]
            if pet.unlocked = true and pet.equipped <> true then m.top.action = { type: "pet", id: cs(pet.id) }
        end if
    end if
    return true
end function

' ---------- seguir viendo: 2 ventanas verticales + carrusel ----------
sub onCw()
    root = m.top.cw
    m.cwItems = []
    if root <> invalid and root.getChildCount() > 0
        row = root.getChild(0)
        for i = 0 to row.getChildCount() - 1
            m.cwItems.Push(row.getChild(i))
        end for
    end if
    n = m.cwItems.Count()
    if n = 0
        m.cwHas = false
        m.cwOff = 0
        m.cwSlot = 0
        m.cwEmpty.visible = true
        m.cwNav.visible = false
        for each c in m.cwCards
            c.visible = false
        end for
        if m.zone = "cw" then m.zone = "pets"
        paint()
        return
    end if
    m.cwHas = true
    m.cwEmpty.visible = false
    if m.cwOff >= n then m.cwOff = 0
    if m.cwSlot > 1 or m.cwSlot >= n then m.cwSlot = 0
    cwShow()
    paint()
end sub

' Pinta las 2 ventanas con los titulos que tocan segun el desplazamiento.
sub cwShow()
    n = m.cwItems.Count()
    if n = 0 then return
    for s = 0 to 1
        card = m.cwCards[s]
        if s < n
            card.visible = true
            card.itemContent = m.cwItems[(m.cwOff + s) mod n]
        else
            card.visible = false
        end if
    end for
    m.cwNav.visible = n > 2
    cur = ((m.cwOff + m.cwSlot) mod n) + 1
    m.cwCount.text = cur.ToStr() + " / " + n.ToStr()
end sub

sub paintCw(focus as boolean)
    for s = 0 to 1
        on = focus and s = m.cwSlot
        card = m.cwCards[s]
        if card.itemHasFocus <> on then card.itemHasFocus = on
        if card.rowHasFocus <> on then card.rowHasFocus = on
        if card.rowListHasFocus <> on then card.rowListHasFocus = on
    end for
end sub

function cwFocusedItem() as dynamic
    n = m.cwItems.Count()
    if n = 0 then return invalid
    return m.cwItems[(m.cwOff + m.cwSlot) mod n]
end function

' ---------- cuadros de guardados ----------
sub onMovies()
    list = m.top.movies
    if type(list) <> "roArray" then list = []
    m.movieList = list
    buildBox(m.moviesThumbs, list, m.moviesCount, m.moviesEmpty)
    syncOverlay("movies")
end sub

sub onSeries()
    list = m.top.series
    if type(list) <> "roArray" then list = []
    m.seriesList = list
    buildBox(m.seriesThumbs, list, m.seriesCount, m.seriesEmpty)
    syncOverlay("series")
end sub

sub buildBox(holder as object, list as object, countLabel as object, emptyLabel as object)
    holder.removeChildrenIndex(holder.getChildCount(), 0)
    n = list.Count()
    countLabel.text = n.ToStr()
    emptyLabel.visible = n = 0
    shown = n
    if shown > 8 then shown = 7
    for i = 0 to shown - 1
        p = holder.createChild("Poster")
        p.translation = [i * 92, 0]
        p.width = 80
        p.height = 120
        p.loadWidth = 80
        p.loadHeight = 120
        p.loadDisplayMode = "scaleToZoom"
        p.uri = cs(list[i].poster)
    end for
    if n > 8
        more = holder.createChild("Label")
        more.translation = [7 * 92, 0]
        more.width = 100
        more.height = 120
        more.horizAlign = "center"
        more.vertAlign = "center"
        more.font = "font:MediumBoldSystemFont"
        more.color = "0xA9A9C4FF"
        more.text = "+" + (n - 7).ToStr()
    end if
end sub

' ---------- panel grande ----------
function entriesSig(list as object) as string
    sig = ""
    for each e in list
        sig = sig + cs(e.id) + "|"
    end for
    return sig
end function

function overlayRoot(list as object) as object
    root = CreateObject("roSGNode", "ContentNode")
    for each e in list
        c = root.createChild("ContentNode")
        c.title = cs(e.name)
        c.HDPosterUrl = cs(e.poster)
    end for
    return root
end function

function overlayCount(list as object) as string
    count = ns(list.Count()) + " " + L("títulos")
    if list.Count() > 6 then count = count + "  ·  " + L("baja para ver más")
    return count
end function

sub openOverlay(kind as string)
    list = m.movieList
    title = L("Películas guardadas")
    if kind = "series"
        list = m.seriesList
        title = L("Series guardadas")
    end if
    if list.Count() = 0 then return
    m.ovEntries = list
    m.ovSig = entriesSig(list)
    m.ovKind = kind
    m.ovTitle.text = title
    m.ovCount.text = overlayCount(list)
    m.ovGrid.content = overlayRoot(list)
    m.ovGrid.jumpToItem = 0
    m.ovOpen = true
    m.overlay.visible = true
    ' ignora el OK que abrio el panel (evita que se abra una ficha sola)
    m.ovClock.Mark()
    m.ovGrid.setFocus(true)
    paint()
end sub

' Si la lista guardada cambia mientras el panel esta abierto (por ejemplo al
' volver de una ficha donde quitaste o agregaste algo), se actualiza el panel.
sub syncOverlay(kind as string)
    if not m.ovOpen or m.ovKind <> kind then return
    list = m.movieList
    if kind = "series" then list = m.seriesList
    if list.Count() = 0
        closeOverlay()
        return
    end if
    sig = entriesSig(list)
    if sig = m.ovSig then return
    idx = m.ovGrid.itemFocused
    if idx = invalid then idx = 0
    if idx < 0 then idx = 0
    if idx > list.Count() - 1 then idx = list.Count() - 1
    m.ovEntries = list
    m.ovSig = sig
    m.ovCount.text = overlayCount(list)
    m.ovGrid.content = overlayRoot(list)
    m.ovGrid.jumpToItem = idx
    m.ovClock.Mark()
end sub

sub closeOverlay()
    m.ovOpen = false
    m.overlay.visible = false
    hadFocus = m.top.isInFocusChain()
    ' vaciar la rejilla para que, aunque conserve el foco, no pueda abrir nada
    m.ovGrid.content = invalid
    m.ovEntries = []
    m.ovSig = ""
    m.zone = m.ovKind
    if m.zone <> "series" and m.zone <> "movies" then m.zone = "pets"
    ' solo tomar el foco si estaba dentro de esta pagina (no robarselo a la ficha)
    if hadFocus
        m.ovGrid.setFocus(false)
        m.top.setFocus(true)
    end if
    paint()
end sub

sub onGridSelected()
    if not m.ovOpen then return
    if m.ovClock.TotalMilliseconds() < 400 then return
    idx = m.ovGrid.itemSelected
    if idx < 0 or idx >= m.ovEntries.Count() then return
    m.top.action = { type: "open", entry: m.ovEntries[idx] }
end sub

' ---------- foco y teclas ----------
sub onReset()
    m.zone = "pets"
    m.petIdx = 0
    if m.ovOpen then closeOverlay()
    if m.petOpen then closePetDetail()
    if m.medOpen then closeMedalDetail()
    m.cwOff = 0
    m.cwSlot = 0
    cwShow()
    paint()
end sub

sub onRefocus()
    if not m.top.visible then return
    routeFocus()
    paint()
end sub

sub onFocusChange()
    if m.top.hasFocus() then routeFocus()
    paint()
end sub

sub routeFocus()
    if m.ovOpen
        m.ovGrid.setFocus(true)
    else if m.petOpen
        m.top.setFocus(true)
    else if m.medOpen
        m.top.setFocus(true)
    else if m.zone = "cw" and not m.cwHas
        m.zone = "pets"
    end if
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if m.ovOpen
        if key = "back" then closeOverlay()
        return true
    end if
    if m.petOpen then return keyPetDetail(key)
    if m.medOpen then return keyMedalDetail(key)
    if m.zone = "pets" then return keyPets(key)
    if m.zone = "medals" then return keyMedals(key)
    if m.zone = "cw" then return keyCw(key)
    if m.zone = "series" then return keyBox(key, "series")
    if m.zone = "movies" then return keyBox(key, "movies")
    return false
end function

function keyPets(key as string) as boolean
    n = m.petData.Count()
    idx = m.petIdx
    if idx = 0
        ' interruptor
        if key = "down"
            if n > 0 then m.petIdx = 1
        else if key = "right"
            m.zone = "medals"
            m.medalIdx = 0
        else if key = "OK"
            m.top.action = { type: "petToggle" }
        else if key <> "up" and key <> "left"
            return false
        end if
        paint()
        return true
    end if
    g = idx - 1
    col = g mod 4
    row = g \ 4
    if key = "left"
        if col > 0 then m.petIdx = idx - 1
    else if key = "right"
        if col < 3 and g < n - 1
            m.petIdx = idx + 1
        else
            m.zone = "medals"
            m.medalIdx = row * 4
        end if
    else if key = "up"
        if row = 0 then m.petIdx = 0 else m.petIdx = idx - 4
    else if key = "down"
        if row = 0
            t = g + 4
            if t > n - 1 then t = n - 1
            m.petIdx = t + 1
        else
            m.zone = "movies"
        end if
    else if key = "OK"
        openPetDetail()
        return true
    else
        return false
    end if
    paint()
    return true
end function

function keyCw(key as string) as boolean
    n = m.cwItems.Count()
    if key = "OK"
        item = cwFocusedItem()
        if item <> invalid then m.top.cwItem = item
        return true
    else if key = "left"
        m.zone = "medals"
        m.medalIdx = 3
        paint()
        return true
    else if key = "down"
        if m.cwSlot = 0 and n > 1
            m.cwSlot = 1
            cwShow()
        else if n > 2
            ' carrusel: de la ultima vuelve a la primera
            m.cwOff = (m.cwOff + 1) mod n
            cwShow()
        else
            m.zone = "series"
        end if
        paint()
        return true
    else if key = "up"
        if m.cwSlot = 1
            m.cwSlot = 0
            cwShow()
        else if n > 2
            m.cwOff = (m.cwOff - 1 + n) mod n
            cwShow()
        end if
        paint()
        return true
    else if key = "right"
        return true
    end if
    return false
end function

function keyBox(key as string, which as string) as boolean
    if key = "OK"
        openOverlay(which)
        return true
    end if
    if which = "movies"
        ' caja izquierda
        if key = "right"
            m.zone = "series"
            paint()
            return true
        else if key = "up"
            m.zone = "pets"
            m.petIdx = m.petData.Count()
            paint()
            return true
        else if key = "left" or key = "down"
            return true
        end if
    else
        ' caja derecha
        if key = "left"
            m.zone = "movies"
            paint()
            return true
        else if key = "up"
            if m.cwHas
                m.zone = "cw"
                m.cwSlot = 1
                if m.cwItems.Count() < 2 then m.cwSlot = 0
                cwShow()
            else
                m.zone = "medals"
                m.medalIdx = m.medalData.Count() - 1
            end if
            paint()
            return true
        else if key = "right" or key = "down"
            return true
        end if
    end if
    return false
end function

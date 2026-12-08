' Pets: decide cuando y donde se ve la mascota (corre en el scope de MainScene).
' v2: visible tambien en la ficha; expresion sostenida por tema en Ambiente;
'     duerme en el ambiente de reposo; antiparpadeo al ocultar.

function Pets_On() as boolean
    return Bool_Of(St_Pref("petOn"), true)
end function

function Pets_List() as object
    return ["seta", "larry", "brujilda", "draco", "kuro", "zitlali", "boo"]
end function

function Pets_Name(id as string) as string
    names = { seta: "Seta", larry: "Larry", brujilda: "Brujilda", draco: "Draco", kuro: "Kuro", zitlali: "Zitlali", boo: "Boo" }
    if names.DoesExist(id) then return names[id]
    return "Seta"
end function

' Mascota elegida. Solo vale si esta desbloqueada (rango + misiones en Coleccion);
' si no, vuelve a Seta, que siempre esta disponible.
function Pets_Id() as string
    id = Str_Of(St_Pref("petId"))
    for each p in Pets_List()
        if p = id and Coll_PetUnlocked(p) then return id
    end for
    return "seta"
end function

' Mascotas que el usuario ya desbloqueo (para el selector de Ajustes).
function Pets_Unlocked() as object
    out = []
    for each p in Pets_List()
        if Coll_PetUnlocked(p) then out.Push(p)
    end for
    if out.Count() = 0 then out.Push("seta")
    return out
end function

sub Pets_Init()
    m.pet = m.top.findNode("pet")
    m.petTimer = m.top.findNode("petTimer")
    m.petMode = ""
    m.petTheme = ""
    m.petMiss = 0
    if m.pet = invalid or m.petTimer = invalid then return
    m.petTimer.observeField("fire", "Pets_Sync")
    m.petTimer.control = "start"
    Pets_Sync()
end sub

' Expresion que se mantiene mientras dure cada tema, animacion de entrada
' y accion que repite cada 8 s (walk = camina con esa expresion, spin = gira de bailarina)
function Pets_Theme(id as string) as object
    t = {
        terror: { pose: "scared", anim: "scare", act: "walk" },
        comedia: { pose: "happy", anim: "dance", act: "walk" },
        accion: { pose: "cheer", anim: "jump", act: "walk" },
        aventura: { pose: "wow", anim: "spin", act: "spin" },
        anime: { pose: "happy", anim: "dance", act: "walk" },
        romance: { pose: "love", anim: "", act: "walk" },
        scifi: { pose: "wow", anim: "", act: "walk" },
        fantasia: { pose: "happy", anim: "spin", act: "spin" },
        superheroes: { pose: "cheer", anim: "jump", act: "walk" }
    }
    if t.DoesExist(id) then return t[id]
    return invalid
end function

' Se llama cada 0.6 s (petTimer) y al cambiar el interruptor de Ajustes.
sub Pets_Sync()
    if m.pet = invalid then return
    want = Pets_On()
    inMood = Bool_Of(m.moodOpen, false)
    inAmbient = m.ambient.visible
    inDetails = m.details.visible

    busyNow = false
    hide = false
    if want
        if m.player.visible or m.trailerPlayer.visible then busyNow = true
        if inDetails and Bool_Of(m.details.trailerPlaying, false) then busyNow = true
        if m.settings.visible or m.sheet.visible then hide = true
        if Bool_Of(m.iptvOpen, false) or Bool_Of(m.moreOpen, false) then hide = true
        if not inMood and not inAmbient and not inDetails
            pg = Str_Of(m.page)
            if pg <> "home" and pg <> "library" and pg <> "folder" and pg <> "collection" then hide = true
        end if
    end if
    show = want and not busyNow and not hide

    ' antiparpadeo: ocultar solo si lo piden 2 lecturas seguidas
    ' (el reproductor y el interruptor apagado ocultan al instante)
    if not show and m.pet.shown and want and not busyNow
        m.petMiss = m.petMiss + 1
        if m.petMiss < 2 then return
    else
        m.petMiss = 0
    end if

    mode = "home"
    theme = ""
    if inAmbient
        mode = "ambient"
    else if inMood and not inDetails
        mode = "mood"
        theme = Str_Of(m.moodId)
    end if

    if show
        pid = Pets_Id()
        if m.pet.petId <> pid then m.pet.petId = pid
        if m.petMode <> mode
            m.petMode = mode
            Pets_Place(mode)
        end if
        key = mode + ":" + theme
        if m.petTheme <> key
            m.petTheme = key
            Pets_ApplyHold(mode, theme)
        end if
    end if
    if m.pet.shown <> show then m.pet.shown = show
end sub

sub Pets_Place(mode as string)
    if mode = "home"
        ' Inicio, Coleccion y ficha: arriba a la derecha, sobre la imagen de fondo
        m.pet.petScale = 1.0
        m.pet.walkRange = [1280, 1700]
        m.pet.zone = [1700, 40]
    else
        ' Ambiente y reposo: abajo a la derecha, grande, con espacio para caminar
        m.pet.petScale = 1.15
        m.pet.walkRange = [1250, 1650]
        m.pet.zone = [1650, 826]
    end if
end sub

sub Pets_ApplyHold(mode as string, theme as string)
    if mode = "ambient"
        m.pet.holdAct = ""
        m.pet.holdAnim = "sleep"
        m.pet.hold = "sleep"
        return
    end if
    t = Pets_Theme(theme)
    if t = invalid
        m.pet.holdAct = ""
        m.pet.holdAnim = ""
        m.pet.hold = ""
    else
        m.pet.holdAct = t.act
        m.pet.holdAnim = t.anim
        m.pet.hold = t.pose
    end if
end sub

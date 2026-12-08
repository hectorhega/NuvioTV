' PetLayer v2
' - Las 8 poses se PRECARGAN una sola vez y se alternan con visible
'   (antes se cambiaba la uri y se colaba un cuadro en blanco = parpadeo).
' - Las animaciones por cuadros se precargan al empezar y se liberan al terminar.
' - hold: expresion sostenida (ej. "scared" en terror) mientras dure el tema.
'   Con hold no hay parpadeo ni eventos al azar.

sub init()
    m.root = m.top.findNode("root")
    m.flip = m.top.findNode("flip")
    m.poses = m.top.findNode("poses")
    m.frames = m.top.findNode("frames")
    m.breath = m.top.findNode("breath")
    m.shake = m.top.findNode("shake")
    m.bounce = m.top.findNode("bounce")
    m.blinkT = m.top.findNode("blinkT")
    m.openT = m.top.findNode("openT")
    m.poseT = m.top.findNode("poseT")
    m.frameT = m.top.findNode("frameT")
    m.eventT = m.top.findNode("eventT")
    m.introT = m.top.findNode("introT")
    m.holdT = m.top.findNode("holdT")
    m.blinkT.observeField("fire", "onBlink")
    m.openT.observeField("fire", "onOpen")
    m.poseT.observeField("fire", "onPoseDone")
    m.frameT.observeField("fire", "onFrame")
    m.eventT.observeField("fire", "onEvent")
    m.introT.observeField("fire", "onIntro")
    m.holdT.observeField("fire", "onHoldT")
    m.counts = { hello: 12, walk: 12, walkscared: 12, walkhappy: 12, walkwow: 12, walklove: 12, walkcheer: 12, dance: 12, jump: 10, scare: 6, sleep: 8, spin: 16 }
    m.poseNames = ["normal", "blink", "happy", "wow", "scared", "sleep", "cheer", "love"]
    m.poseNodes = {}
    m.curNode = invalid
    m.wantPose = "normal"
    m.basePose = "normal"
    m.anim = ""
    m.idx = 0
    m.count = 0
    m.loopIt = false
    m.loopLeft = 0
    m.dir = 1
    m.ready = false
    m.waitTicks = 0
    m.posed = false
    m.greeted = false
    m.top.visible = false
end sub

function poseUri(name as string) as string
    return "pkg:/images/pets/" + m.top.petId + "/pose_" + name + ".png"
end function

function frameUri(name as string, i as integer) as string
    n = i.ToStr()
    if i < 10 then n = "0" + n
    return "pkg:/images/pets/" + m.top.petId + "/" + name + "_" + n + ".png"
end function

' ---------- poses ----------
sub loadPoses()
    clearPoses()
    for each name in m.poseNames
        p = CreateObject("roSGNode", "Poster")
        p.width = 192
        p.height = 192
        p.loadDisplayMode = "scaleToFit"
        p.visible = false
        p.observeField("loadStatus", "onPoseLoad")
        p.uri = poseUri(name)
        m.poses.appendChild(p)
        m.poseNodes[name] = p
    end for
end sub

sub clearPoses()
    n = m.poses.getChildCount()
    if n > 0 then m.poses.removeChildrenIndex(n, 0)
    m.poseNodes = {}
    m.curNode = invalid
end sub

sub onPoseLoad()
    applyPose()
end sub

sub setPose(name as string)
    m.wantPose = name
    applyPose()
end sub

sub applyPose()
    if not m.poseNodes.DoesExist(m.wantPose) then return
    n = m.poseNodes[m.wantPose]
    if n.loadStatus <> "ready" then return
    if m.curNode <> invalid
        if not m.curNode.isSameNode(n) then m.curNode.visible = false
    end if
    n.visible = true
    m.curNode = n
end sub

' ---------- cambio de mascota ----------
sub onPetId()
    if not m.top.shown then return
    m.frameT.control = "stop"
    clearFrames()
    m.anim = ""
    m.posed = false
    m.poses.visible = true
    loadPoses()
    applyHold()
end sub

' ---------- mostrar / ocultar ----------
sub onShown()
    if m.top.shown
        m.top.visible = true
        m.poses.visible = true
        loadPoses()
        m.breath.control = "start"
        m.blinkT.control = "start"
        m.eventT.control = "start"
        applyHold()
        if m.top.hold = "" and not m.greeted
            m.greeted = true
            m.introT.control = "start"
        end if
    else
        stopAll()
        m.top.visible = false
    end if
end sub

sub stopAll()
    m.breath.control = "stop"
    m.shake.control = "stop"
    m.bounce.control = "stop"
    m.blinkT.control = "stop"
    m.openT.control = "stop"
    m.poseT.control = "stop"
    m.frameT.control = "stop"
    m.eventT.control = "stop"
    m.introT.control = "stop"
    m.holdT.control = "stop"
    clearFrames()
    clearPoses()
    m.anim = ""
    m.posed = false
    m.flip.translation = [0, 0]
    m.flip.scale = [1, 1]
    m.dir = 1
end sub

sub clearFrames()
    n = m.frames.getChildCount()
    if n > 0 then m.frames.removeChildrenIndex(n, 0)
end sub

sub onZone()
    p = m.top.zone
    m.root.translation = [p[0], p[1]]
end sub

sub onScale()
    s = m.top.petScale
    m.root.scale = [s, s]
end sub

' ---------- expresion sostenida ----------
sub onHold()
    if m.top.shown then applyHold()
end sub

sub applyHold()
    h = m.top.hold
    m.shake.control = "stop"
    m.bounce.control = "stop"
    m.flip.translation = [0, 0]
    m.poseT.control = "stop"
    m.posed = false
    if m.anim <> "" then endAnim()
    m.holdT.control = "stop"
    if h = ""
        m.basePose = "normal"
        setPose("normal")
        return
    end if
    m.basePose = h
    m.holdT.control = "start"
    ea = m.top.holdAnim
    if ea <> "" and m.counts.DoesExist(ea)
        startAnim(ea)
    else
        setPose(h)
        startHoldMotion()
    end if
end sub

sub startHoldMotion()
    if m.top.hold = "scared"
        m.shake.control = "start"
    else if m.top.hold = "cheer" or m.top.hold = "happy"
        m.bounce.control = "start"
    end if
end sub

' ---------- eventos y parpadeo ----------
sub onIntro()
    if m.top.shown and m.anim = "" and m.top.hold = "" then startAnim("hello")
end sub

sub onBlink()
    if m.anim <> "" or m.posed or m.top.hold <> "" then return
    setPose("blink")
    m.openT.control = "start"
end sub

sub onOpen()
    if m.anim = "" and not m.posed and m.top.hold = "" then setPose("normal")
end sub

sub onPlay()
    v = m.top.play
    if v = "" or not m.top.shown then return
    if Left(v, 5) = "anim:"
        startAnim(Mid(v, 6))
    else if Left(v, 5) = "pose:"
        showPoseFor(Mid(v, 6), 4)
    else if v = "stop"
        endAnim()
    end if
end sub

sub showPoseFor(name as string, secs as float)
    if m.anim <> "" then endAnim()
    m.posed = true
    setPose(name)
    m.poseT.duration = secs
    m.poseT.control = "stop"
    m.poseT.control = "start"
end sub

sub onPoseDone()
    m.posed = false
    if m.anim = "" then setPose(m.basePose)
end sub

sub onEvent()
    if not m.top.shown or m.anim <> "" or m.posed or m.top.hold <> "" then return
    r = m.top.walkRange
    canWalk = (r[1] - r[0]) >= 50
    pick = Rnd(4)
    if pick = 1
        startAnim("dance")
    else if pick = 2
        startAnim("jump")
    else if pick = 3
        startAnim("hello")
    else
        if canWalk then startAnim("walk") else startAnim("hello")
    end if
end sub

' ---------- accion periodica durante una expresion sostenida (cada 8 s) ----------
sub onHoldT()
    if not m.top.shown or m.top.hold = "" or m.anim <> "" or m.posed then return
    act = m.top.holdAct
    if act = "spin"
        startAnim("spin")
    else if act = "walk"
        r = m.top.walkRange
        if (r[1] - r[0]) < 50 then return
        nm = walkName(m.top.hold)
        if nm <> "" then startAnim(nm)
    end if
end sub

function walkName(h as string) as string
    if h = "scared" then return "walkscared"
    if h = "happy" then return "walkhappy"
    if h = "wow" then return "walkwow"
    if h = "love" then return "walklove"
    if h = "cheer" then return "walkcheer"
    return ""
end function

' ---------- animaciones por cuadros ----------
sub startAnim(name as string)
    if not m.counts.DoesExist(name) then return
    if m.anim <> "" then endAnim()
    m.poseT.control = "stop"
    m.shake.control = "stop"
    m.bounce.control = "stop"
    m.flip.translation = [0, 0]
    m.posed = false
    m.anim = name
    m.count = m.counts[name]
    m.idx = 0
    m.ready = false
    m.waitTicks = 0
    isWalk = (Left(name, 4) = "walk")
    m.loopIt = (isWalk or name = "sleep" or name = "spin")
    m.loopLeft = 0
    if isWalk
        m.loopLeft = 36
        r = m.top.walkRange
        t = m.root.translation
        if t[0] >= (r[0] + r[1]) / 2
            m.dir = -1
            m.flip.scale = [-1, 1]
        else
            m.dir = 1
            m.flip.scale = [1, 1]
        end if
    else if name = "sleep"
        m.loopLeft = 24
    else if name = "spin"
        m.loopLeft = 32
    end if
    clearFrames()
    for i = 0 to m.count - 1
        p = CreateObject("roSGNode", "Poster")
        p.width = 192
        p.height = 192
        p.loadDisplayMode = "scaleToFit"
        p.uri = frameUri(name, i)
        p.visible = false
        m.frames.appendChild(p)
    end for
    m.frameT.control = "start"
end sub

sub onFrame()
    if m.anim = "" then return
    if not m.ready
        f0 = m.frames.getChild(0)
        fl = m.frames.getChild(m.count - 1)
        m.waitTicks = m.waitTicks + 1
        if f0 = invalid or fl = invalid
            endAnim()
            return
        end if
        if frameDone(f0) and frameDone(fl)
            m.ready = true
            f0.visible = true
            m.poses.visible = false
        else if m.waitTicks > 30
            endAnim()
        end if
        return
    end if
    cur = m.frames.getChild(m.idx)
    if cur <> invalid then cur.visible = false
    m.idx = m.idx + 1
    if Left(m.anim, 4) = "walk" then petStep()
    if m.idx >= m.count
        if m.loopIt
            m.loopLeft = m.loopLeft - m.count
            if m.loopLeft <= 0
                endAnim()
                return
            end if
            m.idx = 0
        else
            endAnim()
            return
        end if
    end if
    nxt = m.frames.getChild(m.idx)
    if nxt <> invalid then nxt.visible = true
end sub

function frameDone(p as object) as boolean
    s = p.loadStatus
    return s = "ready" or s = "failed"
end function

sub petStep()
    t = m.root.translation
    r = m.top.walkRange
    x = t[0] + 5 * m.dir
    if x > r[1]
        x = r[1]
        m.dir = -1
        m.flip.scale = [-1, 1]
    else if x < r[0]
        x = r[0]
        m.dir = 1
        m.flip.scale = [1, 1]
    end if
    m.root.translation = [x, t[1]]
end sub

sub endAnim()
    m.frameT.control = "stop"
    clearFrames()
    m.anim = ""
    m.ready = false
    m.flip.scale = [1, 1]
    m.dir = 1
    m.poses.visible = true
    if m.top.shown
        setPose(m.basePose)
        startHoldMotion()
    end if
end sub

display.setStatusBar(display.HiddenStatusBar)

--------------------------------------------------
-- VARIABLES BASE
--------------------------------------------------

local CX, CY = display.contentCenterX, display.contentCenterY
local W, H   = display.contentWidth, display.contentHeight
math.randomseed(os.time())

--------------------------------------------------
-- FONDO
--------------------------------------------------

local fondo = display.newImageRect("bosque.jpg", W, H)
fondo.x, fondo.y = CX, CY

--------------------------------------------------
-- AUDIO
--------------------------------------------------

local biteSound  = audio.loadSound("Bite.mp3")
local comboSound = audio.loadSound("sonido.mp3")

local minSide = math.min(W, H)
local SAFE_MARGIN = math.floor(minSide * 0.06)

local birdSize  = math.floor(minSide * 0.22)
local appleSize = math.floor(minSide * 0.16)

local HIT_PAD = math.floor(minSide * 0.02)

--------------------------------------------------
-- VARIABLES JUEGO
--------------------------------------------------

local score = 0
local bestScore = 0
local combo = 0
local lives = 3
local timeLeft = 60
local gameOver = false

--------------------------------------------------
-- TEXTOS
--------------------------------------------------

local scoreTxt = display.newText("Manzanas: 0", SAFE_MARGIN, SAFE_MARGIN, native.systemFontBold, 22)
scoreTxt.anchorX, scoreTxt.anchorY = 0,0

local bestTxt = display.newText("Record: 0", W - SAFE_MARGIN, SAFE_MARGIN, native.systemFontBold, 22)
bestTxt.anchorX, bestTxt.anchorY = 1,0

local timerTxt = display.newText("Tiempo: 60", CX, SAFE_MARGIN, native.systemFontBold, 22)
timerTxt.anchorY = 0

local livesTxt = display.newText("Vidas: 3", CX, SAFE_MARGIN + 30, native.systemFontBold, 20)
livesTxt.anchorY = 0

local gameOverTxt = display.newText("GAME OVER", CX, CY, native.systemFontBold, 42)
gameOverTxt:setFillColor(1,0,0)
gameOverTxt.isVisible = false

local resetBtn = display.newText("Reiniciar", CX, CY + 60, native.systemFontBold, 28)
resetBtn:setFillColor(1,1,0)
resetBtn.isVisible = false

--------------------------------------------------
-- FUNCIONES UI
--------------------------------------------------

local function updateScore()
    scoreTxt.text = "Manzanas: " .. score
    if score > bestScore then
        bestScore = score
        bestTxt.text = "Record: " .. bestScore
    end
end

local function updateLives()
    livesTxt.text = "Vidas: " .. lives
end

local function loseGame()
    gameOver = true
    gameOverTxt.isVisible = true
    resetBtn.isVisible = true
end

--------------------------------------------------
-- UTILIDADES
--------------------------------------------------

local function clamp(v, mn, mx)
    if v < mn then return mn end
    if v > mx then return mx end
    return v
end

--------------------------------------------------
-- PAJARO
--------------------------------------------------

local birdGroup = display.newGroup()
birdGroup.x, birdGroup.y = CX, CY

local birdA = display.newImageRect(birdGroup, "parrot-a.png", birdSize, birdSize)
local birdB = display.newImageRect(birdGroup, "parrot-b.png", birdSize, birdSize)
birdB.alpha = 0

local flap = false
timer.performWithDelay(160, function()
    flap = not flap
    birdA.alpha = flap and 1 or 0
    birdB.alpha = flap and 0 or 1
end, 0)

--------------------------------------------------
-- MANZANA
--------------------------------------------------

local currentAppleSize = appleSize
local apple = display.newImageRect("apple.png", currentAppleSize, currentAppleSize)

local appleBusy = false
local appleTimer

local function randomApplePosition()
    apple.x = math.random(SAFE_MARGIN, W - SAFE_MARGIN)
    apple.y = math.random(SAFE_MARGIN * 3, H - SAFE_MARGIN * 2)
end

local function spawnApple()
    if gameOver then return end

    if appleTimer then timer.cancel(appleTimer) end

    apple.fill = { type="image", filename="apple.png" }
    apple.isVisible = true
    randomApplePosition()

    appleTimer = timer.performWithDelay(3000, function()
        if gameOver then return end

        if not appleBusy then
            lives = lives - 1
            updateLives()

            apple.isVisible = false

            if lives <= 0 then
                loseGame()
            else
                spawnApple()
            end
        end
    end)
end

spawnApple()

--------------------------------------------------
-- COLISION
--------------------------------------------------

local function hit(a, b)
    local A, B = a.contentBounds, b.contentBounds
    return not (
        (A.xMax + HIT_PAD) < (B.xMin - HIT_PAD) or
        (A.xMin - HIT_PAD) > (B.xMax + HIT_PAD) or
        (A.yMax + HIT_PAD) < (B.yMin - HIT_PAD) or
        (A.yMin - HIT_PAD) > (B.yMax + HIT_PAD)
    )
end

--------------------------------------------------
-- EFECTO
--------------------------------------------------

local function pop(obj)
    obj.xScale, obj.yScale = 1,1
    transition.to(obj,{time=90,xScale=1.12,yScale=1.12})
    transition.to(obj,{time=120,delay=90,xScale=1,yScale=1})
end

--------------------------------------------------
-- MORDER
--------------------------------------------------

local function biteApple()
    if appleBusy or gameOver or not apple.isVisible then return end

    appleBusy = true
    if appleTimer then timer.cancel(appleTimer) end

    score = score + 1
    combo = combo + 1

    if combo == 3 then
        audio.play(comboSound)
        combo = 0
    else
        audio.play(biteSound)
    end

    updateScore()

    if score % 5 == 0 then
        currentAppleSize = math.max(25, currentAppleSize - 5)
        apple.width = currentAppleSize
        apple.height = currentAppleSize
    end

    apple.fill = { type="image", filename="apple2.png" }
    pop(apple)

    timer.performWithDelay(400, function()
        appleBusy = false
        spawnApple()
    end)
end

--------------------------------------------------
-- MOVIMIENTO
--------------------------------------------------

local targetX, targetY = CX, CY
local SMOOTH = 0.12
local BOB_AMP = 6
local BOB_SPEED = 0.12
local TILT_MAX = 18

local function setTarget(x,y)
    local half = birdSize * 0.5
    targetX = clamp(x, half + SAFE_MARGIN, W - half - SAFE_MARGIN)
    targetY = clamp(y, half + SAFE_MARGIN, H - half - SAFE_MARGIN)
end

Runtime:addEventListener("tap", function(e)
    if gameOver then return true end

    if e.target == apple then
        biteApple()
        return true
    end

    setTarget(e.x,e.y)
    return true
end)

birdGroup:addEventListener("touch", function(event)
    if gameOver then return true end

    if event.phase == "began" then
        display.getCurrentStage():setFocus(birdGroup)
        birdGroup.isFocus = true
        setTarget(event.x, event.y)

    elseif birdGroup.isFocus then
        if event.phase == "moved" then
            setTarget(event.x, event.y)
        else
            display.getCurrentStage():setFocus(nil)
            birdGroup.isFocus = false
        end
    end
    return true
end)

--------------------------------------------------
-- LOOP
--------------------------------------------------

local t = 0

Runtime:addEventListener("enterFrame", function()
    if gameOver then return end

    t = t + 1

    local dx = targetX - birdGroup.x
    local dy = targetY - birdGroup.y

    birdGroup.x = birdGroup.x + dx * SMOOTH
    birdGroup.y = birdGroup.y + dy * SMOOTH
    birdGroup.y = birdGroup.y + math.sin(t * BOB_SPEED) * BOB_AMP
    birdGroup.rotation = clamp(dx * 0.25, -TILT_MAX, TILT_MAX)

    if apple.isVisible and not appleBusy and hit(birdGroup, apple) then
        biteApple()
    end
end)

--------------------------------------------------
-- TIEMPO
--------------------------------------------------

timer.performWithDelay(1000,function()
    if gameOver then return end

    timeLeft = timeLeft - 1
    timerTxt.text = "Tiempo: " .. timeLeft

    if timeLeft <= 0 then
        loseGame()
    end
end,60)

--------------------------------------------------
-- REINICIAR
--------------------------------------------------

resetBtn:addEventListener("tap", function()
    score = 0
    combo = 0
    lives = 3
    timeLeft = 60
    gameOver = false
    currentAppleSize = appleSize

    birdGroup.x, birdGroup.y = CX, CY
    targetX, targetY = CX, CY

    apple.width = appleSize
    apple.height = appleSize

    gameOverTxt.isVisible = false
    resetBtn.isVisible = false

    timerTxt.text = "Tiempo: 60"

    updateScore()
    updateLives()

    spawnApple()
    return true
end)

updateScore()
updateLives()
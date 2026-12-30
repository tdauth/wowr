library WoWReforgedCommandButtons initializer Init requires WoWReforgedClasses

globals
    constant integer ABILITY_ID_COMMAND_BUTTONS = 'A1X3'
    constant integer ABILITY_ATTACK = 'A1X6'
    constant integer ABILITY_PATROL = 'A1X7'
    constant integer ABILITY_MOVE = 'A1X4'
    constant integer ABILITY_STOP = 'A1X5'
    constant integer ABILITY_HOLD_POSITION = 'A0JY'
    constant integer ABILITY_HERO_SKILLS = 'A1X9'
    constant integer ABILITY_ROTATE = 'A0XW'

    private constant integer KEY_ABILITY_ID = 0
    private constant integer KEY_CASTER = 1
    private constant integer KEY_X = 2
    private constant integer KEY_Y = 3
    private constant integer KEY_TARGET = 4
    private constant integer KEY_TARGET_DESTRUCTABLE = 5

    private hashtable h = InitHashtable()
    private trigger channelTrigger = CreateTrigger()
    private trigger enterTrigger = CreateTrigger()
endglobals

function AddCommandButtonsForced takes unit whichUnit returns nothing
    //call BJDebugMsg("Add ability " + GetObjectName(ABILITY_ID_COMMAND_BUTTONS) + " to " + GetUnitName(whichUnit))
    call UnitAddAbility(whichUnit, ABILITY_ID_COMMAND_BUTTONS)
    call UnitMakeAbilityPermanent(whichUnit, true, ABILITY_ID_COMMAND_BUTTONS)
endfunction

function AddCommandButtons takes unit whichUnit returns boolean
    //call BJDebugMsg("Try to add command buttons to unit " + GetUnitName(whichUnit))
    if (GetUnitAbilityLevel(whichUnit, ABILITY_ID_COMMAND_BUTTONS) > 0) then
        return false
    endif
    if (GetUnitTypeId(whichUnit) == BACKPACK) then
        return false
    endif
    if (GetUnitAbilityLevel(whichUnit, 'Aro1') > 0) then
        return false
    endif
    if (GetUnitAbilityLevel(whichUnit, 'Aro2') > 0) then
        return false
    endif
    if (GetUnitMoveSpeed(whichUnit) <= 0.00) then
        return false
    endif
    if (GetOwningPlayer(whichUnit) == Player(PLAYER_NEUTRAL_PASSIVE) and GetUnitAbilityLevel(whichUnit, 'Avul') > 0 and GetHeroClass(GetUnitTypeId(whichUnit)) == CLASS_NONE) then
        return false
    endif
    if (IsUnitType(whichUnit, UNIT_TYPE_STRUCTURE) and BlzGetUnitIntegerField(whichUnit, UNIT_IF_MOVE_TYPE) == 0) then
        return false
    endif
    call AddCommandButtonsForced(whichUnit)
    return true
endfunction

function RemoveCommandButtons takes unit whichUnit returns nothing
    call UnitRemoveAbility(whichUnit, ABILITY_ID_COMMAND_BUTTONS)
endfunction

private function ReaddCommandButtons takes unit whichUnit returns nothing
    call RemoveCommandButtons(whichUnit)
    call AddCommandButtonsForced(whichUnit)
endfunction

private function GetSelectedControlledUnits takes unit caster returns group
    local player owner = GetOwningPlayer(caster)
    local group g = GetUnitsSelectedAll(GetOwningPlayer(caster))
    local unit u = null
    local integer i = 0
    local integer max = BlzGroupGetSize(g)
    loop
        exitwhen (i >= max)
        set u = BlzGroupUnitAt(g, i)
        if (GetOwningPlayer(u) != owner and not GetPlayerAlliance(GetOwningPlayer(u), owner, ALLIANCE_SHARED_CONTROL)) then
            call GroupRemoveUnit(g, u)
            set max = BlzGroupGetSize(g)
        else
            set i = i + 1
        endif
        set u = null
    endloop
    if (not IsUnitInGroup(caster, g)) then
        call GroupAddUnit(g, caster)
    endif
    set owner = null
    return g
endfunction

private function OrderImmediate takes unit caster, string order returns nothing
    local group g = GetSelectedControlledUnits(caster)
    local integer i = 0
    local integer max = BlzGroupGetSize(g)
    call BJDebugMsg("Immediate order for " + GetUnitName(caster) + " " + order + " with group size " + I2S(max))
    loop
        exitwhen (i >= max)
        call IssueImmediateOrder(BlzGroupUnitAt(g, i), order)
        set i = i + 1
    endloop
    call GroupClear(g)
    call DestroyGroup(g)
    set g = null
endfunction

private function OrderTarget takes unit caster, string order, widget targetWidget returns nothing
    local group g = GetSelectedControlledUnits(caster)
    local integer i = 0
    local integer max = BlzGroupGetSize(g)
    call BJDebugMsg("Target order for " + GetUnitName(caster) + " " + order + " " + GetUnitName(targetWidget) + " with group size " + I2S(max))
    loop
        exitwhen (i >= max)
        call IssueTargetOrder(BlzGroupUnitAt(g, i), order, targetWidget)
        set i = i + 1
    endloop
    call GroupClear(g)
    call DestroyGroup(g)
    set g = null
endfunction

private function OrderPoint takes unit caster, string order, real x, real y returns nothing
    local group g = GetSelectedControlledUnits(caster)
    local integer i = 0
    local integer max = BlzGroupGetSize(g)
    call BJDebugMsg("Point order for " + GetUnitName(caster) + " " + order + " (" + R2S(x) + "|" + R2S(y) + ") with group size " + I2S(max))
    loop
        exitwhen (i >= max)
        call IssuePointOrder(BlzGroupUnitAt(g, i), order, x, y)
        set i = i + 1
    endloop
    call GroupClear(g)
    call DestroyGroup(g)
    set g = null
endfunction

private function TimerFunctionAbility takes nothing returns nothing
    local timer t = GetExpiredTimer()
    local integer handleId = GetHandleId(t)
    local integer abilityId = LoadInteger(h, handleId, KEY_ABILITY_ID)
    local unit caster = LoadUnitHandle(h, handleId, KEY_CASTER)
    local real x = LoadReal(h, handleId, KEY_X)
    local real y = LoadReal(h, handleId, KEY_Y)
    local unit target = LoadUnitHandle(h, handleId, KEY_TARGET)
    local destructable targetDestructable = LoadDestructableHandle(h, handleId, KEY_TARGET_DESTRUCTABLE)

    if (abilityId == ABILITY_ATTACK) then
        call IssueImmediateOrder(caster, "stop")
        call ResetUnitAnimation(caster)
        if (target != null) then
            call OrderTarget(caster, "attack", target)
        else
            if (targetDestructable != null) then
                call OrderTarget(caster, "attack", targetDestructable)
            else
                call OrderPoint(caster, "attack", x, y)
            endif
        endif
    elseif (abilityId == ABILITY_PATROL) then
        call IssueImmediateOrder(caster, "stop")
        call ResetUnitAnimation(caster)
        if (target != null) then
            call OrderTarget(caster, "smart", target)
        else
            if (targetDestructable != null) then
                call OrderTarget(caster, "smart", targetDestructable)
            else
                call OrderPoint(caster, "patrol", x, y)
            endif
        endif
    elseif (abilityId == ABILITY_MOVE) then
        call IssueImmediateOrder(caster, "stop")
        call ResetUnitAnimation(caster)
        if (target != null) then
            call OrderTarget(caster, "move", target)
        else
            if (targetDestructable != null) then
                call OrderTarget(caster, "smart", targetDestructable)
            else
                call OrderPoint(caster, "move", x, y)
            endif
        endif
    elseif (abilityId == ABILITY_STOP) then
        call ResetUnitAnimation(caster)
        call OrderImmediate(caster, "stop")
    elseif (abilityId == ABILITY_HOLD_POSITION) then
        call ResetUnitAnimation(caster)
        call OrderImmediate(caster, "holdposition")
    endif

    set caster = null
    set target = null
    set targetDestructable = null

    call FlushChildHashtable(h, handleId)
    call PauseTimer(t)
    call DestroyTimer(t)
    set t = null
endfunction

private function TriggerConditionChannel takes nothing returns boolean
    local integer abilityId = GetSpellAbilityId()
    local timer t = null
    local integer handleId = 0
    if (abilityId == ABILITY_ATTACK or abilityId == ABILITY_PATROL or abilityId == ABILITY_MOVE or abilityId == ABILITY_STOP or abilityId == ABILITY_HOLD_POSITION) then
        set t = CreateTimer()
        set handleId = GetHandleId(t)
        call SaveInteger(h, handleId, KEY_ABILITY_ID, abilityId)
        call SaveUnitHandle(h, handleId, KEY_CASTER, GetTriggerUnit())
        call SaveReal(h, handleId, KEY_X, GetSpellTargetX())
        call SaveReal(h, handleId, KEY_Y, GetSpellTargetY())
        call SaveUnitHandle(h, handleId, KEY_TARGET, GetSpellTargetUnit())
        call SaveDestructableHandle(h, handleId, KEY_TARGET_DESTRUCTABLE, GetSpellTargetDestructable())
        call TimerStart(t, 0.0, false, function TimerFunctionAbility)
        if (abilityId == ABILITY_STOP) then
            call IssueImmediateOrder(GetTriggerUnit(), "stop")
        elseif (abilityId == ABILITY_HOLD_POSITION) then
            call IssueImmediateOrder(GetTriggerUnit(), "holdposition")
        endif
        set t = null
    elseif (abilityId == ABILITY_HERO_SKILLS) then
        if (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO)) then
            call ResetUnitAnimation( GetTriggerUnit() )
            call IssueImmediateOrderById(GetTriggerUnit(), 852000)
        else
            call SimError(GetOwningPlayer(GetTriggerUnit()), GetLocalizedString("UNIT_IS_NO_HERO"))
        endif
    elseif (abilityId == ABILITY_ROTATE) then
        call SetUnitFacingTimed(GetTriggerUnit(), ModuloReal((GetUnitFacing(GetTriggerUnit()) + 15.00), 360.00), 0)
    endif
    return false
endfunction

private function TriggerConditionEnter takes nothing returns boolean
    call AddCommandButtons(GetTriggerUnit())
    return false
endfunction

private function Init takes nothing returns nothing
    call TriggerRegisterAnyUnitEventBJ(channelTrigger, EVENT_PLAYER_UNIT_SPELL_CHANNEL)
    call TriggerAddCondition(channelTrigger, Condition(function TriggerConditionChannel))

    call TriggerRegisterEnterRectSimple(enterTrigger, GetPlayableMapRect())
    call TriggerAddCondition(enterTrigger, Condition(function TriggerConditionEnter))
endfunction

endlibrary
